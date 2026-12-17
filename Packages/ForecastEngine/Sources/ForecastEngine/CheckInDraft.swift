/// A check-in being filled in. Its figures come from saving it to a copy of the ledger, so what it
/// shows while typing and what the app shows after saving can never differ.
public struct CheckInDraft: Sendable {
    public struct Item: Hashable, Sendable, Identifiable {
        public var occurrence: Occurrence
        public var ticked: Bool
        /// No sign. Nil while the box holds something that is not an amount.
        public var amount: Cents?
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
    public let today: CivilDate
    public var balance: Cents?
    public var items: [Item]
    /// The extra is a refund or deposit that no schedule knows about.
    public var extraIsMoneyIn = false
    private let ledger: Ledger

    public init(ledger: Ledger, account: AccountID, today: CivilDate) {
        self.ledger = ledger; self.account = account; self.today = today
        let counted = Set(ledger.checkIns(for: account).flatMap(\.included))
        items = ledger.occurrences(for: account, in: (today - 400)...today, today: today).compactMap { occurrence in
            switch occurrence.state {
            case .skipped: return nil
            case .posted where counted.contains(occurrence.id): return nil
            case .posted: return Item(occurrence: occurrence, ticked: true, amount: occurrence.amount.magnitude)
            default:
                let ticked = occurrence.automatic && today - occurrence.expected >= 2
                return Item(occurrence: occurrence, ticked: ticked, amount: occurrence.amount.magnitude)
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
                let date = item.occurrence.posting?.date ?? item.occurrence.expected
                ledger.notes[item.id, default: OccurrenceNote()].posting = .init(date: date, amount: amount)
                checkIn.included.insert(item.id)
            } else {
                ledger.notes[item.id]?.posting = nil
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
