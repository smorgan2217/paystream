import ForecastEngine
import Foundation

extension CivilDate {
    /// The day a phone date falls on, on the phone's calendar.
    init(_ date: Date) {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: date)
        self.init(clamping: parts.year ?? 2026, parts.month ?? 1, parts.day ?? 1)
    }

    /// Noon on this day, for date pickers.
    var phoneDate: Date {
        Calendar.current.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .now
    }

    static let weekdayNames = ["Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday"]
}

extension Cents {
    /// What goes in an amount box: `1450.00`.
    var boxText: String { plain }
}
