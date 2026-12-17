/// One account's future, worked out from its latest check-in.
public struct Forecast: Sendable {
    public struct Day: Hashable, Sendable {
        public var date: CivilDate
        /// What moves this day, including anything held over from before.
        public var occurrences: [Occurrence]
        /// At the end of the day. The first day is the balance now.
        public var balance: Cents
        /// The same, without the rest of this pay period's allowance.
        var withoutAllowance: Cents
    }

    public struct Low: Hashable, Sendable {
        public var date: CivilDate
        public var balance: Cents
        public var floor: Cents
        public var underFloor: Cents { max(.zero, floor - balance) }
    }

    public struct SafeToSpend: Hashable, Sendable {
        /// Below zero when the account is already short.
        public var amount: Cents
        /// When the next paycheck is due. Nil when none is coming.
        public var until: CivilDate?
        /// The bill after payday that holds the amount down, if one does.
        public var heldDownBy: Occurrence?
    }

    public var account: Account
    public var today: CivilDate
    public var lastCheckIn: CheckIn
    /// Today and every day after it.
    public var days: [Day]
    /// Past its date, or due today, and not confirmed. Oldest first.
    public var unconfirmed: [Occurrence]
    /// Late money in, which the forecast does not count.
    public var leftOut: [Occurrence]
    public var spending: PeriodSpending

    public var balanceNow: Cents { days[0].balance }
    public var daysSinceCheckIn: Int { today - lastCheckIn.date }

    /// Money out whose day has come and has not been seen. It could leave at any moment, so it is
    /// never covered by money that only arrives tomorrow.
    private var outstanding: Cents {
        guard days.count > 1 else { return .zero }
        return days[1].occurrences.filter { $0.placement == .tomorrow && !$0.isMoneyIn }.reduce(.zero) { $0 + $1.amount }
    }

    /// The lowest balance from today through a number of days ahead: at the end of each day, or tomorrow
    /// if what is outstanding leaves before anything else moves. The earliest, if it happens twice.
    public func low(within count: Int) -> Low {
        let day = days.prefix(count + 1).min { $0.balance < $1.balance }!
        let low = Low(date: day.date, balance: day.balance, floor: account.floor)
        guard count > 0, outstanding.isNegative else { return low }
        let moved = days[1].occurrences.reduce(Cents.zero) { $0 + $1.amount }
        let first = days[1].balance - moved + outstanding
        return first < low.balance ? Low(date: days[1].date, balance: first, floor: account.floor) : low
    }

    public var safeToSpend: SafeToSpend {
        func payday(after index: Int) -> Int? {
            days.indices.dropFirst(index + 1).first { days[$0].occurrences.contains(where: \.isPaycheck) }
        }
        func lowest(_ range: Range<Int>) -> Int { range.min { days[$0].withoutAllowance < days[$1].withoutAllowance }! }

        guard let next = payday(after: 0) else {
            let end = min(31, days.count)
            return SafeToSpend(amount: days[lowest(0..<end)].withoutAllowance - account.floor, until: nil, heldDownBy: nil)
        }
        // One that is late is expected on a new day; its own date has gone.
        let due = days[next].occurrences.first(where: \.isPaycheck)!.expected
        let until = due < today ? days[next].date : due
        let before = min(days[lowest(0..<next)].withoutAllowance, days[0].withoutAllowance + outstanding) - account.floor

        // Money that a bill just after payday needs is not free to spend now.
        let lowAfter = lowest(next..<(payday(after: next) ?? min(next + 14, days.count)))
        let after = days[lowAfter].withoutAllowance - account.floor
        guard after < before else { return SafeToSpend(amount: before, until: until, heldDownBy: nil) }
        let bill = days[next...lowAfter].flatMap(\.occurrences).filter { !$0.isMoneyIn }.min { $0.amount < $1.amount }
        return SafeToSpend(amount: after, until: until, heldDownBy: bill)
    }
}

extension Ledger {
    /// Nil until the account has its first check-in.
    public func forecast(for id: AccountID, today: CivilDate, days count: Int = 365) -> Forecast? {
        guard let account = accounts.first(where: { $0.id == id }),
              let checkIn = checkIns(for: id).last(where: { $0.date <= today }) else { return nil }

        let counted = Set(checkIns(for: id).flatMap(\.included))
        let end = today + count
        let all = occurrences(for: id, in: (checkIn.date - 400)...end, today: today)

        // The balance now: the bank's number, then what has posted since, then what must have.
        var balance = checkIn.balance
        var byDay: [CivilDate: [Occurrence]] = [:]
        var unconfirmed: [Occurrence] = [], leftOut: [Occurrence] = []
        for occurrence in all {
            switch occurrence.placement {
            case .settled:
                if let posting = occurrence.posting, !counted.contains(occurrence.id) {
                    if posting.date <= today { balance += occurrence.amount } else { byDay[posting.date, default: []].append(occurrence) }
                }
            case .takenAsPosted:
                balance += occurrence.amount
                unconfirmed.append(occurrence)
            case .tomorrow:
                byDay[today + 1, default: []].append(occurrence)
                unconfirmed.append(occurrence)
            case .leftOut:
                unconfirmed.append(occurrence)
                leftOut.append(occurrence)
            case .onDate:
                byDay[occurrence.expected, default: []].append(occurrence)
            }
        }

        // A period that ended since the check-in has no days left to spend in, so what was left of it has gone.
        let period = payPeriod.holding(today)
        var past = payPeriod.holding(openDay(after: checkIn))
        while past.start < period.start {
            balance -= spending(in: past, for: account).left
            past = past.next
        }

        let current = spending(in: period, for: account)
        // Today is over for spending, unless the period starts today.
        let firstOpen = max(today == period.start ? today : today + 1, openDay(after: checkIn))
        let openDays = period.start + period.days - firstOpen

        var result = [Forecast.Day(date: today, occurrences: [], balance: balance, withoutAllowance: balance)]
        var bare = balance, future = period, futureAllowance = Cents.zero
        for date in stride(from: 1, through: count, by: 1).map({ today + $0 }) {
            let moves = byDay[date] ?? []
            let moved = moves.reduce(Cents.zero) { $0 + $1.amount }
            balance += moved
            bare += moved
            if date <= period.end {
                // The first day ahead also takes today's share, when today is still open.
                let from = date == today + 1 ? 0 : date - firstOpen
                balance -= current.left.share(from: from, to: date - firstOpen + 1, of: openDays)
            } else {
                // On a period's last day there is no day ahead to spread over, unless a check-in has closed it.
                if date == today + 1, openDay(after: checkIn) <= period.end { balance -= current.left }
                if date > future.end {
                    future = future.next
                    futureAllowance = account.allowance(for: future)
                }
                let share = futureAllowance.share(from: date - future.start, to: date - future.start + 1, of: future.days)
                balance -= share
                bare -= share
            }
            result.append(Forecast.Day(date: date, occurrences: moves, balance: balance, withoutAllowance: bare))
        }
        return Forecast(account: account, today: today, lastCheckIn: checkIn, days: result, unconfirmed: unconfirmed, leftOut: leftOut, spending: current)
    }
}
