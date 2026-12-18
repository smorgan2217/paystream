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

    /// The names of what would be left pointing at an account: bills, paychecks, transfers.
    public func uses(of account: AccountID) -> [String] {
        schedules.filter { schedule in
            switch schedule.money {
            case .bill(let homes): homes.contains { $0.account == account }
            case .paycheck(let splits): splits.contains { $0.parts.contains { $0.account == account } }
            case .transfer(let from, let to): from == account || to == account
            }
        }
        .map(\.name)
    }

    /// Removes an account with its check-ins and what was noted about it. Nil while anything still uses it.
    public func removing(_ account: AccountID) -> Ledger? {
        guard uses(of: account).isEmpty else { return nil }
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

extension Ledger {
    /// Changes when a paycheck comes and how much, from `from` (its next payday) on. If it already came before then,
    /// the old one ends the day before and a new one starts, so the past stays as it was.
    public func changingPaycheck(
        _ id: ScheduleID, name: String, amount: AmountRule, repeats: Repeat, businessDays: BusinessDayRule,
        from: CivilDate, newID: ScheduleID
    ) -> Ledger {
        guard let index = schedules.firstIndex(where: { $0.id == id }) else { return self }
        var ledger = self
        var old = schedules[index]
        let past = old.activeFrom < from && !old.dates(expectedIn: old.activeFrom...(from - 1)).isEmpty
        var new = old
        new.name = name; new.amount = amount; new.repeats = repeats; new.businessDays = businessDays
        new.activeFrom = from
        if past {
            old.activeTo = from - 1
            new.id = newID
            if case .paycheck(let splits) = old.money, let current = old.split(on: from) {
                new.money = .paycheck(splits.filter { $0.from > from } + [DepositSplit(from: from, parts: current.parts)])
            }
            ledger.schedules[index] = old
            ledger.schedules.insert(new, at: index + 1)
        } else {
            ledger.schedules[index] = new
        }
        return ledger
    }

    /// Stops a paycheck from `from` on. One that never came is removed.
    public func endingPaycheck(_ id: ScheduleID, from: CivilDate) -> Ledger {
        guard let index = schedules.firstIndex(where: { $0.id == id }) else { return self }
        var ledger = self
        var schedule = schedules[index]
        if schedule.activeFrom >= from || schedule.dates(expectedIn: schedule.activeFrom...(from - 1)).isEmpty {
            ledger.schedules.remove(at: index)
        } else {
            schedule.activeTo = from - 1
            ledger.schedules[index] = schedule
        }
        return ledger
    }

    /// Paychecks still coming.
    public func currentPaychecks(today: CivilDate) -> [Schedule] {
        paychecks.filter { ($0.activeTo ?? today) >= today }
    }
}
