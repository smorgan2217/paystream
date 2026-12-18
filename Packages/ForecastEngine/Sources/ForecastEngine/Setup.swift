/// Small, pure helpers for setting up accounts and the pay calendar. Each change keeps the past as it was.

/// One upcoming payday, and why it is not on its usual day.
public struct Payday: Hashable, Sendable {
    public var date: CivilDate
    /// Its plain due date, which names it and picks its split.
    public var due: CivilDate
    public var paycheck: ScheduleID
    /// The usual day, when a weekend or holiday moved it.
    public var movedFrom: CivilDate?
    /// The holiday that moved it, if a holiday did.
    public var holiday: String?
}

extension Ledger {
    public var paychecks: [Schedule] {
        schedules.filter { if case .paycheck = $0.money { true } else { false } }
    }

    /// The next paydays from today on, across every paycheck, in date order.
    public func paydays(from today: CivilDate, count: Int) -> [Payday] {
        var found: [Payday] = []
        var reach = 62
        while found.count < count, reach <= 800 {
            found = paychecks.flatMap { schedule in
                schedule.dates(expectedIn: today...(today + reach)).map { due, expected in
                    let usual = due + schedule.usualLag
                    // The holiday, if any, between the usual day and the day it moved to.
                    let low = min(usual, expected), high = max(usual, expected)
                    let holiday = (0...(high - low)).lazy.compactMap { BankCalendar.holiday(on: low + $0) }.first
                    return Payday(date: expected, due: due, paycheck: schedule.id, movedFrom: expected == usual ? nil : usual,
                                  holiday: expected == usual ? nil : holiday)
                }
            }
            .sorted { ($0.date, $0.paycheck.rawValue) < ($1.date, $1.paycheck.rawValue) }
            reach *= 2
        }
        return Array(found.prefix(count))
    }

    /// The names of what still pays into or out of an account from today on: bills, paychecks, transfers.
    /// What only used it in the past doesn't count.
    public func uses(of account: AccountID, today: CivilDate) -> [String] {
        schedules.filter { schedule in
            // Only something still coming: a schedule that has ended, or ends before its next date, doesn't count.
            guard !schedule.dates(expectedIn: today...(today + 400)).isEmpty else { return false }
            switch schedule.money {
            case .bill(let homes):
                let current = homes.filter { $0.from <= today }.max { $0.from < $1.from }
                return current?.account == account || homes.contains { $0.from > today && $0.account == account }
            case .paycheck(let splits):
                let current = splits.filter { $0.from <= today }.max { $0.from < $1.from }
                return (current?.parts.contains { $0.account == account } ?? false)
                    || splits.contains { $0.from > today && $0.parts.contains { $0.account == account } }
            case .transfer(let from, let to):
                return from == account || to == account
            }
        }
        .map(\.name)
    }

    /// Removes an account with its check-ins and what was noted about it. Nil while anything still uses it.
    public func removing(_ account: AccountID, today: CivilDate) -> Ledger? {
        guard uses(of: account, today: today).isEmpty else { return nil }
        var ledger = self
        ledger.accounts.removeAll { $0.id == account }
        ledger.checkIns.removeAll { $0.account == account }
        ledger.notes = ledger.notes.filter { $0.key.account != account }
        return ledger
    }

    /// The pay period starting on a weekday, a week or two long, in step with the period that holds today.
    public func settingPayPeriod(startingOn weekday: CivilDate.Weekday, days: Int, today: CivilDate) -> Ledger {
        var ledger = self
        let back = (today.weekday.rawValue - weekday.rawValue + 7) % 7
        ledger.payPeriod = PayPeriod(start: today - back, days: days)
        return ledger
    }
}

extension Account {
    /// The allowance from the pay period holding `today` on. Earlier periods keep theirs. Zero turns it off.
    public func settingAllowance(_ amount: Cents, period: PayPeriod) -> Account {
        var account = self
        account.allowances.removeAll { $0.from >= period.start }
        if account.allowance(for: period) != amount {
            account.allowances.append(Allowance(from: period.start, amount: amount))
        }
        account.allowances.sort { $0.from < $1.from }
        return account
    }

    /// The allowance in force for a period.
    public func allowance(in period: PayPeriod) -> Cents { allowance(for: period) }
}

extension Schedule {
    /// The split in force for a payday.
    public func split(on date: CivilDate) -> DepositSplit? {
        guard case .paycheck(let splits) = money else { return nil }
        return splits.filter { $0.from <= date }.max { $0.from < $1.from }
    }

