import Testing
@testable import ForecastEngine

@Suite struct RepeatTests {
    @Test func monthEnds() {
        let last = Repeat.months(every: 1, on: .last, from: on(2027, 1, 1))
        #expect(last.dates(in: on(2027, 1, 1)...on(2027, 4, 30)) == [on(2027, 1, 31), on(2027, 2, 28), on(2027, 3, 31), on(2027, 4, 30)])
        let thirtieth = Repeat.months(every: 1, on: .day(30), from: on(2028, 1, 1))
        #expect(thirtieth.dates(in: on(2028, 1, 1)...on(2028, 3, 31)) == [on(2028, 1, 30), on(2028, 2, 29), on(2028, 3, 30)])
    }

    @Test func everyFewMonthsAndYearly() {
        let halfYear = Repeat.months(every: 6, on: .day(15), from: on(2026, 2, 15))
        #expect(halfYear.dates(in: on(2026, 1, 1)...on(2027, 12, 31)) == [on(2026, 2, 15), on(2026, 8, 15), on(2027, 2, 15), on(2027, 8, 15)])
        // Counts backward from its month as well.
        #expect(halfYear.dates(in: on(2025, 1, 1)...on(2025, 12, 31)) == [on(2025, 2, 15), on(2025, 8, 15)])
        let leap = Repeat.months(every: 12, on: .day(29), from: on(2028, 2, 29))
        #expect(leap.dates(in: on(2027, 1, 1)...on(2028, 12, 31)) == [on(2027, 2, 28), on(2028, 2, 29)])
    }

    @Test func weeksEitherSideOfTheirDate() {
        let weeks = Repeat.weeks(every: 2, from: on(2026, 12, 18))
        #expect(weeks.dates(in: on(2026, 11, 30)...on(2027, 1, 2)) == [on(2026, 12, 4), on(2026, 12, 18), on(2027, 1, 1)])
        #expect(weeks.dates(in: on(2026, 12, 19)...on(2026, 12, 31)).isEmpty)
        #expect(Repeat.once(on(2026, 5, 5)).dates(in: on(2026, 5, 5)...on(2026, 5, 5)) == [on(2026, 5, 5)])
    }
}

@Suite struct PaydayTests {
    /// Every other Friday, counted from 18 December 2026.
    let schedule = pay("100", .weeks(every: 2, from: on(2026, 12, 18)))

    func arrivals(_ year: Int) -> [CivilDate] {
        var all = schedule
        all.activeFrom = on(2020, 1, 1)
        return all.dates(expectedIn: on(year, 1, 1)...on(year, 12, 31)).map(\.expected)
    }

    @Test func newYearsDayPaysTheDayBefore() {
        let dates = schedule.dates(expectedIn: on(2026, 12, 1)...on(2027, 1, 31))
        #expect(dates.map(\.expected) == [on(2026, 12, 4), on(2026, 12, 18), on(2026, 12, 31), on(2027, 1, 15), on(2027, 1, 29)])
        #expect(dates[2].due == on(2027, 1, 1))
    }

    @Test func extraPaychecksFallOutByThemselves() {
        func three(_ year: Int) -> [Int] { (1...12).filter { month in arrivals(year).filter { $0.month == month }.count == 3 } }
        #expect(arrivals(2027).count == 26)
        #expect(three(2027) == [7, 12])
        // The holiday brings a 27th paycheck into 2026 and gives December three.
        #expect(arrivals(2026).count == 27)
        #expect(three(2026).contains(12))
    }

    @Test func everyYearHasTwentySixOrSeven() {
        for year in 2025...2040 { #expect((26...27).contains(arrivals(year).count), "\(year)") }
    }
}

@Suite struct ScheduleTests {
    @Test func dueDateAndUsualDate() {
        var loan = bill("10", once: on(2026, 3, 19))
        loan.repeats = .months(every: 1, on: .day(19), from: on(2026, 1, 1))
        loan.usualLag = 4
        let dates = loan.dates(expectedIn: on(2026, 3, 1)...on(2026, 3, 31))
        #expect(dates.count == 1 && dates[0].due == on(2026, 3, 19) && dates[0].expected == on(2026, 3, 23))
    }

