import ForecastEngine
import ForecastSamples
import Testing

@Suite struct BillsTests {
    /// The figures on the approved Bills canvas, option B.
    @Test func comingUpByPayPeriod() {
        let groups = Trial.ledger.billGroups(today: Trial.today)
        #expect(groups.map(\.kind) == [.thisPeriod, .nextPeriod, .later])
        #expect(groups[0].items.map(\.name) == ["Summit Mobile", "Home payment", "City water and trash", "Tunebox", "Paycheck"])
        #expect(groups[0].moneyOut == usd("1644.19") && groups[0].moneyIn == usd("2400"))
        #expect(groups[0].end == on(2026, 3, 20))
        #expect(groups[1].items.map(\.name) == ["Plains Internet", "Small loan", "Card payment", "Insurance", "Valley Gas", "Paycheck"])
        #expect(groups[1].moneyOut == usd("1006.40"))
        #expect(groups[2].items.map(\.name) == ["Truck payment", "Prairie Power"])
        #expect(groups[2].items.map(\.date) == [on(2026, 4, 9), on(2026, 4, 10)])
    }

    @Test func itemsAcrossAccounts() throws {
        let pay = try #require(Trial.ledger.billItems(in: on(2026, 3, 20)...on(2026, 3, 20), today: Trial.today).first)
        #expect(pay.amount == usd("2400") && pay.direction == .moneyIn && Set(pay.accounts) == [Trial.truck, Trial.everyday])
        let water = Trial.ledger.billItems(in: on(2026, 3, 17)...on(2026, 3, 17), today: Trial.today)
        #expect(water.map(\.estimated) == [true])
        let gas = Trial.ledger.billItems(in: on(2026, 3, 30)...on(2026, 3, 30), today: Trial.today)
        #expect(gas.first?.amount == usd("118.40") && gas.first?.estimated == false)
        let home = Trial.ledger.billItems(in: on(2026, 3, 16)...on(2026, 3, 16), today: Trial.today).first
        #expect(home?.automatic == false && home?.due == on(2026, 3, 1) && home?.lastDay == on(2026, 3, 16))
    }

    @Test func aTransferIsOneItemAndInNeitherTotal() {
        var book = Trial.ledger
        book.schedules.append(Schedule(id: "save", name: "To truck", money: .transfer(from: Trial.everyday, to: Trial.truck),
            repeats: .months(every: 1, on: .day(15), from: on(2026, 1, 1)), amount: .fixed(usd("50")), activeFrom: on(2026, 3, 1)))
        let groups = book.billGroups(today: Trial.today)
        let transfer = groups[0].items.filter { $0.name == "To truck" }
        #expect(transfer.count == 1 && transfer[0].direction == .transfer && transfer[0].amount == usd("50"))
        #expect(groups[0].moneyOut == usd("1644.19"))
    }

    @Test func calendarDays() {
        let month = Trial.ledger.billMonth(year: 2026, month: 3, today: Trial.today)
        let days = month.days
        #expect(month.last == on(2026, 3, 31) && month.moneyIn == usd("2400")) // the sample starts Mar 7, after the Mar 6 payday
        #expect(days[on(2026, 3, 10)]?.map(\.name) == ["Prairie Power"])
        #expect(days[on(2026, 3, 20)]?.map(\.name) == ["Paycheck"])
        #expect(days[on(2026, 3, 2)] == nil)
        #expect(days.keys.allSatisfy { $0.month == 3 })
    }

