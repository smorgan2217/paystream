import Testing
import ForecastSamples
@testable import ForecastEngine

/// The spec's worked example, and the figures on the approved design.
@Suite struct WorkedExampleTests {
    func draft() -> CheckInDraft { CheckInDraft(ledger: Trial.ledger, account: Trial.everyday, today: Trial.today) }

    @Test func todayBeforeTheCheckIn() throws {
        let everyday = try #require(Trial.ledger.forecast(for: Trial.everyday, today: Trial.today))
        #expect(everyday.balanceNow == usd("2437.60"))
        #expect(everyday.daysSinceCheckIn == 7)
        #expect(everyday.safeToSpend.amount == usd("493.41"))
        #expect(everyday.safeToSpend.until == on(2026, 3, 20))
        #expect(everyday.safeToSpend.heldDownBy == nil)
        #expect(everyday.low(within: 30).balance == usd("553.41"))
        #expect(everyday.low(within: 30).date == on(2026, 3, 19))
    }

    @Test func truckAccount() throws {
        let truck = try #require(Trial.ledger.forecast(for: Trial.truck, today: Trial.today))
        #expect(truck.balanceNow == usd("120"))
        #expect(truck.safeToSpend.amount == usd("20"))
        let low = truck.low(within: 30)
        #expect(low.balance == usd("70") && low.date == on(2026, 4, 9) && low.underFloor == usd("30"))
        let halfYear = truck.low(within: 184)
        #expect(halfYear.balance == usd("-80") && halfYear.date == on(2026, 7, 9))
    }

    @Test func theCheckIn() throws {
        var draft = draft()
        #expect(draft.items.map(\.occurrence.name) == ["Prairie Power", "Summit Mobile"])
        #expect(draft.items.map(\.ticked) == [true, false])
        #expect(draft.items.map(\.amount) == [usd("162.40"), usd("95")])
        #expect(draft.result(id: "new") == nil)

        draft.balance = usd("2237.60")
        let result = try #require(draft.result(id: "new"))
        let spending = result.forecast.spending
        #expect(result.spent == usd("200") && !result.needsAnswer)
        #expect(spending.daysUsed == 7 && spending.pace == usd("140") && spending.aheadOfPace == usd("60"))
        #expect(spending.left == usd("80") && spending.leftPerDay == usd("11.43"))
        #expect(result.forecast.safeToSpend.amount == usd("293.41"))
        #expect(result.forecast.low(within: 30).balance == usd("524.84"))
        #expect(result.forecast.balance(on: on(2026, 3, 14)) == usd("2131.18"))
        #expect(result.forecast.balance(on: on(2026, 3, 20)) == usd("2613.41"))
    }

    @Test func savingShowsWhatTypingShowed() throws {
        var draft = draft()
        draft.balance = usd("2237.60")
        let result = try #require(draft.result(id: "new"))
        let after = try #require(result.ledger.forecast(for: Trial.everyday, today: Trial.today))
        #expect(after.days == result.forecast.days)
        #expect(after.balanceNow == usd("2237.60"))
        // Prairie Power is settled and is not offered again.
        let next = CheckInDraft(ledger: result.ledger, account: Trial.everyday, today: Trial.today)
        #expect(next.items.map(\.occurrence.name) == ["Summit Mobile"])
        // The other account is untouched.
        #expect(result.ledger.forecast(for: Trial.truck, today: Trial.today)?.days == Trial.ledger.forecast(for: Trial.truck, today: Trial.today)?.days)
    }

    @Test func moreThanExpectedNeedsAReason() throws {
        var draft = draft()
        draft.balance = usd("2500")
        #expect(draft.result(id: "new")?.spent == usd("-62.40"))
        #expect(draft.result(id: "new")?.needsAnswer == true)

        // It was a refund.
        draft.extraIsMoneyIn = true
        let refund = try #require(draft.result(id: "new"))
        #expect(refund.spent == .zero && !refund.needsAnswer)
        #expect(refund.ledger.checkIns.last?.otherMoneyIn == usd("62.40"))
        #expect(refund.forecast.spending.spent == .zero)

        // Or the power bill had not really posted.
        draft.extraIsMoneyIn = false
        draft.items[0].ticked = false
        let notPosted = try #require(draft.result(id: "new"))
        #expect(notPosted.spent == usd("100") && !notPosted.needsAnswer)
        #expect(notPosted.forecast.balance(on: on(2026, 3, 14)) == usd("2500") - usd("162.40") - usd("95") - usd("25.71"))
    }

