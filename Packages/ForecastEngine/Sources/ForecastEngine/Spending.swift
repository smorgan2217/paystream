/// What check-ins say was spent, never itemized.
public struct PeriodSpending: Hashable, Sendable {
    public var period: PayPeriod
    public var allowance: Cents
    public var spent: Cents
    /// Days of the period that check-ins have covered.
    public var daysUsed: Int

    /// Never below zero. An overspent period assumes no more spending.
    public var left: Cents { max(.zero, allowance - spent) }
    public var over: Cents { max(.zero, spent - allowance) }
    /// What an even spend would have used by now.
    public var pace: Cents { allowance.share(from: 0, to: daysUsed, of: period.days) }
    /// What is left for each day check-ins have not covered, to the nearest cent.
    public var leftPerDay: Cents? {
        let days = period.days - daysUsed
        return days > 0 ? Cents((left.value * 2 + days) / (days * 2)) : nil
    }
    public var aheadOfPace: Cents { max(.zero, spent - pace) }
}

extension Ledger {
    /// The first day a check-in leaves open. A check-in uses up its own day,
    /// except on the first day of a pay period, when it counts as the start.
    func openDay(after checkIn: CheckIn) -> CivilDate {
        payPeriod.holding(checkIn.date).start == checkIn.date ? checkIn.date : checkIn.date + 1
    }

    /// Money spent between a check-in and the one before it. Negative when there is more than expected.
    func spending(upTo checkIn: CheckIn, from previous: CheckIn) -> Cents {
        let posted = checkIn.included.reduce(Cents.zero) { $0 + signedPosting($1) }
        return previous.balance + posted + checkIn.otherMoneyIn - checkIn.balance
    }

    func signedPosting(_ id: OccurrenceID) -> Cents {
        guard let posting = notes[id]?.posting, let schedule = schedules.first(where: { $0.id == id.schedule }) else { return .zero }
        return schedule.bringsMoney(into: id.account) ? posting.amount : -posting.amount
    }

    /// Everything check-ins say about spending in one period, split by day when a stretch covers two.
    func spending(in period: PayPeriod, for account: Account) -> PeriodSpending {
        let checkIns = checkIns(for: account.id)
        var spent = Cents.zero
        for (previous, checkIn) in zip(checkIns, checkIns.dropFirst()) {
            let amount = spending(upTo: checkIn, from: previous)
            let start = openDay(after: previous), end = openDay(after: checkIn)
            if end <= start {
                // Two check-ins on one day.
                if period.holding(checkIn.date) == period { spent += amount }
            } else {
                let low = max(start, period.start), high = min(end, period.start + period.days)
                if low < high { spent += amount.share(from: low - start, to: high - start, of: end - start) }
            }
        }
        let used = checkIns.last.map { min(max(openDay(after: $0) - period.start, 0), period.days) } ?? 0
        return PeriodSpending(period: period, allowance: account.allowance(for: period), spent: spent, daysUsed: used)
    }
}

extension Schedule {
    func bringsMoney(into account: AccountID) -> Bool {
        switch money {
        case .paycheck: true
        case .bill: false
        case .transfer(_, let to): to == account
        }
    }
}