    /// Every repeat the spec names gives the right next dates (spec, section 3).
    @Test func everyRepeatGivesItsDates() {
        func dates(_ repeats: Repeat, _ rule: BusinessDayRule = .none, lag: Int = 0) -> [CivilDate] {
            let book = ledger([], allowance: "0").savingSchedule(nil, Schedule(id: "x", name: "X", money: .bill([Home(from: on(2026, 1, 1), account: main)]),
                repeats: repeats, businessDays: rule, usualLag: lag, amount: .fixed(usd("10")), activeFrom: on(2026, 1, 1)),
                firstDue: repeats.dates(in: on(2026, 1, 1)...on(2028, 1, 1)).first!, today: on(2026, 1, 1), newID: "x")
            return book.billItems(in: on(2026, 1, 1)...on(2027, 12, 31), today: on(2026, 1, 1)).prefix(4).map(\.date)
        }
        #expect(dates(.weeks(every: 3, from: on(2026, 1, 5))) == [on(2026, 1, 5), on(2026, 1, 26), on(2026, 2, 16), on(2026, 3, 9)])
        #expect(dates(.months(every: 1, on: .last, from: on(2026, 1, 1))) == [on(2026, 1, 31), on(2026, 2, 28), on(2026, 3, 31), on(2026, 4, 30)])
        #expect(dates(.months(every: 3, on: .day(15), from: on(2026, 2, 1))) == [on(2026, 2, 15), on(2026, 5, 15), on(2026, 8, 15), on(2026, 11, 15)])
        #expect(dates(.months(every: 12, on: .day(29), from: on(2026, 6, 1))) == [on(2026, 6, 29), on(2027, 6, 29)])
        #expect(dates(.once(on(2026, 9, 3))) == [on(2026, 9, 3)])
        // Due the 1st, reaches the account 15 days later, moved to the business day after.
        #expect(dates(.months(every: 1, on: .day(1), from: on(2026, 1, 1)), .next, lag: 15).prefix(2) == [on(2026, 1, 16), on(2026, 2, 17)]) // Feb 16 is Presidents Day
    }

    @Test func everyAmountRule() {
        let rules: [AmountRule] = [.fixed(usd("10")), .last(estimate: usd("20")), .average(of: 3, estimate: usd("30")),
            .sameMonthLastYear(estimate: usd("40")), .range(low: usd("50"), high: usd("60")),
            .byMonth((1...12).map { Cents(dollars: $0 * 10) })]
        let amounts = rules.map { rule in
            ledger([Schedule(id: "x", name: "X", money: .bill([Home(from: on(2026, 1, 1), account: main)]),
                repeats: .once(on(2026, 3, 9)), amount: rule, activeFrom: on(2026, 1, 1))], allowance: "0")
                .billItems(in: on(2026, 3, 9)...on(2026, 3, 9), today: on(2026, 3, 6)).first?.amount
        }
        #expect(amounts == [usd("10"), usd("20"), usd("30"), usd("40"), usd("60"), usd("30")])
    }

    /// A bill that moves to another account from its next time keeps its past in the old one.
    @Test func movingABillToAnotherAccount() throws {
        var form = try #require(Trial.ledger.schedules.first { $0.id == "internet" })
        form.money = .bill([Home(from: Trial.today, account: Trial.truck)])
        let book = Trial.ledger.savingSchedule("internet", form, firstDue: on(2026, 4, 22), today: on(2026, 3, 25), newID: "internet-2")
        #expect(book.billItems(in: on(2026, 3, 22)...on(2026, 3, 22), today: on(2026, 3, 25)).first?.accounts == [Trial.everyday])
        #expect(book.billItems(in: on(2026, 4, 22)...on(2026, 4, 22), today: on(2026, 3, 25)).first?.accounts == [Trial.truck])
        #expect(!book.uses(of: Trial.everyday, today: on(2026, 3, 25)).contains("Plains Internet"))
        #expect(book.uses(of: Trial.truck, today: on(2026, 3, 25)).contains("Plains Internet"))
    }

