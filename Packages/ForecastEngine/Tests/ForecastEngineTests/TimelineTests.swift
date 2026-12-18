import Testing
@testable import ForecastEngine

/// The Timeline (Sprint 2.5): a full month of made-up bills against a hand-worked answer, then Posted, Skip and Move.
@Suite struct TimelineTests {
    static func monthly(_ id: ScheduleID, _ amount: String, day: Int, rule: BusinessDayRule = .none, lag: Int = 0) -> Schedule {
        Schedule(id: id, name: id.rawValue, money: .bill([Home(from: on(2026, 1, 1), account: main)]),
                 repeats: .months(every: 1, on: .day(day), from: on(2026, 1, day)), businessDays: rule, usualLag: lag,
                 amount: .fixed(usd(amount)), activeFrom: on(2026, 3, 1))
    }

    /// Check-in of $1,000.00 on Friday 6 March 2026, no everyday spending, a $300 floor.
    static let month = ledger([
        pay("2100", .weeks(every: 2, from: on(2026, 3, 13))),
        monthly("Power", "162.40", day: 10),
        monthly("Phone", "95", day: 14, rule: .next),      // Saturday the 14th: leaves Monday the 16th
        monthly("Rent", "1450", day: 16),
        monthly("Water", "84.20", day: 17, lag: 1),        // due the 17th, leaves the 18th
        monthly("Music", "14.99", day: 18),
        bill("Gift", "40", once: on(2026, 4, 1)),
    ], balance: "1000", on: on(2026, 3, 6), allowance: "0", floor: "300")

    /// Worked by hand, end of each day, 6 March to 5 April.
    static let handWorked: [(CivilDate, String)] = [
        (on(2026, 3, 6), "1000.00"), (on(2026, 3, 9), "1000.00"),
        (on(2026, 3, 10), "837.60"),                 // − 162.40 power
        (on(2026, 3, 12), "837.60"),
        (on(2026, 3, 13), "2937.60"),                // + 2,100 pay
        (on(2026, 3, 14), "2937.60"), (on(2026, 3, 15), "2937.60"),
        (on(2026, 3, 16), "1392.60"),                // − 1,450 rent − 95 phone
        (on(2026, 3, 17), "1392.60"),
        (on(2026, 3, 18), "1293.41"),                // − 84.20 water − 14.99 music
        (on(2026, 3, 26), "1293.41"),
        (on(2026, 3, 27), "3393.41"),                // + 2,100 pay
        (on(2026, 3, 31), "3393.41"),
        (on(2026, 4, 1), "3353.41"),                 // − 40 gift
        (on(2026, 4, 5), "3353.41"),
    ]

