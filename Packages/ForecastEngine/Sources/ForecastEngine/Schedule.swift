public struct AccountID: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByStringLiteral {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral value: String) { rawValue = value }
}

public struct ScheduleID: RawRepresentable, Hashable, Codable, Sendable, ExpressibleByStringLiteral {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public init(stringLiteral value: String) { rawValue = value }
}

/// An amount that actually happened, for estimates.
public struct PastAmount: Hashable, Codable, Sendable {
    public var date: CivilDate
    public var amount: Cents
    public init(date: CivilDate, amount: Cents) { self.date = date; self.amount = amount }
}

/// How much to expect. Amounts here have no sign; the schedule says which way the money goes.
public enum AmountRule: Hashable, Codable, Sendable {
    case fixed(Cents)
    /// The most recent real amount, or the estimate until there is one.
    case last(estimate: Cents)
    case average(of: Int, estimate: Cents)
    case sameMonthLastYear(estimate: Cents)
    /// The high end for money out and the low end for money in.
    case range(low: Cents, high: Cents)
    /// Twelve amounts, January first.
    case byMonth([Cents])

    public func amount(on date: CivilDate, moneyIn: Bool, history: [PastAmount]) -> Cents {
        let past = history.filter { $0.date < date }.sorted { $0.date < $1.date }
        switch self {
        case .fixed(let amount):
            return amount
        case .last(let estimate):
            return past.last?.amount ?? estimate
        case .average(let count, let estimate):
            let recent = past.suffix(max(count, 1))
            guard !recent.isEmpty else { return estimate }
            let total = recent.reduce(0) { $0 + $1.amount.value }
            return Cents((total * 2 + recent.count) / (recent.count * 2))
        case .sameMonthLastYear(let estimate):
            return past.last { $0.date.year == date.year - 1 && $0.date.month == date.month }?.amount ?? past.last?.amount ?? estimate
        case .range(let low, let high):
            return moneyIn ? min(low, high) : max(low, high)
        case .byMonth(let months):
            return months.count == 12 ? months[date.month - 1] : .zero
        }
    }
}

/// Who gets how much of a paycheck, for paydays from `from` on.
public struct DepositSplit: Hashable, Codable, Sendable {
    public struct Part: Hashable, Codable, Sendable {
        public var account: AccountID
        /// Nil means whatever is left.
        public var amount: Cents?
        public init(_ account: AccountID, _ amount: Cents?) { self.account = account; self.amount = amount }
    }

    public var from: CivilDate
    public var parts: [Part]
    public init(from: CivilDate, parts: [Part]) { self.from = from; self.parts = parts }

    /// Fixed parts are filled in order, then the rest. A short paycheck never pays out more than it is.
    public func divide(_ total: Cents) -> [(account: AccountID, amount: Cents)] {
        var left = total
        var amounts = parts.map { part -> Cents in
            guard let amount = part.amount else { return .zero }
            let given = min(amount, left)
            left -= given
            return given
        }
        if let rest = parts.firstIndex(where: { $0.amount == nil }) { amounts[rest] = left }
        return zip(parts, amounts).map { ($0.account, $1) }
    }
}

/// The account a bill comes out of, from a date, so a bill can move without losing its past.
public struct Home: Hashable, Codable, Sendable {
    public var from: CivilDate
    public var account: AccountID
    public init(from: CivilDate, account: AccountID) { self.from = from; self.account = account }
}

/// A repeating paycheck, bill or transfer.
public struct Schedule: Hashable, Codable, Sendable, Identifiable {
    public enum Money: Hashable, Codable, Sendable {
        case paycheck([DepositSplit])
        case bill([Home])
        case transfer(from: AccountID, to: AccountID)
    }

    public var id: ScheduleID
    public var name: String
    public var money: Money
    public var repeats: Repeat
    public var businessDays: BusinessDayRule
    /// Days between the due date and when it usually reaches the account.
    public var usualLag: Int
    /// Days after the due date before it counts as late.
    public var grace: Int
    public var amount: AmountRule
    /// Autopay or direct deposit. False means Seth sends it himself.
    public var automatic: Bool
    /// Only dates it is expected to reach the account inside these count.
    public var activeFrom: CivilDate
    public var activeTo: CivilDate?

    public init(
        id: ScheduleID, name: String, money: Money, repeats: Repeat, businessDays: BusinessDayRule = .none,
        usualLag: Int = 0, grace: Int = 0, amount: AmountRule, automatic: Bool = true,
        activeFrom: CivilDate, activeTo: CivilDate? = nil
    ) {
        self.id = id; self.name = name; self.money = money; self.repeats = repeats
        self.businessDays = businessDays; self.usualLag = usualLag; self.grace = grace; self.amount = amount
        self.automatic = automatic; self.activeFrom = activeFrom; self.activeTo = activeTo
    }

    /// Each time it falls due in a stretch of expected dates: the plain due date, and when to expect it.
    public func dates(expectedIn range: ClosedRange<CivilDate>) -> [(due: CivilDate, expected: CivilDate)] {
        let low = max(range.lowerBound, activeFrom), high = min(range.upperBound, activeTo ?? range.upperBound)
        guard low <= high else { return [] }
        // A business-day rule never moves a date by more than a few days; ten is safe.
        let reach = (low - usualLag - 10)...(high - usualLag + 10)
        return repeats.dates(in: reach)
            .map { (due: $0, expected: businessDays.apply(to: $0 + usualLag)) }
            .filter { (low...high).contains($0.expected) }
    }
}
