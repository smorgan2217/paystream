/// One time a schedule falls due in one account. Its due date never changes, so it keeps its identity when it moves.
public struct OccurrenceID: Hashable, Codable, Sendable {
    public var schedule: ScheduleID
    public var due: CivilDate
    public var account: AccountID
    public init(schedule: ScheduleID, due: CivilDate, account: AccountID) {
        self.schedule = schedule; self.due = due; self.account = account
    }
}

/// What is known about one occurrence beyond its schedule.
public struct OccurrenceNote: Hashable, Codable, Sendable {
    public struct Posting: Hashable, Codable, Sendable {
        public var date: CivilDate
        /// No sign.
        public var amount: Cents
        public init(date: CivilDate, amount: Cents) { self.date = date; self.amount = amount }
    }

    /// The real amount or date, learned before it posted. No sign.
    public var newAmount: Cents?
    public var newDate: CivilDate?
    /// A bill Seth pays himself: he has sent it.
    public var paid: Bool
    public var skipped: Bool
    public var posting: Posting?

    public init(newAmount: Cents? = nil, newDate: CivilDate? = nil, paid: Bool = false, skipped: Bool = false, posting: Posting? = nil) {
        self.newAmount = newAmount; self.newDate = newDate; self.paid = paid; self.skipped = skipped; self.posting = posting
    }
}

/// The balance the bank showed at one moment, and what that balance already included.
public struct CheckIn: Hashable, Codable, Sendable, Identifiable {
    public var id: String
    public var account: AccountID
    public var date: CivilDate
    public var balance: Cents
    /// Occurrences that had posted by then and were not in an earlier check-in.
    public var included: Set<OccurrenceID>
    /// A refund or deposit that no schedule knows about.
    public var otherMoneyIn: Cents

    public init(id: String, account: AccountID, date: CivilDate, balance: Cents, included: Set<OccurrenceID> = [], otherMoneyIn: Cents = .zero) {
        self.id = id; self.account = account; self.date = date; self.balance = balance
        self.included = included; self.otherMoneyIn = otherMoneyIn
    }
}

/// Everyday spending expected each pay period, from a date.
public struct Allowance: Hashable, Codable, Sendable {
    public var from: CivilDate
    public var amount: Cents
    public init(from: CivilDate, amount: Cents) { self.from = from; self.amount = amount }
}

public struct Account: Hashable, Codable, Sendable, Identifiable {
    public var id: AccountID
    public var name: String
    public var floor: Cents
    public var allowances: [Allowance]
    public init(id: AccountID, name: String, floor: Cents = .zero, allowances: [Allowance] = []) {
        self.id = id; self.name = name; self.floor = floor; self.allowances = allowances
    }

    /// The allowance in force when a period starts.
    func allowance(for period: PayPeriod) -> Cents {
        allowances.filter { $0.from <= period.start }.max { $0.from < $1.from }?.amount ?? .zero
    }
}

public struct PayPeriod: Hashable, Codable, Sendable {
    public var start: CivilDate
    public var days: Int
    public init(start: CivilDate, days: Int) { self.start = start; self.days = days }
    public var end: CivilDate { start + (days - 1) }
    public var next: PayPeriod { PayPeriod(start: start + days, days: days) }

    /// The period of the same length, in the same rhythm, that holds a date.
    public func holding(_ date: CivilDate) -> PayPeriod {
        let behind = ((date - start) % days + days) % days
        return PayPeriod(start: date - behind, days: days)
    }
}

/// Everything the engine works from. Check-ins are kept in the order they were made.
public struct Ledger: Hashable, Codable, Sendable {
    public var accounts: [Account]
    public var schedules: [Schedule]
    public var notes: [OccurrenceID: OccurrenceNote]
    public var checkIns: [CheckIn]
    /// Any one pay period; the others follow from it.
    public var payPeriod: PayPeriod

    public init(accounts: [Account], schedules: [Schedule], notes: [OccurrenceID: OccurrenceNote] = [:], checkIns: [CheckIn] = [], payPeriod: PayPeriod) {
        self.accounts = accounts; self.schedules = schedules; self.notes = notes
        self.checkIns = checkIns; self.payPeriod = payPeriod
    }

    /// Oldest first; two on one day stay in the order they were made.
    public func checkIns(for account: AccountID) -> [CheckIn] {
        checkIns.enumerated().filter { $0.element.account == account }
            .sorted { ($0.element.date, $0.offset) < ($1.element.date, $1.offset) }
            .map(\.element)
    }
}

extension Ledger {
    /// Confirms that something posted. If a later check-in's balance already had it, it joins that check-in:
    /// the spending figure is corrected and the bank's balance is left alone. A check-in on the same day that
    /// offered it, and was saved without it, did not have it.
    public mutating func post(_ id: OccurrenceID, on date: CivilDate, amount: Cents) {
        unpost(id)
        let offered = occurrences(for: id.account, in: (date - 400)...date, today: date).contains { $0.id == id }
        notes[id, default: OccurrenceNote()].posting = .init(date: date, amount: amount)
        guard let checkIn = checkIns(for: id.account).first(where: { offered ? $0.date > date : $0.date >= date }),
              let index = checkIns.firstIndex(where: { $0.id == checkIn.id }) else { return }
        // Anything before the first check-in is already history.
        checkIns[index].included.insert(id)
    }

    public mutating func unpost(_ id: OccurrenceID) {
        notes[id]?.posting = nil
        for index in checkIns.indices { checkIns[index].included.remove(id) }
    }
}
