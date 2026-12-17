/// The day of the month something falls on. The 31st of a shorter month is its last day.
public enum MonthDay: Hashable, Codable, Sendable {
    case day(Int)
    case last
}

/// How often something happens. These are the plain dates, before any business-day rule.
public enum Repeat: Hashable, Codable, Sendable {
    /// Every so many weeks, counted from any one date it falls on.
    case weeks(every: Int, from: CivilDate)
    /// Every so many months, counted from the month of `from`. Yearly is every 12.
    case months(every: Int, on: MonthDay, from: CivilDate)
    case once(CivilDate)

    public func dates(in range: ClosedRange<CivilDate>) -> [CivilDate] {
        switch self {
        case .once(let date):
            return range.contains(date) ? [date] : []

        case .weeks(let every, let from):
            let step = max(every, 1) * 7
            let behind = ((range.lowerBound - from) % step + step) % step
            return stride(from: behind == 0 ? 0 : step - behind, through: range.upperBound - range.lowerBound, by: step)
                .map { range.lowerBound + $0 }

        case .months(let every, let on, let from):
            let every = max(every, 1)
            func index(_ date: CivilDate) -> Int { date.year * 12 + date.month - 1 }
            let start = index(from)
            return (index(range.lowerBound)...index(range.upperBound)).compactMap { month in
                guard ((month - start) % every + every) % every == 0 else { return nil }
                let day = switch on { case .day(let day): day; case .last: 31 }
                let date = CivilDate(clamping: month / 12, month % 12 + 1, day)
                return range.contains(date) ? date : nil
            }
        }
    }
}