    /// A new split for paydays from `from` on. Earlier paydays keep theirs.
    public func settingSplit(_ parts: [DepositSplit.Part], from: CivilDate) -> Schedule {
        guard case .paycheck(var splits) = money else { return self }
        var schedule = self
        splits.removeAll { $0.from >= from }
        splits.append(DepositSplit(from: from, parts: parts))
        splits.sort { $0.from < $1.from }
        schedule.money = .paycheck(splits)
        return schedule
    }
}

extension DepositSplit {
    /// What is wrong with a split, in plain words, or nil.
    public static func problem(with parts: [Part], paycheck: Cents?) -> String? {
        if parts.isEmpty { return "Choose at least one account." }
        if Set(parts.map(\.account)).count != parts.count { return "Each account can appear once." }
        let rest = parts.filter { $0.amount == nil }.count
        if rest != 1 { return "One account takes whatever is left." }
        let fixed = parts.compactMap(\.amount).reduce(Cents.zero, +)
        if let paycheck, fixed > paycheck { return "The fixed amounts add up to more than the paycheck." }
        return nil
    }
}

/// What a paycheck should be from its next payday on.
public struct PaycheckPlan: Hashable, Sendable {
    public var name: String
    public var amount: Cents
    public var repeats: Repeat
    public var businessDays: BusinessDayRule
    public var parts: [DepositSplit.Part]
    public init(name: String, amount: Cents, repeats: Repeat, businessDays: BusinessDayRule, parts: [DepositSplit.Part]) {
        self.name = name; self.amount = amount; self.repeats = repeats; self.businessDays = businessDays; self.parts = parts
    }
}

extension Ledger {
    /// Has a payday reached any account: confirmed, or in a check-in's balance?
    func seen(_ schedule: Schedule, due: CivilDate) -> Bool {
        let accounts = Set(schedule.splitAccounts(on: due))
        let counted = Set(checkIns.flatMap(\.included))
        return accounts.contains { account in
            let id = OccurrenceID(schedule: schedule.id, due: due, account: account)
            return notes[id]?.posting != nil || counted.contains(id)
        }
    }

    /// The first payday from today on that no account has seen yet: when it is expected, and its due date.
    /// Every change to a paycheck counts from here, so nothing already in an account is touched.
    public func nextUnseenPayday(of id: ScheduleID, today: CivilDate) -> (due: CivilDate, expected: CivilDate)? {
        guard let schedule = schedules.first(where: { $0.id == id }) else { return nil }
        return schedule.dates(expectedIn: today...(today + 400)).first { !seen(schedule, due: $0.due) }
    }

    /// Adds a paycheck (`id` nil) or changes one. `firstDue` is the plain date of the next payday as Seth gives it.
    /// Paydays already in an account, and those before the next unseen one, keep their dates, amounts and split.
    public func savingPaycheck(_ id: ScheduleID?, _ plan: PaycheckPlan, firstDue: CivilDate, today: CivilDate, newID: ScheduleID) -> Ledger {
        let form = Schedule(
            id: newID, name: plan.name, money: .paycheck([DepositSplit(from: firstDue, parts: plan.parts)]), repeats: plan.repeats,
            businessDays: plan.businessDays, amount: .fixed(plan.amount), activeFrom: firstDue
        )
        return savingSchedule(id, form, firstDue: firstDue, today: today, newID: newID)
    }

    /// The last time of a schedule that keeps its old form: anything an account has seen, that Seth has paid,
    /// or whose day has passed.
    func keptThrough(_ schedule: Schedule, today: CivilDate) -> (due: CivilDate, expected: CivilDate)? {
        let end = min(schedule.activeTo ?? (today + 800), today + 800)
        guard schedule.activeFrom <= end else { return nil }
        return schedule.dates(expectedIn: schedule.activeFrom...end).last { time in
            time.expected < today || seen(schedule, due: time.due)
                || schedule.splitAccounts(on: time.due).contains { notes[OccurrenceID(schedule: schedule.id, due: time.due, account: $0)]?.paid == true }
        }
    }

