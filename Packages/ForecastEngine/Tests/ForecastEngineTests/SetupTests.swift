import ForecastEngine
import ForecastSamples
import Testing

@Suite struct SetupTests {
    /// Seth's own calendar (17 Dec 2026): paid every other Friday, next Dec 18, then Dec 31 because of New Year's Day.
    @Test func sethsPaydays() {
        var book = ledger([pay("2400", .weeks(every: 2, from: on(2026, 12, 18)))], allowance: "0")
        book.schedules[0].businessDays = .previous
        let days = book.paydays(from: on(2026, 12, 17), count: 4)
        #expect(days.map(\.date) == [on(2026, 12, 18), on(2026, 12, 31), on(2027, 1, 15), on(2027, 1, 29)])
        #expect(days[1].movedFrom == on(2027, 1, 1) && days[1].holiday == "New Year’s Day")
        #expect(days[0].movedFrom == nil && days[0].holiday == nil)
    }

    @Test func aWeekendMoveHasNoHoliday() {
        var book = ledger([pay("100", .months(every: 1, on: .day(15), from: on(2026, 1, 1)))], allowance: "0")
        book.schedules[0].businessDays = .previous
        let first = book.paydays(from: on(2026, 8, 1), count: 1)[0]
        #expect(first.date == on(2026, 8, 14) && first.movedFrom == on(2026, 8, 15) && first.holiday == nil)
    }

    @Test func holidayNames() {
        #expect(BankCalendar.holiday(on: on(2026, 11, 26)) == "Thanksgiving")
        #expect(BankCalendar.holiday(on: on(2027, 7, 5)) == "Independence Day") // Sunday the 4th, kept Monday
        #expect(BankCalendar.holiday(on: on(2026, 7, 3)) == nil) // Saturday the 4th is not moved
        #expect(BankCalendar.holiday(on: on(2026, 12, 18)) == nil)
    }

    @Test func paydaysFromSeveralPaychecks() {
        var book = ledger([pay("100", .weeks(every: 2, from: on(2026, 3, 20)))], allowance: "0")
        var second = pay("50", .months(every: 1, on: .day(1), from: on(2026, 1, 1)))
        second.id = "side"
        book.schedules.append(second)
        #expect(book.paydays(from: on(2026, 3, 13), count: 3).map(\.date) == [on(2026, 3, 20), on(2026, 4, 1), on(2026, 4, 3)])
    }

    @Test func anAccountInUseCannotBeRemoved() throws {
        #expect(Trial.ledger.uses(of: Trial.truck, today: Trial.today) == ["Paycheck", "Truck payment"])
        #expect(Trial.ledger.removing(Trial.truck, today: Trial.today) == nil)
        var book = Trial.ledger
        book.accounts.append(Account(id: "spare", name: "Spare"))
        book.checkIns.append(CheckIn(id: "s", account: "spare", date: Trial.today, balance: usd("10")))
        book.notes[OccurrenceID(schedule: "x", due: Trial.today, account: "spare")] = OccurrenceNote(paid: true)
        let removed = try #require(book.removing("spare", today: Trial.today))
        #expect(removed == Trial.ledger)
    }

    @Test func aNewAllowanceKeepsThePast() throws {
        let period = Trial.ledger.payPeriod.holding(on(2026, 3, 25))
        let account = Trial.ledger.accounts[0].settingAllowance(usd("350"), period: period)
        #expect(account.allowance(in: Trial.ledger.payPeriod) == usd("280"))
        #expect(account.allowance(in: period) == usd("350") && account.allowance(in: period.next) == usd("350"))
        // Set back to what it was: no extra entry.
        #expect(account.settingAllowance(usd("280"), period: period) == Trial.ledger.accounts[0])
        // Off from now on.
        #expect(account.settingAllowance(.zero, period: period).allowance(in: period) == .zero)
        // The forecast for the earlier period is unchanged.
        var book = Trial.ledger
        book.accounts[0] = account
        #expect(book.forecast(for: Trial.everyday, today: Trial.today)?.safeToSpend == Trial.ledger.forecast(for: Trial.everyday, today: Trial.today)?.safeToSpend)
    }

    @Test func aNewSplitKeepsEarlierPaydays() throws {
        let paycheck = Trial.ledger.paychecks[0]
        let changed = paycheck.settingSplit([.init(Trial.truck, usd("400")), .init(Trial.everyday, nil)], from: on(2026, 4, 3))
        #expect(changed.split(on: on(2026, 3, 20))?.parts.first?.amount == usd("300"))
        #expect(changed.split(on: on(2026, 4, 3))?.parts.first?.amount == usd("400"))
        var book = Trial.ledger
        book.schedules[0] = changed
        let truck = try #require(book.forecast(for: Trial.truck, today: Trial.today))
        #expect(truck.balance(on: on(2026, 3, 20)) - truck.balance(on: on(2026, 3, 19)) == usd("300"))
        #expect(truck.balance(on: on(2026, 4, 3)) - truck.balance(on: on(2026, 4, 2)) == usd("400"))
    }