    @Test func anUnreadableAmountStopsIt() {
        var draft = draft()
        draft.balance = usd("2237.60")
        draft.items[0].amount = nil
        #expect(draft.result(id: "new") == nil)
        draft.items[0].ticked = false
        #expect(draft.result(id: "new") != nil)
    }

    @Test func anUnsavedFirstCheckInHasNothingToCompare() throws {
        var book = Trial.ledger
        book.checkIns = []
        #expect(book.forecast(for: Trial.everyday, today: Trial.today) == nil)
        var draft = CheckInDraft(ledger: book, account: Trial.everyday, today: Trial.today)
        draft.balance = usd("500")
        let result = try #require(draft.result(id: "new"))
        #expect(result.spent == nil && !result.needsAnswer)
    }
}

@Suite struct SpendingTests {
    func add(_ balance: String, on date: CivilDate, to book: inout Ledger) {
        book.checkIns.append(CheckIn(id: "\(date)-\(book.checkIns.count)", account: main, date: date, balance: usd(balance)))
    }

    /// 16 March to 25 March: five days before the new period (16 to 20), five after.
    @Test func splitsAcrossTwoPeriods() {
        var book = ledger(on: on(2026, 3, 15))
        add("800.01", on: on(2026, 3, 25), to: &book)
        let first = book.payPeriod, second = first.next
        let a = book.spending(in: first, for: book.accounts[0]), b = book.spending(in: second, for: book.accounts[0])
        #expect(a.spent + b.spent == usd("199.99"))
        #expect(a.spent == usd("99.99") && b.spent == usd("100"))
        #expect(b.daysUsed == 5)
    }

    @Test func unevenSplit() {
        var book = ledger(on: on(2026, 3, 18))
        add("900", on: on(2026, 3, 28), to: &book)
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("20"))
        #expect(book.spending(in: book.payPeriod.next, for: book.accounts[0]).spent == usd("80"))
    }

    @Test func firstDayOfAPeriodCountsAsItsStart() throws {
        var book = ledger(on: on(2026, 3, 13))
        add("900", on: on(2026, 3, 21), to: &book)
        // All of it belongs to the period that just ended.
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("100"))
        let next = book.spending(in: book.payPeriod.next, for: book.accounts[0])
        #expect(next.spent == .zero && next.daysUsed == 0)
        // All fourteen days are still ahead, at $20 each, and today's comes out with tomorrow's.
        let forecast = try #require(book.forecast(for: main, today: on(2026, 3, 21)))
        #expect(forecast.balanceNow == usd("900"))
        #expect(forecast.balance(on: on(2026, 3, 22)) == usd("860"))
        #expect(forecast.balance(on: on(2026, 4, 3)) == usd("620"))
        #expect(forecast.balance(on: on(2026, 4, 4)) == usd("600"))
    }

    @Test func twoCheckInsOnOneDay() {
        var book = ledger(on: on(2026, 3, 13))
        add("990", on: on(2026, 3, 13), to: &book)
        add("975", on: on(2026, 3, 13), to: &book)
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("25"))
    }

    @Test func overspendingStopsThisPeriodOnly() throws {
        var book = ledger()
        add("600", on: on(2026, 3, 13), to: &book)
        let forecast = try #require(book.forecast(for: main, today: on(2026, 3, 13)))
        #expect(forecast.spending.over == usd("120") && forecast.spending.left == .zero)
        #expect(forecast.balance(on: on(2026, 3, 20)) == usd("600"))
        #expect(forecast.balance(on: on(2026, 4, 3)) == usd("320"))
    }

    /// Nothing is lost when a period turns over without a check-in.
    @Test func allowanceOfAPeriodThatEnded() throws {
        let book = ledger()
        #expect(book.forecast(for: main, today: on(2026, 3, 19))?.balance(on: on(2026, 4, 3)) == usd("440"))
        #expect(book.forecast(for: main, today: on(2026, 3, 20))?.balance(on: on(2026, 4, 3)) == usd("440"))
        #expect(book.forecast(for: main, today: on(2026, 3, 21))?.balance(on: on(2026, 4, 3)) == usd("440"))
        #expect(book.forecast(for: main, today: on(2026, 3, 21))?.balanceNow == usd("720"))
        #expect(book.forecast(for: main, today: on(2026, 4, 5))?.balanceNow == usd("440"))
    }

    /// A check-in on the last day settles the period: what is left over stays in the balance.
    @Test func leftoverIsNotSpentAfterTheLastDay() throws {
        var book = ledger()
        add("900", on: on(2026, 3, 20), to: &book)
        let forecast = try #require(book.forecast(for: main, today: on(2026, 3, 20)))
        #expect(forecast.balance(on: on(2026, 3, 21)) == usd("880"))
    }

    @Test func anAccountWithoutAnAllowance() throws {
        let book = ledger(allowance: "0")
        let forecast = try #require(book.forecast(for: main, today: on(2026, 3, 13)))
        #expect(forecast.days.allSatisfy { $0.balance == usd("1000") })
    }

    @Test func anAllowanceThatStartsLater() throws {
        var book = ledger()
        book.accounts[0].allowances = [Allowance(from: on(2026, 3, 21), amount: usd("140"))]
        let forecast = try #require(book.forecast(for: main, today: on(2026, 3, 13)))
        #expect(forecast.balance(on: on(2026, 3, 20)) == usd("1000"))
        #expect(forecast.balance(on: on(2026, 4, 3)) == usd("860"))
    }
}

