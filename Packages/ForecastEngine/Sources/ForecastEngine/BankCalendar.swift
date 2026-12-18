/// Days the Federal Reserve Banks move money. A holiday on a Sunday is kept on the Monday;
/// a holiday on a Saturday is not moved, so the Friday before is an ordinary business day.
public enum BankCalendar {
    public static func isBusinessDay(_ date: CivilDate) -> Bool {
        date.weekday != .saturday && date.weekday != .sunday && !isHoliday(date)
    }

    public static func isHoliday(_ date: CivilDate) -> Bool { holiday(on: date) != nil }

    /// The holiday's name, or nil. A Sunday holiday kept on the Monday is named on the Monday too.
    public static func holiday(on date: CivilDate) -> String? {
        let p = date.parts
        func fixed(_ month: Int, _ day: Int) -> Bool {
            let holiday = CivilDate(clamping: p.year, month, day)
            return date == holiday || (holiday.weekday == .sunday && date == holiday + 1)
        }
        func nth(_ n: Int, _ weekday: CivilDate.Weekday, in month: Int) -> Bool {
            p.month == month && date.weekday == weekday && (p.day - 1) / 7 == n - 1
        }
        if fixed(1, 1) { return "New Year’s Day" }
        if nth(3, .monday, in: 1) { return "Martin Luther King Jr. Day" }
        if nth(3, .monday, in: 2) { return "Presidents Day" }
        if p.month == 5 && date.weekday == .monday && p.day > 24 { return "Memorial Day" }
        if p.year >= 2022 && fixed(6, 19) { return "Juneteenth" }
        if fixed(7, 4) { return "Independence Day" }
        if nth(1, .monday, in: 9) { return "Labor Day" }
        if nth(2, .monday, in: 10) { return "Columbus Day" }
        if fixed(11, 11) { return "Veterans Day" }
        if nth(4, .thursday, in: 11) { return "Thanksgiving" }
        if fixed(12, 25) { return "Christmas Day" }
        return nil
    }
}

public enum BusinessDayRule: String, Codable, Sendable, CaseIterable {
    case none, previous, next

    public func apply(to date: CivilDate) -> CivilDate {
        var date = date
        while self != .none, !BankCalendar.isBusinessDay(date) { date = date + (self == .previous ? -1 : 1) }
        return date
    }
}