    @Test func removingABillKeepsItsHistory() throws {
        var book = Trial.ledger
        book.post(OccurrenceID(schedule: "internet", due: on(2026, 3, 22), account: Trial.everyday), on: on(2026, 3, 23), amount: usd("70"))
        let removed = book.stoppingSchedule("internet", today: on(2026, 3, 25))
        #expect(removed.billItems(in: on(2026, 3, 22)...on(2026, 3, 23), today: on(2026, 3, 25)).filter { $0.name == "Plains Internet" }.map(\.posted) == [true])
        #expect(removed.billItems(in: on(2026, 3, 25)...on(2026, 12, 31), today: on(2026, 3, 25)).filter { $0.name == "Plains Internet" }.isEmpty)
        #expect(removed.finishedSchedules(today: on(2026, 3, 25)).map(\.name) == ["Plains Internet"])
    }

    @Test func aNewNameOrGraceChangesOnlyThat() throws {
        var form = try #require(Trial.ledger.schedules.first { $0.id == "loan" })
        form.name = "Credit union loan"
        form.grace = 5
        let book = Trial.ledger.savingSchedule("loan", form, firstDue: on(2026, 4, 19), today: on(2026, 3, 25), newID: "new")
        #expect(book.schedules.count == Trial.ledger.schedules.count)
        #expect(book.schedules.first { $0.id == "loan" }?.name == "Credit union loan")
    }

    @Test func aNewAmountRuleCountsFromTheNextTime() throws {
        var form = try #require(Trial.ledger.schedules.first { $0.id == "water" })
        form.amount = .fixed(usd("90"))
        let book = Trial.ledger.savingSchedule("water", form, firstDue: on(2026, 4, 17), today: on(2026, 3, 25), newID: "water-2")
        #expect(book.billItems(in: on(2026, 3, 17)...on(2026, 3, 17), today: on(2026, 3, 25)).first?.amount == usd("84.20"))
        #expect(book.billItems(in: on(2026, 4, 17)...on(2026, 4, 17), today: on(2026, 3, 25)).first?.amount == usd("90"))
    }
}

/// Found by the Sprint 2.4 review (S24-R2 to R7). Each failed before its fix.
@Suite struct BillChangeTests {
    let today = on(2026, 3, 25)

    /// The form rebuilds a repeat from the next due date, as the editor does.
    func asEdited(_ schedule: Schedule, in book: Ledger) -> (Schedule, CivilDate) {
        let next = book.nextUnseenPayday(of: schedule.id, today: today)!.due
        var form = schedule
        switch schedule.repeats {
        case .months(let every, let on, _): form.repeats = .months(every: every, on: on, from: next)
        case .weeks(let every, _): form.repeats = .weeks(every: every, from: next)
        case .once: break
        }
        if case .bill = schedule.money { form.money = .bill([Home(from: next, account: schedule.splitAccounts(on: next)[0])]) }
        return (form, next)
    }

    @Test func savingUnchangedChangesNothing() {
        for schedule in Trial.ledger.schedules {
            let (form, next) = asEdited(schedule, in: Trial.ledger)
            #expect(Trial.ledger.savingSchedule(schedule.id, form, firstDue: next, today: today, newID: "x") == Trial.ledger, "\(schedule.name)")
        }
    }