    /// Adds a schedule (`id` nil) or changes one to `form`. `firstDue` is the plain due date of its next time.
    ///
    /// Each due date belongs to exactly one version. Times already seen, paid or past keep the old form; the new one
    /// starts at `firstDue`, or the first time after those. A new name or grace, or a repeat that gives the same dates,
    /// changes it in place. A new version's id is the old one's root plus `+newID`, so estimates keep their history.
    public func savingSchedule(_ id: ScheduleID?, _ form: Schedule, firstDue: CivilDate, today: CivilDate, newID: ScheduleID) -> Ledger {
        var ledger = self
        func firstTime(_ schedule: Schedule, from due: CivilDate) -> CivilDate {
            let next = schedule.repeats.dates(in: due...(due + 800)).first ?? due
            return schedule.businessDays.apply(to: next + schedule.usualLag)
        }
        func shaped(from due: CivilDate, id: ScheduleID) -> Schedule {
            var new = form
            new.id = id
            new.activeTo = nil
            // From-dates for the new one reach well back, so a long lag between due and arrival is still covered.
            switch form.money {
            case .paycheck(let splits): new.money = .paycheck([DepositSplit(from: due - 400, parts: splits.last?.parts ?? [])])
            case .bill(let homes): new.money = .bill([Home(from: due - 400, account: homes.last?.account ?? "")])
            case .transfer: break
            }
            new.activeFrom = firstTime(new, from: due)
            return new
        }
        guard let id, let index = schedules.firstIndex(where: { $0.id == id }) else {
            ledger.schedules.append(shaped(from: firstDue, id: newID))
            return ledger
        }
        var old = schedules[index]
        let kept = keptThrough(old, today: today)
        let next = nextUnseenPayday(of: id, today: today)?.due ?? firstDue
        if old.sameMoney(as: form, on: next, around: today) {
            ledger.schedules[index].name = form.name
            ledger.schedules[index].grace = form.grace
            return ledger
        }
        let start = kept.map { max(firstDue, $0.due + 1) } ?? firstDue
        guard let kept else {
            ledger.schedules[index] = shaped(from: start, id: id)
            return ledger
        }
        var newID = ScheduleID(rawValue: "\(id.root)+\(newID.rawValue)")
        while schedules.contains(where: { $0.id == newID }) { newID = ScheduleID(rawValue: newID.rawValue + "+") }
        let new = shaped(from: start, id: newID)
        old.activeTo = kept.expected
        ledger.schedules[index] = old
        ledger.schedules.insert(new, at: index + 1)
        // What was noted about times that now belong to the new version goes with them.
        for (key, note) in notes where key.schedule == id && key.due >= start {
            ledger.notes[key] = nil
            ledger.notes[OccurrenceID(schedule: newID, due: key.due, account: key.account)] = note
        }
        return ledger
    }

    /// Stops a paycheck from its next unseen payday. One that never came is removed.
    public func stoppingPaycheck(_ id: ScheduleID, today: CivilDate) -> Ledger { stoppingSchedule(id, today: today) }

    /// Stops a schedule after the last time that was seen, paid or past. One with no such time is removed.
    public func stoppingSchedule(_ id: ScheduleID, today: CivilDate) -> Ledger {
        guard let index = schedules.firstIndex(where: { $0.id == id }) else { return self }
        var ledger = self
        if let kept = keptThrough(schedules[index], today: today) {
            ledger.schedules[index].activeTo = kept.expected
        } else {
            ledger.schedules.remove(at: index)
            ledger.notes = ledger.notes.filter { $0.key.schedule != id }
        }
        return ledger
    }

    /// Paychecks still coming.
    public func currentPaychecks(today: CivilDate) -> [Schedule] {
        paychecks.filter { ($0.activeTo ?? today) >= today }
    }
}

extension Schedule {
    /// Does `form` move the same money, in the same accounts, on the same dates, from the time due on `due`?
    /// Two repeats that give the same dates count as the same.
    func sameMoney(as form: Schedule, on due: CivilDate, around today: CivilDate) -> Bool {
        let window = (today - 800)...(today + 800)
        guard repeats.dates(in: window) == form.repeats.dates(in: window), businessDays == form.businessDays, usualLag == form.usualLag,
              amount == form.amount, automatic == form.automatic else { return false }
        switch (money, form.money) {
        case (.paycheck, .paycheck(let splits)): return split(on: due)?.parts == splits.last?.parts
        case (.bill, .bill(let homes)): return splitAccounts(on: due) == [homes.last?.account].compactMap { $0 }
        case (.transfer(let a, let b), .transfer(let c, let d)): return a == c && b == d
        default: return false
        }
    }

    /// Every account a paycheck's split names for a payday.
    public func splitAccounts(on due: CivilDate) -> [AccountID] {
        switch money {
        case .paycheck: split(on: due)?.parts.map(\.account) ?? []
        case .bill(let homes): homes.filter { $0.from <= due }.max { $0.from < $1.from }.map { [$0.account] } ?? []
        case .transfer(let from, let to): [from, to]
        }
    }
}

extension ScheduleID {
    /// The schedule a version came from: `water+…` is a version of `water`.
    public var root: String { String(rawValue.prefix { $0 != "+" }) }
}