@Suite struct LateMoneyTests {
    let due = on(2026, 3, 11)

    func forecast(_ schedule: Schedule, today: CivilDate, checkedIn: CivilDate? = nil) throws -> Forecast {
        var book = ledger([schedule], allowance: "0")
        if let checkedIn { book.checkIns.append(CheckIn(id: "later", account: main, date: checkedIn, balance: usd("1000"))) }
        return try #require(book.forecast(for: main, today: today))
    }

    @Test func automaticBill() throws {
        let item = bill("50", once: due)
        #expect(try forecast(item, today: due - 1).balance(on: due) == usd("950"))
        // Due today, and the day after: expected tomorrow.
        for today in [due, due + 1] {
            let now = try forecast(item, today: today)
            #expect(now.balanceNow == usd("1000") && now.balance(on: today + 1) == usd("950") && now.unconfirmed.count == 1)
        }
        // Two days on, it must have gone.
        #expect(try forecast(item, today: due + 2).balanceNow == usd("950"))
        // Unless a check-in since then did not see it.
        let missed = try forecast(item, today: due + 5, checkedIn: due + 3)
        #expect(missed.balanceNow == usd("1000") && missed.balance(on: due + 6) == usd("950"))
        #expect(missed.unconfirmed.first?.state == .overdue)
    }

    @Test func aBillHePaysHimselfIsNeverTakenAsPosted() throws {
        let now = try forecast(bill("50", once: due, automatic: false), today: due + 10)
        #expect(now.balanceNow == usd("1000") && now.balance(on: due + 11) == usd("950"))
    }

    @Test func directDeposit() throws {
        let item = pay("500", .once(due))
        #expect(try forecast(item, today: due).balance(on: due + 1) == usd("1500"))
        #expect(try forecast(item, today: due + 1).balance(on: due + 2) == usd("1500"))
        #expect(try forecast(item, today: due + 2).balanceNow == usd("1500"))
        // A check-in the next day did not see it: late money in is not counted.
        let late = try forecast(item, today: due + 1, checkedIn: due + 1)
        #expect(late.days.allSatisfy { $0.balance == usd("1000") })
        #expect(late.leftOut.map(\.id.schedule) == ["pay"])
        // A check-in on payday itself says nothing yet.
        #expect(try forecast(item, today: due + 1, checkedIn: due).balance(on: due + 2) == usd("1500"))
    }

