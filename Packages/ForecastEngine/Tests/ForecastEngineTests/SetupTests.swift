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
        #expect(Trial.ledger.uses(of: Trial.truck) == ["Paycheck", "Truck payment"])
        #expect(Trial.ledger.removing(Trial.truck) == nil)
        var book = Trial.ledger
        book.accounts.append(Account(id: "spare", name: "Spare"))
        book.checkIns.append(CheckIn(id: "s", account: "spare", date: Trial.today, balance: usd("10")))
        book.notes[OccurrenceID(schedule: "x", due: Trial.today, account: "spare")] = OccurrenceNote(paid: true)
        let removed = try #require(book.removing("spare"))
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

@Suite struct PaycheckChangeTests {
    @Test func changingWhenPaidKeepsPastPaydays() throws {
        let book = Trial.ledger.changingPaycheck(
            "paycheck", name: "Paycheck", amount: .fixed(usd("2500")),
            repeats: .months(every: 1, on: .day(1), from: on(2026, 4, 1)), businessDays: .previous,
            from: on(2026, 4, 1), newID: "paycheck-2")
        #expect(book.paychecks.map(\.id) == ["paycheck", "paycheck-2"])
        let dates = book.paydays(from: on(2026, 3, 14), count: 3).map(\.date)
        #expect(dates == [on(2026, 3, 20), on(2026, 4, 1), on(2026, 5, 1)])
        let everyday = try #require(book.forecast(for: Trial.everyday, today: Trial.today))
        #expect(everyday.days.first { $0.date == on(2026, 4, 1) }?.occurrences.filter(\.isPaycheck).map(\.amount) == [usd("2200")])
        #expect(book.currentPaychecks(today: on(2026, 4, 2)).map(\.id) == ["paycheck-2"])
    }

    @Test func aPaycheckThatNeverCameIsReplacedInPlace() {
        let book = ledger([pay("100", .weeks(every: 2, from: on(2026, 12, 18)))], allowance: "0")
        var start = book
        start.schedules[0].activeFrom = on(2026, 12, 18)
        let changed = start.changingPaycheck(start.schedules[0].id, name: "Pay", amount: .fixed(usd("200")),
            repeats: .weeks(every: 1, from: on(2026, 12, 18)), businessDays: .none, from: on(2026, 12, 18), newID: "new")
        #expect(changed.paychecks.count == 1 && changed.paychecks[0].name == "Pay" && changed.paychecks[0].activeFrom == on(2026, 12, 18))
    }

    @Test func endingAPaycheck() {
        let ended = Trial.ledger.endingPaycheck("paycheck", from: on(2026, 3, 21))
        #expect(ended.paychecks[0].activeTo == on(2026, 3, 20))
        #expect(ended.paydays(from: on(2026, 3, 21), count: 1).isEmpty)
        var fresh = Trial.ledger
        fresh.schedules[0].activeFrom = on(2026, 3, 20)
        #expect(fresh.endingPaycheck("paycheck", from: on(2026, 3, 14)).paychecks.isEmpty)
    }
}
