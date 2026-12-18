/// A check-in being filled in. Its figures come from saving it to a copy of the ledger, so what it
/// shows while typing and what the app shows after saving can never differ.
public struct CheckInDraft: Sendable {
    /// How far ahead a check-in looks for money that arrived early.
    public static let earlyDays = 3

    public struct Item: Hashable, Sendable, Identifiable {
        public var occurrence: Occurrence
        public var ticked: Bool
        /// No sign. Nil while the box holds something that is not an amount.
        public var amount: Cents?
        /// The day it counts as posted, when ticked.
        public let postsOn: CivilDate
        /// Due in the next few days. Listed in case it has arrived early.
        public var early: Bool { occurrence.posting == nil && occurrence.expected > postsOn }
        public var id: OccurrenceID { occurrence.id }
    }

    public struct Result: Sendable {
        /// Nil at an account's first check-in, when there is nothing to compare with.
        public var spent: Cents?
        public var forecast: Forecast
        public var ledger: Ledger
        /// More money than expected, and no reason given yet. It must not be saved like this.
        public var needsAnswer: Bool { (spent ?? .zero).isNegative }
    }

    public let account: AccountID
    public private(set) var today: CivilDate
    public var balance: Cents? { didSet { if balance != oldValue { extraIsMoneyIn = false } } }
    public var items: [Item] { didSet { if items != oldValue { extraIsMoneyIn = false } } }
    /// The extra is a refund or deposit that no schedule knows about. Any change to the figures takes the answer back.
    public var extraIsMoneyIn = false
    private var ledger: Ledger

    public init(ledger: Ledger, account: AccountID, today: CivilDate) {
        self.ledger = ledger; self.account = account; self.today = today
        items = Self.items(in: ledger, account: account, today: today)
    }

    /// Takes in what changed elsewhere while this was open. What was typed or ticked here stays.
    public mutating func follow(_ ledger: Ledger, today: CivilDate) {
        guard ledger != self.ledger || today != self.today else { return }
        let offered = Dictionary(uniqueKeysWithValues: Self.items(in: self.ledger, account: account, today: self.today).map { ($0.id, $0) })
        let mine = Dictionary(uniqueKeysWithValues: items.map { ($0.id, $0) })
        self.ledger = ledger; self.today = today
        items = Self.items(in: ledger, account: account, today: today).map { item in
            guard let mine = mine[item.id], let offered = offered[item.id] else { return item }
            var item = item
            if mine.ticked != offered.ticked { item.ticked = mine.ticked }
            if mine.amount != offered.amount { item.amount = mine.amount }
            return item
        }
    }

    private static func items(in ledger: Ledger, account: AccountID, today: CivilDate) -> [Item] {
        let last = ledger.checkIns(for: account).last?.date
        let counted = Set(ledger.checkIns(for: account).flatMap(\.included))
        return ledger.occurrences(for: account, in: (today - 400)...(today + earlyDays), today: today).compactMap { occurrence in
            // A check-in on or after its day that did not have it means it posted later than that.
            let missed = last.map { $0 >= occurrence.expected } ?? false
            // Something early has posted today, if it has.
            let postsOn = occurrence.posting?.date ?? (missed || occurrence.expected > today ? today : occurrence.expected)
            switch occurrence.state {
            case .skipped: return nil
            case .posted where counted.contains(occurrence.id): return nil
            case .posted: return Item(occurrence: occurrence, ticked: true, amount: occurrence.amount.magnitude, postsOn: postsOn)
            default:
                let ticked = occurrence.automatic && today - occurrence.expected >= 2 && occurrence.expected <= today
                return Item(occurrence: occurrence, ticked: ticked, amount: occurrence.amount.magnitude, postsOn: postsOn)
            }
        }
    }

    /// Nil until the balance and every ticked amount can be read.
    public func result(id: String) -> Result? {
        guard let balance, !items.contains(where: { $0.ticked && $0.amount == nil }) else { return nil }
        var ledger = ledger
        var checkIn = CheckIn(id: id, account: account, date: today, balance: balance)
        for item in items {
            if item.ticked, let amount = item.amount {
                ledger.notes[item.id, default: OccurrenceNote()].posting = .init(date: item.postsOn, amount: amount)
                checkIn.included.insert(item.id)
            } else {
                ledger.notes[item.id]?.posting = nil
                if let amount = item.amount, amount != item.occurrence.amount.magnitude {
                    ledger.notes[item.id, default: OccurrenceNote()].newAmount = amount
                }
            }
        }
        let previous = ledger.checkIns(for: account).last
        var spent = previous.map { ledger.spending(upTo: checkIn, from: $0) }
        if extraIsMoneyIn, let extra = spent, extra.isNegative {
            checkIn.otherMoneyIn = -extra
            spent = .zero
        }
        ledger.checkIns.append(checkIn)
        guard let forecast = ledger.forecast(for: account, today: today) else { return nil }
        return Result(spent: spent, forecast: forecast, ledger: ledger)
    }
}
