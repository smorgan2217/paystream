import BookStore
import ForecastEngine
import ForecastSamples
import Foundation

/// The figures PayStream keeps. Every change is written to the phone before it shows, so what you see is what is kept.
@Observable
final class BookModel {
    /// Where something went wrong, so it is said right there.
    enum Place: Hashable { case checkIn(AccountID), needsYou, sample, setup, bills, timeline }

    struct Failure: Equatable {
        let place: Place, words: String
    }

    struct Undo: Equatable {
        let id = UUID()
        let words: String
        fileprivate let ledger: Ledger
        static func == (a: Undo, b: Undo) -> Bool { a.id == b.id }
    }

    /// Set when the kept file could not be read. Then nothing is ever written.
    private(set) var problem: StoreProblem?
    private(set) var undo: Undo?
    private(set) var failure: Failure?
    private var book: Book
    @ObservationIgnored private let file: BookFile
    @ObservationIgnored private let failSaves: Bool

    var ledger: Ledger { book.ledger }
    var isSample: Bool { book.isSample }
    var firstOpened: Date { book.firstOpened }
    /// The phone's day, kept as a stored value so every screen redraws when it changes (`newDay()`).
    private var phoneDay = CivilDate.phoneToday
    /// The sample's made-up day, or the phone's.
    var today: CivilDate { book.sampleDay ?? phoneDay }

    /// Called at midnight, when the clock or time zone changes, and when PayStream comes back to the front,
    /// so a screen left open overnight never shows yesterday's figures.
    func newDay() {
        let now = CivilDate.phoneToday
        if now != phoneDay { phoneDay = now }
    }

    init(folder: URL = .applicationSupportDirectory) {
        file = .standard(in: folder)
        let arguments = ProcessInfo.processInfo.arguments
        #if DEBUG
        if arguments.contains("-startFresh") {
            for url in [file.url, file.trialURL].compactMap({ $0 }) { try? FileManager.default.removeItem(at: url) }
        }
        if arguments.contains("-damagedStore") {
            try? FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? Data("not a PayStream file".utf8).write(to: file.url)
        }
        failSaves = arguments.contains("-failSaves")
        #else
        failSaves = false
        #endif
        book = Self.empty(firstOpened: .now)
        #if DEBUG
        // The simulator tests start from the sample.
        if arguments.contains("-withSample") { book = Self.sample(firstOpened: .now) }
        #endif
        do {
            let opened = try file.open()
            if let kept = opened.book {
                book = kept
                // Bring an older form up to date on disk at once.
                if opened.opened != .kept { try? file.save(kept) }
            } else {
                // A new install starts empty, with a way in to add an account or try the sample.
                try? file.save(book)
            }
        } catch {
            problem = error
        }
    }

    private static func empty(firstOpened: Date) -> Book {
        let today = CivilDate.phoneToday
        let period = PayPeriod(start: today - (today.weekday.rawValue + 1) % 7, days: 14)
        return Book(firstOpened: firstOpened, ledger: Ledger(accounts: [], schedules: [], payPeriod: period))
    }

    private static func sample(firstOpened: Date) -> Book {
        Book(firstOpened: firstOpened, ledger: Trial.ledger, sampleDay: Trial.today)
    }

    func forecast(for account: AccountID) -> Forecast? { ledger.forecast(for: account, today: today) }

    func draft(for account: AccountID) -> CheckInDraft { CheckInDraft(ledger: ledger, account: account, today: today) }

    /// Saves first. On failure nothing changes, and the place it happened is told.
    @discardableResult
    func change(_ words: String, at place: Place, to ledger: Ledger, undoable: Bool = true) -> Bool {
        var next = book
        next.ledger = ledger
        guard write(next, at: place) else { return false }
        undo = undoable ? Undo(words: words, ledger: book.ledger) : nil
        book = next
        return true
    }

    func markPaid(_ occurrence: Occurrence, _ paid: Bool = true, at place: Place = .needsYou) {
        var ledger = ledger
        ledger.notes[occurrence.id, default: OccurrenceNote()].paid = paid
        change(paid ? "\(occurrence.name) marked paid" : "\(occurrence.name) marked not paid", at: place, to: ledger)
    }

    func undoLast() {
        guard let undo, write(withLedger(undo.ledger), at: .needsYou) else { return }
        book.ledger = undo.ledger
        self.undo = nil
    }

    func forget(_ undo: Undo) { if self.undo == undo { self.undo = nil } }

    func clearFailure(at place: Place) { if failure?.place == place { failure = nil } }

    // MARK: The sample

    /// A day later on the sample's made-up calendar.
    func nextDay() {
        guard let day = book.sampleDay else { return }
        var next = book
        next.sampleDay = day + 1
        if write(next, at: .sample) { book = next; undo = nil }
    }

    /// The sample as it was at the start. The day PayStream first opened is kept.
    func loadSample() {
        let next = Self.sample(firstOpened: book.firstOpened)
        if write(next, at: .sample) { book = next; undo = nil }
    }

    /// Removes every account, bill and check-in. The day PayStream first opened is kept.
    func clearEverything() {
        let next = Self.empty(firstOpened: book.firstOpened)
        if write(next, at: .sample) { book = next; undo = nil }
    }

    private func withLedger(_ ledger: Ledger) -> Book {
        var next = book
        next.ledger = ledger
        return next
    }

    private func write(_ next: Book, at place: Place) -> Bool {
        guard problem == nil else { return false }
        do {
            if failSaves { throw CocoaError(.fileWriteUnknown) }
            try file.save(next)
            failure = nil
            return true
        } catch {
            failure = Failure(place: place, words: "Couldn’t save on this phone, so nothing was changed. Try again.")
            return false
        }
    }
}

extension CivilDate {
    /// Today on the phone's own calendar.
    static var phoneToday: CivilDate {
        let parts = Calendar.current.dateComponents([.year, .month, .day], from: .now)
        return CivilDate(clamping: parts.year ?? 2026, parts.month ?? 1, parts.day ?? 1)
    }
}