    @Test func aFullMonthMatchesTheHandWorkedAnswer() throws {
        let timeline = try #require(Self.month.timeline(for: main, today: on(2026, 3, 6), days: 30))
        #expect(timeline.points.count == 31)
        let byDate = Dictionary(uniqueKeysWithValues: timeline.points.map { ($0.date, $0.balance) })
        for (date, balance) in Self.handWorked {
            #expect(byDate[date] == usd(balance), "\(date)")
        }
        #expect(timeline.low.date == on(2026, 3, 10) && timeline.low.balance == usd("837.60"))
        #expect(timeline.low.underFloor == .zero)

        #expect(timeline.rows.map(\.occurrence.name) == ["Power", "Pay", "Phone", "Rent", "Music", "Water", "Pay", "Gift"])
        #expect(timeline.rows.map(\.date) == [on(2026, 3, 10), on(2026, 3, 13), on(2026, 3, 16), on(2026, 3, 16),
                                              on(2026, 3, 18), on(2026, 3, 18), on(2026, 3, 27), on(2026, 4, 1)])
        // The end-of-day balance sits on the last row of each day only.
        #expect(timeline.rows.map(\.balanceAfter) == [usd("837.60"), usd("2937.60"), nil, usd("1392.60"),
                                                       nil, usd("1293.41"), usd("3393.41"), usd("3353.41")])
        #expect(timeline.rows.allSatisfy { $0.status == .expected })
    }

    @Test func skipLeavesItOutAndCanBeTakenBack() throws {
        let rent = key("Rent", on(2026, 3, 16))
        let skipped = Self.month.skipping(rent)
        let timeline = try #require(skipped.timeline(for: main, today: on(2026, 3, 6), days: 30))
        #expect(timeline.rows.first { $0.id == rent }?.status == .skipped)
        #expect(timeline.points.first { $0.date == on(2026, 3, 16) }?.balance == usd("2842.60"))
        #expect(timeline.points.last?.balance == usd("4803.41"))

        let back = skipped.restoring(rent)
        #expect(back.timeline(for: main, today: on(2026, 3, 6), days: 30)?.points.last?.balance == usd("3353.41"))
    }

    @Test func moveChangesTheDayAndAmount() throws {
        let rent = key("Rent", on(2026, 3, 16))
        let moved = Self.month.moving(rent, to: on(2026, 3, 20), amount: usd("1500"))
        let timeline = try #require(moved.timeline(for: main, today: on(2026, 3, 6), days: 30))
        let row = try #require(timeline.rows.first { $0.id == rent })
        #expect(row.date == on(2026, 3, 20) && row.occurrence.amount == usd("-1500") && row.status == .changed)
        #expect(timeline.points.first { $0.date == on(2026, 3, 16) }?.balance == usd("2842.60"))
        #expect(timeline.points.first { $0.date == on(2026, 3, 20) }?.balance == usd("1243.41"))
        // Still due on the 16th: the change is a note on that time, not a new bill.
        #expect(row.id.due == on(2026, 3, 16))
    }

    @Test func postedSitsOnItsDayWithTheRealAmount() throws {
        let power = key("Power", on(2026, 3, 10))
        // Seen on the 8th, two days early, for $170.
        let posted = Self.month.posting(power, on: on(2026, 3, 8), amount: usd("170"))
        let timeline = try #require(posted.timeline(for: main, today: on(2026, 3, 8), days: 30))
        let row = try #require(timeline.rows.first { $0.id == power })
        #expect(row.status == .posted && row.date == on(2026, 3, 8))
        #expect(timeline.points[0].balance == usd("830"))
        #expect(timeline.points.first { $0.date == on(2026, 3, 10) }?.balance == usd("830"))
        #expect(row.balanceAfter == usd("830"))

        let back = posted.restoring(power)
        let again = try #require(back.timeline(for: main, today: on(2026, 3, 8), days: 30))
        #expect(again.points[0].balance == usd("1000"))
        #expect(again.points.first { $0.date == on(2026, 3, 10) }?.balance == usd("837.60"))
    }

    @Test func postedOnTheCheckInDayWasAlreadyInItsBalance() throws {
        let power = key("Power", on(2026, 3, 10))
        let posted = Self.month.posting(power, on: on(2026, 3, 6), amount: usd("170"))
        let timeline = try #require(posted.timeline(for: main, today: on(2026, 3, 6), days: 30))
        #expect(timeline.points[0].balance == usd("1000"))
        #expect(timeline.points.first { $0.date == on(2026, 3, 10) }?.balance == usd("1000"))
    }

    @Test func aMoveBetweenAccountsSkipsAndMovesOnBothSides() throws {
        let truck: AccountID = "truck"
        var book = Self.month
        book.accounts.append(Account(id: truck, name: "Truck", floor: .zero, allowances: []))
        book.checkIns.append(CheckIn(id: "truck", account: truck, date: on(2026, 3, 6), balance: usd("100")))
        book.schedules.append(Schedule(id: "save", name: "To truck", money: .transfer(from: main, to: truck),
                                       repeats: .once(on(2026, 3, 20)), amount: .fixed(usd("50")), activeFrom: on(2026, 1, 1)))
        let fromMain = key("save", on(2026, 3, 20))
        let moved = book.moving(fromMain, to: on(2026, 3, 23), amount: usd("60"))
        let truckRow = try #require(moved.timeline(for: truck, today: on(2026, 3, 6), days: 30)?.rows.first)
        #expect(truckRow.date == on(2026, 3, 23) && truckRow.occurrence.amount == usd("60"))

        let skipped = book.skipping(fromMain)
        #expect(skipped.timeline(for: truck, today: on(2026, 3, 6), days: 30)?.rows.first?.status == .skipped)
    }

    @Test func statusesForLateAndUnpaid() throws {
        var book = Self.month
        book.schedules.append(bill("Doctor", "60", once: on(2026, 3, 9), automatic: false))
        // On the 11th, with no check-in since the 6th: power (automatic) is taken as posted; the doctor is not seen yet.
        let timeline = try #require(book.timeline(for: main, today: on(2026, 3, 11), days: 30))
        #expect(timeline.rows.first { $0.occurrence.name == "Doctor" }?.status == .notSeenYet)
        #expect(timeline.rows.first { $0.occurrence.name == "Doctor" }?.date == on(2026, 3, 12))
        #expect(timeline.rows.first { $0.occurrence.name == "Power" }?.status == .notSeenYet)

        let later = try #require(book.timeline(for: main, today: on(2026, 3, 13), days: 30))
        #expect(later.rows.first { $0.occurrence.name == "Power" }?.status == .takenAsPosted)

        let ahead = try #require(book.timeline(for: main, today: on(2026, 3, 6), days: 30))
        #expect(ahead.rows.first { $0.occurrence.name == "Doctor" }?.status == .notMarkedPaid)
    }

    @Test func aYearIsQuick() throws {
        let clock = ContinuousClock()
        let time = clock.measure { _ = Self.month.timeline(for: main, today: on(2026, 3, 6), days: 365) }
        #expect(time < .seconds(2))
    }
}