    /// A paycheck left unticked on payday is still expected, so ticking it at a check-in matters.
    @Test func aPaycheckInTheBalanceMustBeTicked() throws {
        var book = ledger([pay("500", .once(due))], allowance: "0")
        var draft = CheckInDraft(ledger: book, account: main, today: due)
        draft.balance = usd("1500")
        #expect(draft.items.map(\.ticked) == [false])
        #expect(draft.result(id: "x")?.needsAnswer == true)
        draft.items[0].ticked = true
        let result = try #require(draft.result(id: "x"))
        #expect(result.spent == .zero)
        book = result.ledger
        #expect(book.forecast(for: main, today: due + 3)?.balanceNow == usd("1500"))
    }

    @Test func moneyInHeEntersHimself() throws {
        #expect(try forecast(pay("500", .once(due), automatic: false), today: due + 1).leftOut.count == 1)
    }
}

@Suite struct PostingTests {
    let power = key("power", on(2026, 3, 12))

    func book() -> Ledger {
        var book = ledger([bill("power", "50", once: on(2026, 3, 12))])
        book.checkIns.append(CheckIn(id: "second", account: main, date: on(2026, 3, 13), balance: usd("900")))
        return book
    }

    /// Learning on the 14th that it posted on the 12th changes spending, not the bank's balance.
    @Test func aLateConfirmationJoinsTheCheckInThatHadIt() throws {
        var book = book()
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("100"))
        book.post(power, on: on(2026, 3, 12), amount: usd("60"))
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("40"))
        #expect(book.forecast(for: main, today: on(2026, 3, 14))?.balanceNow == usd("900"))
        book.unpost(power)
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("100"))
        #expect(book.forecast(for: main, today: on(2026, 3, 14))?.balanceNow == usd("900"))
    }

    @Test func aConfirmationSinceTheCheckInMovesTheBalance() {
        var book = book()
        book.post(power, on: on(2026, 3, 14), amount: usd("60"))
        #expect(book.forecast(for: main, today: on(2026, 3, 14))?.balanceNow == usd("840"))
        #expect(book.spending(in: book.payPeriod, for: book.accounts[0]).spent == usd("100"))
    }

    @Test func skippedAndMoved() {
        var book = book()
        book.notes[power] = OccurrenceNote(skipped: true)
        #expect(book.forecast(for: main, today: on(2026, 3, 14))?.balance(on: on(2026, 3, 15)) == usd("870"))
        book.notes[power] = OccurrenceNote(newAmount: usd("70"), newDate: on(2026, 4, 20))
        let forecast = book.forecast(for: main, today: on(2026, 3, 14))
        #expect(forecast?.days[on(2026, 4, 20) - on(2026, 3, 14)].occurrences.map(\.amount) == [usd("-70")])
        #expect(forecast?.unconfirmed.isEmpty == true)
    }
}

@Suite struct SafeToSpendTests {
    let payday = Repeat.weeks(every: 2, from: on(2026, 3, 20))

    /// The paycheck of 6 March is already in the starting balance.
    func pay(_ amount: String, _ repeats: Repeat) -> Schedule {
        var schedule = ForecastEngineTests.pay(amount, repeats)
        schedule.activeFrom = on(2026, 3, 7)
        return schedule
    }

    /// $900, a $300 floor, $2,100 on the 20th, a $2,400 bill on the 21st: nothing is free.
    @Test func aBillJustAfterPaydayHoldsItDown() throws {
        let book = ledger([pay("2100", payday), bill("rent", "2400", once: on(2026, 3, 21))], balance: "900", allowance: "0", floor: "300")
        let safe = try #require(book.forecast(for: main, today: on(2026, 3, 13))).safeToSpend
        #expect(safe.amount == usd("300"))
        #expect(safe.heldDownBy?.name == "rent")
        #expect(safe.until == on(2026, 3, 20))
    }

