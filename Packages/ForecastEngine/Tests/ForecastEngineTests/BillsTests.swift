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