/// Review S25-R1 and R2: one side of a move or a paycheck that has already posted is never undone by the other side.
@Suite struct TimelineSidesTests {
    static let truck: AccountID = "truck"

    /// Main and truck, each checked in on 6 March; $50 from main to truck on the 9th; pay of $1,000 on the 12th,
    /// $100 to truck and the rest to main.
    static func book() -> Ledger {
        var book = ledger([], balance: "1000", on: on(2026, 3, 6), allowance: "0")
        book.accounts.append(Account(id: truck, name: "Truck", floor: .zero, allowances: []))
        book.checkIns.append(CheckIn(id: "truck", account: truck, date: on(2026, 3, 6), balance: usd("100")))
        book.schedules.append(Schedule(id: "save", name: "To truck", money: .transfer(from: main, to: truck),
                                       repeats: .once(on(2026, 3, 9)), amount: .fixed(usd("50")), activeFrom: on(2026, 1, 1)))
        book.schedules.append(Schedule(id: "pay", name: "Pay", money: .paycheck([DepositSplit(from: on(2026, 1, 1), parts: [.init(truck, usd("100")), .init(main, nil)])]),
                                       repeats: .once(on(2026, 3, 12)), amount: .fixed(usd("1000")), activeFrom: on(2026, 1, 1)))
        return book
    }

    func end(_ book: Ledger, _ account: AccountID, today: CivilDate = on(2026, 3, 10)) -> Cents? {
        book.timeline(for: account, today: today, days: 30)?.points.last?.balance
    }

    /// Main's side posted on the 9th and is in main's $950 check-in on the 10th.
    func mainPosted() -> Ledger {
        var book = Self.book()
        book = book.posting(key("save", on(2026, 3, 9)), on: on(2026, 3, 9), amount: usd("50"))
        book.checkIns.append(CheckIn(id: "main10", account: main, date: on(2026, 3, 10), balance: usd("950"),
                                     included: [key("save", on(2026, 3, 9))]))
        return book
    }

    @Test func movingTheOtherSideKeepsAPosting() {
        let base = mainPosted()
        #expect(end(base, main) == usd("1850"))
        let moved = base.moving(key("save", on(2026, 3, 9), Self.truck), to: on(2026, 3, 12), amount: nil)
        #expect(moved.notes[key("save", on(2026, 3, 9))]?.posting != nil)
        #expect(end(moved, main) == usd("1850"))
        #expect(moved.timeline(for: Self.truck, today: on(2026, 3, 10), days: 30)?.rows.first { $0.id.schedule == "save" }?.date == on(2026, 3, 12))
    }

    @Test func skippingTheOtherSideKeepsAPosting() {
        let skipped = mainPosted().skipping(key("save", on(2026, 3, 9), Self.truck))
        #expect(skipped.notes[key("save", on(2026, 3, 9))]?.posting != nil)
        #expect(skipped.notes[key("save", on(2026, 3, 9))]?.skipped != true)
        #expect(end(skipped, main) == usd("1850"))
        // Counting the truck side again leaves main alone too.
        let back = skipped.restoring(key("save", on(2026, 3, 9), Self.truck))
        #expect(end(back, main) == usd("1850"))
        #expect(back.notes[key("save", on(2026, 3, 9))]?.posting != nil)
    }

    @Test func movingOnePartOfAPaycheckKeepsAnotherPartsPosting() {
        var book = Self.book()
        book = book.posting(key("pay", on(2026, 3, 12)), on: on(2026, 3, 12), amount: usd("900"))
        let before = end(book, main, today: on(2026, 3, 12))
        let moved = book.moving(key("pay", on(2026, 3, 12), Self.truck), to: on(2026, 3, 13), amount: nil)
        #expect(moved.notes[key("pay", on(2026, 3, 12))]?.posting != nil)
        #expect(end(moved, main, today: on(2026, 3, 12)) == before)
    }

    @Test func somethingStillUnconfirmedFromBeforeTheCheckInHasARow() throws {
        let book = ledger([bill("Doctor", "60", once: on(2026, 3, 4), automatic: false)], balance: "1000", on: on(2026, 3, 6), allowance: "0")
        let timeline = try #require(book.timeline(for: main, today: on(2026, 3, 6), days: 30))
        #expect(timeline.points[1].balance == usd("940"))
        let row = try #require(timeline.rows.first { $0.occurrence.name == "Doctor" })
        #expect(row.status == .notSeenYet && row.date == on(2026, 3, 7))
    }
}