    @Test func theExampleInTheResearch() throws {
        let book = ledger([pay("2100", payday), bill("rent", "2700", once: on(2026, 3, 21))], balance: "900", allowance: "0", floor: "300")
        let safe = try #require(book.forecast(for: main, today: on(2026, 3, 13))).safeToSpend
        #expect(safe.amount == .zero)
    }

    /// After payday the next period's everyday spending counts; before it, this period's does not.
    @Test func nextPeriodsAllowanceCounts() throws {
        // 20 March: 900 + 2100. 21 to 30 March: ten days at $20, then 2,400 goes out.
        let book = ledger([pay("2100", payday), bill("rent", "2400", once: on(2026, 3, 30))], balance: "900", floor: "300")
        let safe = try #require(book.forecast(for: main, today: on(2026, 3, 13))).safeToSpend
        // 600, less $20 a day from 21 March to 2 April, less the floor.
        #expect(safe.amount == usd("40"))
        #expect(safe.heldDownBy?.name == "rent")
    }

    @Test func alreadyShort() throws {
        let book = ledger([pay("2100", payday), bill("rent", "800", once: on(2026, 3, 16))], balance: "900", allowance: "0", floor: "300")
        #expect(book.forecast(for: main, today: on(2026, 3, 13))?.safeToSpend.amount == usd("-200"))
    }

    @Test func noPaycheckComing() throws {
        let book = ledger([bill("rent", "400", once: on(2026, 3, 25))], allowance: "0")
        let safe = try #require(book.forecast(for: main, today: on(2026, 3, 13))).safeToSpend
        #expect(safe.amount == usd("600") && safe.until == nil)
    }

    /// The next two paydays are far apart only when a holiday moves one; the window still ends at the second.
    @Test func looksOnlyOnePeriodPastPayday() throws {
        let book = ledger([pay("2100", payday), bill("tax", "9000", once: on(2026, 4, 10))], balance: "900", allowance: "0")
        #expect(book.forecast(for: main, today: on(2026, 3, 13))?.safeToSpend.amount == usd("900"))
    }
}

@Suite struct YearTests {
    /// Whatever the day, the last balance is the check-in, plus everything that moved, less every allowance.
    @Test func everyCentIsAccountedFor() throws {
        for ahead in 0..<60 {
            let today = Trial.today + ahead
            let forecast = try #require(Trial.ledger.forecast(for: Trial.everyday, today: today))
            #expect(forecast.days.count == 366)
            var period = Trial.ledger.payPeriod, allowance = Cents.zero
            while period.end <= today + 365 { allowance += usd("280"); period = period.next }
            allowance += usd("280").share(from: 0, to: today + 365 - period.start + 1, of: 14)
            let moved = Trial.ledger.occurrences(for: Trial.everyday, in: on(2026, 3, 7)...(today + 365), today: today)
                .filter { $0.placement != .leftOut }.reduce(Cents.zero) { $0 + $1.amount }
            #expect(forecast.days.last?.balance == usd("2600") + moved - allowance, "\(today)")
        }
    }

    @Test func aYearForThreeAccountsIsQuick() throws {
        var book = Trial.ledger
        book.accounts.append(Account(id: "spending", name: "Spending"))
        book.checkIns.append(CheckIn(id: "s", account: "spending", date: on(2026, 3, 6), balance: 0))
        // Three years of confirmed history.
        for schedule in book.schedules.indices { book.schedules[schedule].activeFrom = on(2023, 3, 7) }
        for occurrence in book.occurrences(for: Trial.everyday, in: on(2023, 3, 7)...on(2026, 3, 5), today: Trial.today) {
            book.notes[occurrence.id] = OccurrenceNote(posting: .init(date: occurrence.expected, amount: occurrence.amount.magnitude))
        }
        let clock = ContinuousClock()
        let time = clock.measure { for account in book.accounts { _ = book.forecast(for: account.id, today: Trial.today) } }
        print("A year for three accounts, debug build: \(time)")
        #expect(time < .milliseconds(500))
    }
}