    @Test func activeDates() {
        var monthly = bill("10", once: on(2026, 3, 19))
        monthly.repeats = .months(every: 1, on: .day(5), from: on(2026, 1, 1))
        monthly.activeFrom = on(2026, 2, 1)
        monthly.activeTo = on(2026, 4, 5)
        #expect(monthly.dates(expectedIn: on(2026, 1, 1)...on(2026, 12, 31)).map(\.expected) == [on(2026, 2, 5), on(2026, 3, 5), on(2026, 4, 5)])
    }

    @Test func amounts() {
        let past = [
            PastAmount(date: on(2025, 6, 10), amount: 9000), PastAmount(date: on(2026, 4, 10), amount: 10_000),
            PastAmount(date: on(2026, 5, 10), amount: 10_001), PastAmount(date: on(2026, 7, 10), amount: 99_999),
        ]
        let june = on(2026, 6, 10)
        func expect(_ rule: AmountRule, _ cents: Int, moneyIn: Bool = false, history: [PastAmount]? = nil) {
            #expect(rule.amount(on: june, moneyIn: moneyIn, history: history ?? past) == Cents(cents), "\(rule)")
        }
        expect(.fixed(500), 500)
        expect(.last(estimate: 500), 10_001)
        expect(.last(estimate: 500), 500, history: [])
        expect(.average(of: 2, estimate: 500), 10_001)
        expect(.average(of: 3, estimate: 500), 9667)
        expect(.sameMonthLastYear(estimate: 500), 9000)
        expect(.range(low: 100, high: 900), 900)
        expect(.range(low: 100, high: 900), 100, moneyIn: true)
        expect(.byMonth((1...12).map { Cents($0 * 100) }), 600)
    }

    @Test func paycheckSplits() {
        let split = DepositSplit(from: on(2026, 1, 1), parts: [.init("truck", 30_000), .init("main", nil)])
        #expect(split.divide(240_000).map(\.amount) == [30_000, 210_000])
        #expect(split.divide(20_000).map(\.amount) == [20_000, 0])
    }

    /// A deposit change counts from its paycheck, even when a holiday moves that paycheck earlier.
    @Test func splitChangesFromItsPaycheck() {
        var book = ledger([pay("2400", .weeks(every: 2, from: on(2026, 12, 18)))], on: on(2026, 12, 5))
        book.accounts.append(Account(id: "spending", name: "Spending"))
        book.schedules[0].money = .paycheck([
            DepositSplit(from: on(2026, 1, 1), parts: [.init(main, nil)]),
            DepositSplit(from: on(2027, 1, 1), parts: [.init("spending", 40_000), .init(main, nil)]),
        ])
        let found = book.occurrences(for: main, in: on(2026, 12, 6)...on(2027, 1, 20), today: on(2026, 12, 6))
        #expect(found.map(\.expected) == [on(2026, 12, 18), on(2026, 12, 31), on(2027, 1, 15)])
        #expect(found.map(\.amount) == [240_000, 200_000, 200_000])
        #expect(book.occurrences(for: "spending", in: on(2026, 12, 6)...on(2027, 1, 20), today: on(2026, 12, 6)).map(\.amount) == [40_000, 40_000])
    }

    @Test func aBillMovesAccountsFromADate() {
        var monthly = bill("power", "50", once: on(2026, 4, 1))
        monthly.repeats = .months(every: 1, on: .day(1), from: on(2026, 1, 1))
        monthly.money = .bill([Home(from: on(2026, 1, 1), account: main), Home(from: on(2026, 6, 1), account: "bills")])
        var book = ledger([monthly])
        book.accounts.append(Account(id: "bills", name: "Bills"))
        let range = on(2026, 4, 1)...on(2026, 7, 31)
        #expect(book.occurrences(for: main, in: range, today: on(2026, 3, 13)).map(\.expected) == [on(2026, 4, 1), on(2026, 5, 1)])
        #expect(book.occurrences(for: "bills", in: range, today: on(2026, 3, 13)).map(\.expected) == [on(2026, 6, 1), on(2026, 7, 1)])
    }

    @Test func aTransferLeavesOneAccountAndReachesTheOther() {
        var move = bill("move", "75", once: on(2026, 3, 20))
        move.money = .transfer(from: main, to: "truck")
        let book = ledger([move])
        let range = on(2026, 3, 1)...on(2026, 3, 31)
        #expect(book.occurrences(for: main, in: range, today: on(2026, 3, 13)).map(\.amount) == [-7500])
        #expect(book.occurrences(for: "truck", in: range, today: on(2026, 3, 13)).map(\.amount) == [7500])
    }
}