    @Test func aLongerLagCountsTheBillOnce() throws {
        var (form, next) = asEdited(try #require(Trial.ledger.schedules.first { $0.id == "internet" }), in: Trial.ledger)
        form.usualLag = 15
        let book = Trial.ledger.savingSchedule("internet", form, firstDue: next, today: today, newID: "x")
        let items = book.billItems(in: today...on(2026, 6, 30), today: today).filter { $0.name == "Plains Internet" }
        #expect(Set(items.map(\.due)).count == items.count)
        #expect(items.first?.date == on(2026, 5, 7))
    }

    @Test func aShorterLagKeepsTheNextTime() throws {
        var (form, next) = asEdited(try #require(Trial.ledger.schedules.first { $0.id == "loan" }), in: Trial.ledger)
        form.usualLag = 0
        let book = Trial.ledger.savingSchedule("loan", form, firstDue: next, today: today, newID: "x")
        #expect(book.billItems(in: today...on(2026, 5, 31), today: today).filter { $0.name == "Small loan" }.map(\.date)
                == [on(2026, 4, 19), on(2026, 5, 19)])
    }

    @Test func movingToAnEarlierDayKeepsTheTimeNamed() throws {
        var form = try #require(Trial.ledger.schedules.first { $0.id == "insurance" })
        form.repeats = .months(every: 1, on: .day(5), from: on(2026, 4, 5))
        form.money = .bill([Home(from: on(2026, 4, 5), account: Trial.everyday)])
        let book = Trial.ledger.savingSchedule("insurance", form, firstDue: on(2026, 4, 5), today: on(2026, 3, 28), newID: "x")
        #expect(book.billItems(in: on(2026, 3, 28)...on(2026, 5, 31), today: on(2026, 3, 28)).filter { $0.name == "Insurance" }.map(\.date)
                == [on(2026, 4, 5), on(2026, 5, 5)])
    }

    @Test func removingAOneTimeBillThatPostedKeepsIt() throws {
        var book = ledger([bill("40", once: on(2026, 3, 30))], allowance: "0")
        let id = OccurrenceID(schedule: book.schedules[0].id, due: on(2026, 3, 30), account: main)
        book.post(id, on: on(2026, 3, 24), amount: usd("40"))
        let before = try #require(book.forecast(for: main, today: today)).balance(on: on(2026, 3, 31))
        let removed = book.stoppingSchedule(book.schedules[0].id, today: today)
        #expect(removed.schedules.count == 1 && removed.notes[id]?.posting != nil)
        #expect(removed.forecast(for: main, today: today)?.balance(on: on(2026, 3, 31)) == before)
    }

    @Test func estimatesKeepTheirHistoryAcrossAChange() throws {
        var book = Trial.ledger
        book.post(OccurrenceID(schedule: "water", due: on(2026, 3, 17), account: Trial.everyday), on: on(2026, 3, 17), amount: usd("99"))
        var (form, next) = asEdited(try #require(book.schedules.first { $0.id == "water" }), in: book)
        form.automatic = false
        let changed = book.savingSchedule("water", form, firstDue: next, today: today, newID: "x")
        #expect(changed.schedules.count == book.schedules.count + 1)
        #expect(changed.billItems(in: on(2026, 4, 17)...on(2026, 4, 17), today: today).first?.amount == usd("99"))
    }

    /// A bill already sent keeps the amount it was sent for.
    @Test func aPaidTimeKeepsItsForm() throws {
        var book = Trial.ledger
        book.notes[OccurrenceID(schedule: "home", due: on(2026, 4, 1), account: Trial.everyday)] = OccurrenceNote(paid: true)
        var (form, _) = asEdited(try #require(book.schedules.first { $0.id == "home" }), in: book)
        form.amount = .fixed(usd("1500"))
        let changed = book.savingSchedule("home", form, firstDue: on(2026, 4, 1), today: today, newID: "x")
        let items = changed.billItems(in: today...on(2026, 5, 31), today: today).filter { $0.name == "Home payment" }
        #expect(items.map(\.amount) == [usd("1450"), usd("1500")])
    }

    /// Every N weeks or months, any N (spec, section 3).
    @Test func anyNumberOfWeeksOrMonths() {
        let every3Weeks = Repeat.weeks(every: 3, from: on(2026, 1, 5))
        #expect(every3Weeks.dates(in: on(2026, 1, 1)...on(2026, 2, 28)) == [on(2026, 1, 5), on(2026, 1, 26), on(2026, 2, 16)])
        let every2Months = Repeat.months(every: 2, on: .day(10), from: on(2026, 1, 1))
        #expect(every2Months.dates(in: on(2026, 1, 1)...on(2026, 6, 30)) == [on(2026, 1, 10), on(2026, 3, 10), on(2026, 5, 10)])
    }
}
