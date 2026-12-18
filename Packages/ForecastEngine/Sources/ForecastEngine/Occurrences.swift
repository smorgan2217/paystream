/// One expected or real movement of money in one account. Amounts carry their sign.
public struct Occurrence: Hashable, Sendable, Identifiable {
    public enum State: Hashable, Sendable { case projected, updated, overdue, posted, skipped }

    /// Where the forecast puts it.
    public enum Placement: Hashable, Sendable {
        /// On its own date.
        case onDate
        /// Automatic, and two or more days past its date with no check-in to say otherwise.
        case takenAsPosted
        /// Its day has come and it has not been seen, so it is expected tomorrow.
        case tomorrow
        /// Late money in. Not counted until it is confirmed.
        case leftOut
        /// Posted or skipped; nothing left to forecast.
        case settled
    }

    public var id: OccurrenceID
    public var name: String
    public var isPaycheck: Bool
    public var automatic: Bool
    public var paid: Bool
    /// The last day to pay it without being late.
    public var lastDay: CivilDate
    public var expected: CivilDate
    public var amount: Cents
    public var state: State
    public var placement: Placement
    public var posting: OccurrenceNote.Posting?

    public var account: AccountID { id.account }
    public var isMoneyIn: Bool { amount.value > 0 }
}

extension Ledger {
    /// Everything expected, posted or skipped in one account, by date.
    func occurrences(for account: AccountID, in range: ClosedRange<CivilDate>, today: CivilDate) -> [Occurrence] {
        let lastCheckIn = checkIns(for: account).last?.date
        var found: [Occurrence] = []

        for schedule in schedules where schedule.touches(account) {
            let history = pastAmounts(of: schedule)
            // A moved date can bring an occurrence in from outside the range, so look a little wider.
            for (due, expected) in schedule.dates(expectedIn: (range.lowerBound - 45)...(range.upperBound + 45)) {
                for share in schedule.shares(due: due, expected: expected, history: history) where share.account == account {
                    let id = OccurrenceID(schedule: schedule.id, due: due, account: account)
                    let note = notes[id]
                    guard share.amount != .zero || note != nil else { continue }
                    let date = note?.posting?.date ?? note?.newDate ?? expected
                    guard range.contains(date) else { continue }

                    let size = note?.posting?.amount ?? note?.newAmount ?? share.amount
                    let moneyIn = share.moneyIn
                    var occurrence = Occurrence(
                        id: id, name: schedule.name, isPaycheck: schedule.isPaycheck, automatic: schedule.automatic,
                        paid: note?.paid ?? false, lastDay: due + schedule.grace, expected: note?.newDate ?? expected,
                        amount: moneyIn ? size : -size, state: .projected, placement: .onDate, posting: note?.posting
                    )
                    if note?.posting != nil {
                        occurrence.state = .posted
                        occurrence.placement = .settled
                    } else if note?.skipped == true {
                        occurrence.state = .skipped
                        occurrence.placement = .settled
                    } else {
                        occurrence.place(today: today, lastCheckIn: lastCheckIn)
                        if note?.newAmount != nil || note?.newDate != nil { occurrence.state = .updated }
                        if occurrence.expected < today, occurrence.placement != .takenAsPosted { occurrence.state = .overdue }
                    }
                    found.append(occurrence)
                }
            }
        }
        return found.sorted { ($0.sortDate, $0.name, $0.id.due) < ($1.sortDate, $1.name, $1.id.due) }
    }

    /// Real amounts of a schedule. A paycheck's parts are added up, once every account has confirmed its own;
    /// a transfer is one amount seen from two sides.
    func pastAmounts(of schedule: Schedule) -> [PastAmount] {
        var postings: [CivilDate: [AccountID: OccurrenceNote.Posting]] = [:]
        for (id, note) in notes where id.schedule.root == schedule.id.root {
            if let posting = note.posting { postings[id.due, default: [:]][id.account] = posting }
        }
        return postings.compactMap { due, parts in
            switch schedule.money {
            case .paycheck(let splits):
                let split = splits.filter { $0.from <= due }.max { $0.from < $1.from }
                guard let split, split.parts.allSatisfy({ parts[$0.account] != nil }) else { return nil }
                return PastAmount(date: parts.values.map(\.date).max()!, amount: parts.values.reduce(.zero) { $0 + $1.amount })
            case .transfer(let from, let to):
                return (parts[from] ?? parts[to]).map { PastAmount(date: $0.date, amount: $0.amount) }
            case .bill:
                return parts.values.max { $0.date < $1.date }.map { PastAmount(date: $0.date, amount: $0.amount) }
            }
        }
    }
}

private extension Occurrence {
    var sortDate: CivilDate { posting?.date ?? expected }

    mutating func place(today: CivilDate, lastCheckIn: CivilDate?) {
        guard expected <= today else { return }
        // A check-in made after its date that did not include it means it really has not posted.
        let seenMissing = lastCheckIn.map { $0 > expected } ?? false
        if automatic, !seenMissing, today - expected >= 2 {
            placement = .takenAsPosted
        } else if isMoneyIn, expected < today, seenMissing || !automatic {
            placement = .leftOut
        } else {
            placement = .tomorrow
        }
    }
}

private extension Schedule {
    var isPaycheck: Bool { if case .paycheck = money { true } else { false } }

    func touches(_ account: AccountID) -> Bool {
        switch money {
        case .paycheck(let splits): splits.contains { $0.parts.contains { $0.account == account } }
        case .bill(let homes): homes.contains { $0.account == account }
        case .transfer(let from, let to): from == account || to == account
        }
    }

    /// Which accounts one occurrence moves money in, and how much.
    func shares(due: CivilDate, expected: CivilDate, history: [PastAmount]) -> [(account: AccountID, amount: Cents, moneyIn: Bool)] {
        func total(moneyIn: Bool) -> Cents { amount.amount(on: expected, moneyIn: moneyIn, history: history) }
        switch money {
        case .paycheck(let splits):
            guard let split = splits.filter({ $0.from <= due }).max(by: { $0.from < $1.from }) else { return [] }
            return split.divide(total(moneyIn: true)).map { ($0.account, $0.amount, true) }
        case .bill(let homes):
            guard let home = homes.filter({ $0.from <= due }).max(by: { $0.from < $1.from }) ?? homes.min(by: { $0.from < $1.from }) else { return [] }
            return [(home.account, total(moneyIn: false), false)]
        case .transfer(let from, let to):
            let size = total(moneyIn: false)
            return [(from, size, false), (to, size, true)]
        }
    }
}
