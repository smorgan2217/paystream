/// What the Bills tab shows. Every figure comes from here, never from a screen adding things up.

/// One time a schedule falls due, across every account it touches.
public struct BillItem: Hashable, Sendable, Identifiable {
    public enum Direction: Hashable, Sendable { case moneyIn, moneyOut, transfer }

    public var schedule: ScheduleID
    public var due: CivilDate
    public var name: String
    /// When it reaches the account: posted, moved, or expected.
    public var date: CivilDate
    /// No sign. A paycheck's whole amount; a transfer's one amount.
    public var amount: Cents
    public var direction: Direction
    public var accounts: [AccountID]
    public var automatic: Bool
    public var paid: Bool
    public var posted: Bool
    public var skipped: Bool
    /// The amount is a guess: an estimate or range, with no real amount known yet.
    public var estimated: Bool
    public var lastDay: CivilDate

    public var id: String { "\(schedule.rawValue)@\(due.dayNumber)" }
}

/// One stretch of the Coming up list.
public struct BillGroup: Hashable, Sendable {
    public enum Kind: Hashable, Sendable { case thisPeriod, nextPeriod, later }
    public var kind: Kind
    public var start: CivilDate
    public var end: CivilDate
    public var items: [BillItem]
    /// Bills only; transfers move money between accounts and are in neither total.
    public var moneyOut: Cents
    public var moneyIn: Cents
}

/// One month of the Bills calendar.
public struct BillMonth: Hashable, Sendable {
    public var first: CivilDate
    public var last: CivilDate
    public var days: [CivilDate: [BillItem]]
    public var moneyOut: Cents
    public var moneyIn: Cents
}

extension Ledger {
    /// Everything falling in a stretch of days, one item per time across all accounts, by date.
    public func billItems(in range: ClosedRange<CivilDate>, today: CivilDate) -> [BillItem] {
        var byTime: [String: BillItem] = [:]
        let lookup = Dictionary(uniqueKeysWithValues: schedules.map { ($0.id, $0) })
        for account in accounts {
            for occurrence in occurrences(for: account.id, in: range, today: today) {
                guard let schedule = lookup[occurrence.id.schedule] else { continue }
                let key = "\(schedule.id.rawValue)@\(occurrence.id.due.dayNumber)"
                let size = occurrence.amount.magnitude
                if var item = byTime[key] {
                    if case .paycheck = schedule.money { item.amount += size }
                    item.accounts.append(account.id)
                    item.posted = item.posted || occurrence.posting != nil
                    byTime[key] = item
                    continue
                }
                let direction: BillItem.Direction = switch schedule.money {
                case .paycheck: .moneyIn
                case .bill: .moneyOut
                case .transfer: .transfer
                }
                let note = notes[occurrence.id]
                let guessed = switch schedule.amount { case .fixed, .byMonth: false; default: true }
                byTime[key] = BillItem(
                    schedule: schedule.id, due: occurrence.id.due, name: schedule.name,
                    date: occurrence.posting?.date ?? occurrence.expected, amount: size, direction: direction,
                    accounts: [account.id], automatic: schedule.automatic, paid: occurrence.paid,
                    posted: occurrence.posting != nil, skipped: occurrence.state == .skipped,
                    estimated: guessed && note?.newAmount == nil && note?.posting == nil, lastDay: occurrence.lastDay
                )
            }
        }
        return byTime.values.sorted { ($0.date, $0.name, $0.due) < ($1.date, $1.name, $1.due) }
    }

    /// Coming up: the rest of this pay period, the next one, then the next time of each schedule not already listed.
    public func billGroups(today: CivilDate) -> [BillGroup] {
        let this = payPeriod.holding(today), next = this.next
        func group(_ kind: BillGroup.Kind, _ start: CivilDate, _ end: CivilDate, _ items: [BillItem]) -> BillGroup {
            let shown = items.filter { !$0.skipped }
            return BillGroup(
                kind: kind, start: start, end: end, items: items,
                moneyOut: shown.filter { $0.direction == .moneyOut }.reduce(.zero) { $0 + $1.amount },
                moneyIn: shown.filter { $0.direction == .moneyIn }.reduce(.zero) { $0 + $1.amount }
            )
        }
        let first = billItems(in: today...this.end, today: today)
        let second = billItems(in: next.start...next.end, today: today)
        let listed = Set((first + second).map(\.schedule))
        var later: [BillItem] = []
        var seen = listed
        for item in billItems(in: (next.end + 1)...(next.end + 400), today: today) where !seen.contains(item.schedule) {
            seen.insert(item.schedule)
            later.append(item)
        }
        return [group(.thisPeriod, today, this.end, first), group(.nextPeriod, next.start, next.end, second),
                group(.later, next.end + 1, next.end + 400, later)]
    }

    /// A month for the calendar: what falls on each day, and its totals.
    public func billMonth(year: Int, month: Int, today: CivilDate) -> BillMonth {
        let first = CivilDate(clamping: year, month, 1)
        let last = CivilDate(clamping: year, month, 31)
        let items = billItems(in: first...last, today: today).filter { !$0.skipped }
        return BillMonth(
            first: first, last: last, days: Dictionary(grouping: items, by: \.date),
            moneyOut: items.filter { $0.direction == .moneyOut }.reduce(.zero) { $0 + $1.amount },
            moneyIn: items.filter { $0.direction == .moneyIn }.reduce(.zero) { $0 + $1.amount }
        )
    }

    /// The schedules nothing comes from any more: stopped or finished. Kept for their history.
    public func finishedSchedules(today: CivilDate) -> [Schedule] {
        schedules.filter { $0.dates(expectedIn: today...(today + 800)).isEmpty }
    }
}
