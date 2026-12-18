/// One account day by day (Sprint 2.5): the balance curve, its low point, and every row from the last check-in
/// on, each with what can be done to it. Every figure comes from `Ledger.forecast`.
public struct Timeline: Sendable {
    public struct Row: Hashable, Sendable, Identifiable {
        public enum Status: Hashable, Sendable {
            /// Confirmed, on its posting date.
            case posted
            case skipped
            /// Automatic and two or more days late, with no check-in since: counted as gone.
            case takenAsPosted
            /// Its day has come and nothing has seen it, so the forecast expects it tomorrow.
            case notSeenYet
            /// Late money in. Left out of the forecast until it is confirmed.
            case lateNotCounted
            /// Sent by Seth and not yet marked paid.
            case notMarkedPaid
            case markedPaid
            /// Given a new date or amount.
            case changed
            case expected
        }

        public var occurrence: Occurrence
        /// The day it sits on: when it posted, when the forecast expects it, or its own day.
        public var date: CivilDate
        public var status: Status
        /// The balance at the end of its day, on the last row of each day from today on.
        public var balanceAfter: Cents?

        public var id: OccurrenceID { occurrence.id }
    }

    public struct Point: Hashable, Sendable {
        public var date: CivilDate
        public var balance: Cents
    }

    public var forecast: Forecast
    /// Today through the last day asked for, one point a day.
    public var points: [Point]
    public var low: Forecast.Low
    /// Oldest first; within a day, in the order the forecast takes them.
    public var rows: [Row]
}

extension Ledger {
    /// Nil until the account has its first check-in.
    public func timeline(for id: AccountID, today: CivilDate, days count: Int) -> Timeline? {
        guard let forecast = forecast(for: id, today: today, days: max(count, 1)) else { return nil }
        // From the last check-in, or earlier where something from before it is still expected (tomorrow), so every
        // move in the curve has its row. Late money in that is left out moves nothing, so it stays on Today.
        let waiting = forecast.unconfirmed.filter { $0.placement == .tomorrow }.map(\.expected)
        let start = ([forecast.lastCheckIn.date, today] + waiting).min()!
        let end = today + count
        var rows: [Timeline.Row] = occurrences(for: id, in: start...end, today: today).compactMap { occurrence in
            let date: CivilDate
            switch occurrence.placement {
            case .settled: date = occurrence.posting?.date ?? occurrence.expected
            case .tomorrow: date = today + 1
            default: date = occurrence.expected
            }
            guard date <= end else { return nil }
            return Timeline.Row(occurrence: occurrence, date: date, status: occurrence.timelineStatus, balanceAfter: nil)
        }
        rows.sort { ($0.date, $0.occurrence.expected, $0.occurrence.name) < ($1.date, $1.occurrence.expected, $1.occurrence.name) }

        // The end-of-day balance goes on the last row of each day it is known for.
        for index in rows.indices where rows[index].date >= today {
            let isLast = index == rows.count - 1 || rows[index + 1].date != rows[index].date
            let offset = rows[index].date - today
            if isLast, offset < forecast.days.count { rows[index].balanceAfter = forecast.days[offset].balance }
        }

        let points = forecast.days.prefix(count + 1).map { Timeline.Point(date: $0.date, balance: $0.balance) }
        return Timeline(forecast: forecast, points: points, low: forecast.low(within: count), rows: rows)
    }

    /// Skips one time of a schedule. Every account it touches skips it: both sides of a move, every part of a paycheck,
    /// except a side that has already posted, which keeps its posting and its place in a check-in.
    public func skipping(_ id: OccurrenceID) -> Ledger {
        var ledger = self
        for sibling in unsettledSiblings(of: id) {
            ledger.unpost(sibling)
            ledger.notes[sibling, default: OccurrenceNote()].skipped = true
        }
        return ledger
    }

    /// Gives one time a new date, and a new amount if it has one. The date applies to every account it touches;
    /// the amount to this account, or to both sides of a move.
    public func moving(_ id: OccurrenceID, to date: CivilDate, amount: Cents?) -> Ledger {
        var ledger = self
        var isTransfer = false
        if let schedule = schedules.first(where: { $0.id == id.schedule }), case .transfer = schedule.money { isTransfer = true }
        for sibling in unsettledSiblings(of: id) {
            ledger.unpost(sibling)
            ledger.notes[sibling, default: OccurrenceNote()].skipped = false
            ledger.notes[sibling, default: OccurrenceNote()].newDate = date
            if let amount, sibling == id || isTransfer {
                ledger.notes[sibling, default: OccurrenceNote()].newAmount = amount
            }
        }
        return ledger
    }

    /// Confirms one time posted, on a date and for an amount (`post`).
    public func posting(_ id: OccurrenceID, on date: CivilDate, amount: Cents) -> Ledger {
        var ledger = self
        ledger.notes[id, default: OccurrenceNote()].skipped = false
        ledger.post(id, on: date, amount: amount)
        return ledger
    }

    /// Takes back a skip or a posting, so it is expected again on its date.
    public func restoring(_ id: OccurrenceID) -> Ledger {
        var ledger = self
        guard notes[id]?.skipped == true else {
            ledger.unpost(id)
            return ledger
        }
        for one in siblings(of: id) where notes[one]?.skipped == true {
            ledger.notes[one]?.skipped = false
        }
        return ledger
    }

    /// This time in every account it touches, leaving out other sides that have already posted.
    private func unsettledSiblings(of id: OccurrenceID) -> [OccurrenceID] {
        siblings(of: id).filter { $0 == id || notes[$0]?.posting == nil }
    }

    /// The same time of the same schedule in every account it touches.
    private func siblings(of id: OccurrenceID) -> [OccurrenceID] {
        guard let schedule = schedules.first(where: { $0.id == id.schedule }) else { return [id] }
        let accounts: [AccountID]
        switch schedule.money {
        case .paycheck(let splits): accounts = Array(Set(splits.flatMap { $0.parts.map(\.account) }))
        case .bill: accounts = [id.account]
        case .transfer(let from, let to): accounts = [from, to]
        }
        let all = accounts.map { OccurrenceID(schedule: id.schedule, due: id.due, account: $0) }
        return all.contains(id) ? all : all + [id]
    }
}

private extension Occurrence {
    var timelineStatus: Timeline.Row.Status {
        switch state {
        case .posted: return .posted
        case .skipped: return .skipped
        default: break
        }
        switch placement {
        case .takenAsPosted: return .takenAsPosted
        case .tomorrow: return .notSeenYet
        case .leftOut: return .lateNotCounted
        default: break
        }
        if !automatic, !isMoneyIn { return paid ? .markedPaid : .notMarkedPaid }
        return state == .updated ? .changed : .expected
    }
}
