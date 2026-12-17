import ForecastEngine

extension CivilDate {
    private static let months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    private static let days = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    /// `Mar 20`
    var short: String { "\(Self.months[month - 1]) \(day)" }
    /// `Fri, Mar 20`
    var withDay: String { "\(Self.days[weekday.rawValue]), \(short)" }
}

extension Cents {
    /// `$30` when there are no odd cents, otherwise `$30.25`.
    var brief: String { value % 100 == 0 ? String(formatted.dropLast(3)) : formatted }
}

func daysAgo(_ count: Int) -> String {
    switch count {
    case 0: "today"
    case 1: "yesterday"
    default: "\(count) days ago"
    }
}
