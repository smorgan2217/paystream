import Testing
@testable import ForecastEngine

@Suite struct CentsTests {
    @Test(arguments: [
        ("1234.56", 123_456), ("$1,234.56", 123_456), (" $ 1,234.5 ", 123_450), ("20", 2000), (".5", 50), ("7.", 700),
        ("-20", -2000), ("−$20.01", -2001), ("$-20", -2000), ("(20.00)", -2000), ("0", 0), ("1,234,567.89", 123_456_789),
    ])
    func reads(text: String, cents: Int) { #expect(Cents(parsing: text) == Cents(cents)) }

    @Test(arguments: ["", "$", ".", "-", "abc", "1.234", "1.2.3", "1,23", "12,34.00", "1,,234", "--5", "1e5", "٣", "9999999999999"])
    func refuses(text: String) { #expect(Cents(parsing: text) == nil) }

    @Test func writes() {
        #expect(Cents(123_456).formatted == "$1,234.56")
        #expect(Cents(-5).formatted == "−$0.05")
        #expect(Cents(100_000_000).formatted == "$1,000,000.00")
        #expect(Cents(-123_456).plain == "-1,234.56")
        #expect(Cents(dollars: -3, cents: 25) == Cents(-325))
    }

    @Test func readsBackWhatItWrites() {
        for value in stride(from: -250_000, through: 250_000, by: 37) {
            #expect(Cents(parsing: Cents(value).formatted) == Cents(value))
            #expect(Cents(parsing: Cents(value).plain) == Cents(value))
        }
    }

    @Test func speaks() {
        #expect(Cents(-14250).spoken == "minus 142 dollars and 50 cents")
        #expect(Cents(100).spoken == "1 dollar")
        #expect(Cents(1).spoken == "1 cent")
        #expect(Cents(0).spoken == "0 dollars")
    }

    @Test func sharesAddUp() {
        for total in [-1001, -1, 0, 1, 8000, 28_001] {
            for count in 1...31 {
                let parts = (0..<count).map { Cents(total).share(from: $0, to: $0 + 1, of: count) }
                #expect(parts.reduce(.zero, +) == Cents(total))
            }
        }
    }
}

@Suite struct CivilDateTests {
    @Test func everyDayForTwoCenturies() {
        var number = CivilDate(1900, 1, 1)!.dayNumber
        for year in 1900...2100 {
            for month in 1...12 {
                for day in 1...CivilDate.daysIn(month: month, year: year) {
                    let date = CivilDate(year, month, day)!
                    #expect(date.dayNumber == number)
                    #expect(date.parts == (year, month, day))
                    number += 1
                }
            }
        }
    }

    @Test func knownDays() {
        #expect(CivilDate(dayNumber: 0) == on(1970, 1, 1))
        #expect(on(2026, 12, 17).weekday == .thursday)
        #expect(on(2028, 2, 29).weekday == .tuesday)
        #expect(CivilDate(2027, 2, 29) == nil)
        #expect(CivilDate(2026, 13, 1) == nil)
        #expect(CivilDate(clamping: 2027, 2, 31) == on(2027, 2, 28))
        #expect("\(on(2026, 3, 6))" == "2026-03-06")
        #expect(CivilDate("2026-03-06") == on(2026, 3, 6))
        #expect(CivilDate("2026-02-30") == nil)
    }

    @Test func daylightSavingDoesNotExist() {
        #expect(on(2026, 3, 9) - on(2026, 3, 7) == 2)
        #expect(on(2026, 11, 1) + 1 == on(2026, 11, 2))
    }
}

@Suite struct BankCalendarTests {
    /// From the Federal Reserve's published list, K.8.
    @Test func publishedHolidays() {
        let closed = [
            on(2026, 1, 1), on(2026, 1, 19), on(2026, 2, 16), on(2026, 5, 25), on(2026, 6, 19), on(2026, 9, 7), on(2026, 10, 12), on(2026, 11, 11), on(2026, 11, 26), on(2026, 12, 25),
            on(2027, 1, 1), on(2027, 1, 18), on(2027, 2, 15), on(2027, 5, 31), on(2027, 7, 5), on(2027, 9, 6), on(2027, 10, 11), on(2027, 11, 11), on(2027, 11, 25),
            on(2028, 1, 17), on(2028, 2, 21), on(2028, 5, 29), on(2028, 6, 19), on(2028, 7, 4), on(2028, 9, 4), on(2028, 10, 9), on(2028, 11, 23), on(2028, 12, 25),
        ]
        var date = on(2026, 1, 1)
        while date <= on(2028, 12, 31) {
            let weekend = date.weekday == .saturday || date.weekday == .sunday
            #expect(BankCalendar.isBusinessDay(date) == (!weekend && !closed.contains(date)), "\(date)")
            date = date + 1
        }
    }

    @Test func fridayBeforeASaturdayHolidayIsOpen() {
        for date in [on(2026, 7, 3), on(2027, 6, 18), on(2027, 12, 24), on(2027, 12, 31), on(2028, 11, 10)] {
            #expect(BankCalendar.isBusinessDay(date))
        }
    }

    @Test func movesOffClosedDays() {
        #expect(BusinessDayRule.previous.apply(to: on(2027, 1, 9)) == on(2027, 1, 8))
        #expect(BusinessDayRule.previous.apply(to: on(2027, 5, 9)) == on(2027, 5, 7))
        #expect(BusinessDayRule.next.apply(to: on(2027, 7, 3)) == on(2027, 7, 6))
        #expect(BusinessDayRule.none.apply(to: on(2027, 7, 4)) == on(2027, 7, 4))
    }
}