    @Test func splitProblems() {
        let a: AccountID = "a", b: AccountID = "b"
        #expect(DepositSplit.problem(with: [.init(a, nil)], paycheck: usd("100")) == nil)
        #expect(DepositSplit.problem(with: [], paycheck: nil) == "Choose at least one account.")
        #expect(DepositSplit.problem(with: [.init(a, usd("10")), .init(b, usd("5"))], paycheck: nil) == "One account takes whatever is left.")
        #expect(DepositSplit.problem(with: [.init(a, nil), .init(a, usd("5"))], paycheck: nil) == "Each account can appear once.")
        #expect(DepositSplit.problem(with: [.init(a, usd("150")), .init(b, nil)], paycheck: usd("100")) == "The fixed amounts add up to more than the paycheck.")
    }

    @Test func payPeriodOnAWeekday() {
        let book = Trial.ledger.settingPayPeriod(startingOn: .saturday, days: 14, today: on(2026, 12, 17))
        #expect(book.payPeriod.start == on(2026, 12, 12) && book.payPeriod.start.weekday == .saturday)
        #expect(Trial.ledger.settingPayPeriod(startingOn: .thursday, days: 7, today: on(2026, 12, 17)).payPeriod.start == on(2026, 12, 17))
    }
}

/// Changing or stopping a paycheck never touches a payday already in an account (Sprint 2.3 review, S23-R1 to R5).
@Suite struct PaycheckChangeTests {
    let plan = PaycheckPlan(name: "Paycheck", amount: usd("2400"), repeats: .weeks(every: 2, from: on(2026, 3, 20)),
                            businessDays: .previous, parts: [.init(Trial.truck, usd("300")), .init(Trial.everyday, nil)])

    /// A weekly paycheck that started today and has already arrived.
    func paidToday() -> Ledger {
        var book = ledger([pay("2400", .weeks(every: 1, from: on(2026, 3, 13)))], allowance: "0")
        book.schedules[0].activeFrom = on(2026, 3, 13)
        book.post(OccurrenceID(schedule: book.schedules[0].id, due: on(2026, 3, 13), account: main), on: on(2026, 3, 13), amount: usd("2400"))
        return book
    }

    @Test func stoppingOnPaydayKeepsTodaysPay() {
        let book = paidToday()
        let stopped = book.stoppingPaycheck(book.schedules[0].id, today: on(2026, 3, 13))
        #expect(stopped.schedules.first?.activeTo == on(2026, 3, 13)) // today's payday, already in
        #expect(stopped.forecast(for: main, today: on(2026, 3, 13))?.balanceNow == usd("3400"))
        #expect(stopped.paydays(from: on(2026, 3, 14), count: 1).isEmpty)
    }

    @Test func changingOnPaydayKeepsTodaysPay() {
        let book = paidToday()
        let id = book.schedules[0].id
        let changed = book.savingPaycheck(id, PaycheckPlan(name: "Pay", amount: usd("2400"), repeats: .weeks(every: 2, from: on(2026, 3, 20)),
            businessDays: .none, parts: [.init(main, nil)]), firstDue: on(2026, 3, 20), today: on(2026, 3, 13), newID: "new")
        #expect(changed.forecast(for: main, today: on(2026, 3, 13))?.balanceNow == usd("3400"))
        #expect(changed.forecast(for: main, today: on(2026, 3, 13))?.unconfirmed.isEmpty == true)
        #expect(changed.paydays(from: on(2026, 3, 14), count: 2).map(\.date) == [on(2026, 3, 20), on(2026, 4, 3)])
    }

    /// A payday that came before the change keeps its amount, even if it was never confirmed.
    @Test func aNewAmountLeavesPastPaydaysAlone() throws {
        var book = ledger([pay("2400", .weeks(every: 2, from: on(2026, 3, 10)))], allowance: "0")
        book.schedules[0].activeFrom = on(2026, 3, 10)
        let id = book.schedules[0].id
        let before = try #require(book.forecast(for: main, today: on(2026, 3, 13))).balanceNow
        let changed = book.savingPaycheck(id, PaycheckPlan(name: "Paycheck", amount: usd("2500"), repeats: .weeks(every: 2, from: on(2026, 3, 10)),
            businessDays: .none, parts: [.init(main, nil)]), firstDue: on(2026, 3, 24), today: on(2026, 3, 13), newID: "new")
        let after = try #require(changed.forecast(for: main, today: on(2026, 3, 13)))
        #expect(after.balanceNow == before)
        #expect(after.days.first { $0.date == on(2026, 3, 24) }?.occurrences.map(\.amount) == [usd("2500")])
    }

    /// The payday due Saturday Aug 1 arrives Friday Jul 31, and is the first one.
    @Test func aNewPaycheckMovedEarlierKeepsItsFirstPayday() {
        let book = ledger([], allowance: "0").savingPaycheck(nil, PaycheckPlan(name: "Pay", amount: usd("100"),
            repeats: .months(every: 1, on: .day(1), from: on(2026, 8, 1)), businessDays: .previous, parts: [.init(main, nil)]),
            firstDue: on(2026, 8, 1), today: on(2026, 7, 20), newID: "pay")
        #expect(book.paydays(from: on(2026, 7, 20), count: 2).map(\.date) == [on(2026, 7, 31), on(2026, 9, 1)])
    }

    /// Seth's calendar: stopping on Dec 19 stops the payday that arrives Dec 31, though it is due Jan 1.
    @Test func stoppingBeforeAHolidayPayday() {
        var book = ledger([pay("2400", .weeks(every: 2, from: on(2026, 12, 18)))], allowance: "0")
        book.schedules[0].businessDays = .previous
        book.schedules[0].activeFrom = on(2026, 12, 18)
        let stopped = book.stoppingPaycheck(book.schedules[0].id, today: on(2026, 12, 19))
        #expect(stopped.paydays(from: on(2026, 12, 19), count: 1).isEmpty)
        #expect(stopped.schedules[0].activeTo == on(2026, 12, 18)) // the last payday already past
    }

    @Test func changingBeforeAHolidayPaydayChangesIt() {
        var book = ledger([pay("2400", .weeks(every: 2, from: on(2026, 12, 18)))], allowance: "0")
        book.schedules[0].businessDays = .previous
        book.schedules[0].activeFrom = on(2026, 12, 18)
        let changed = book.savingPaycheck(book.schedules[0].id, PaycheckPlan(name: "Paycheck", amount: usd("2500"),
            repeats: .weeks(every: 2, from: on(2026, 12, 18)), businessDays: .previous, parts: [.init(main, nil)]),
            firstDue: on(2027, 1, 1), today: on(2026, 12, 19), newID: "new")
        let forecast = changed.forecast(for: main, today: on(2026, 12, 19))
        #expect(forecast?.days.first { $0.date == on(2026, 12, 31) }?.occurrences.map(\.amount) == [usd("2500")])
    }

    @Test func onlyANewNameChangesNothingElse() {
        let renamed = Trial.ledger.savingPaycheck("paycheck", PaycheckPlan(name: "Salary", amount: usd("2400"),
            repeats: .weeks(every: 2, from: on(2026, 3, 20)), businessDays: .previous, parts: plan.parts),
            firstDue: on(2026, 3, 20), today: Trial.today, newID: "new")
        var expected = Trial.ledger
        expected.schedules[0].name = "Salary"
        #expect(renamed == expected)
    }

    @Test func aNoteOnTheNextPaydayMovesWithIt() {
        var book = Trial.ledger
        let next = OccurrenceID(schedule: "paycheck", due: on(2026, 4, 3), account: Trial.everyday)
        book.notes[next] = OccurrenceNote(skipped: true)
        let changed = book.savingPaycheck("paycheck", PaycheckPlan(name: "Paycheck", amount: usd("2500"),
            repeats: .weeks(every: 2, from: on(2026, 3, 20)), businessDays: .previous, parts: plan.parts),
            firstDue: on(2026, 4, 3), today: on(2026, 3, 25), newID: "new")
        #expect(changed.notes[next] == nil)
        #expect(changed.notes[OccurrenceID(schedule: "paycheck+new", due: on(2026, 4, 3), account: Trial.everyday)]?.skipped == true)
    }

    /// Once no paycheck sends money to an account any more, it can be removed.
    @Test func anAccountOnlyUsedInThePastCanGo() {
        var book = Trial.ledger
        book.schedules.removeAll { $0.id == "truck" }
        book = book.savingPaycheck("paycheck", PaycheckPlan(name: "Paycheck", amount: usd("2400"),
            repeats: .weeks(every: 2, from: on(2026, 3, 20)), businessDays: .previous, parts: [.init(Trial.everyday, nil)]),
            firstDue: on(2026, 4, 3), today: on(2026, 3, 25), newID: "new")
        #expect(book.uses(of: Trial.truck, today: on(2026, 3, 25)).isEmpty)
        #expect(book.removing(Trial.truck, today: on(2026, 3, 25)) != nil)
        // Stopped paychecks don't count either.
        let stopped = Trial.ledger.stoppingPaycheck("paycheck", today: on(2026, 3, 25))
        #expect(stopped.uses(of: Trial.truck, today: on(2026, 4, 10)) == ["Truck payment"])
    }
}
