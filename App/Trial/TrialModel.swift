import ForecastEngine
import ForecastSamples
import Foundation

/// The made-up accounts of Milestone 1, kept in one small file. Milestone 2 replaces this with real storage.
@Observable
final class TrialModel {
    private struct Saved: Codable {
        var firstOpened: Date
        var today: CivilDate
        var ledger: Ledger
    }

    struct Undo: Equatable {
        let id = UUID()
        let words: String
        fileprivate let ledger: Ledger
        static func == (a: Undo, b: Undo) -> Bool { a.id == b.id }
    }

    private var saved: Saved
    private(set) var undo: Undo?
    /// True when the file could not be written, so the screen can say so.
    private(set) var cannotSave = false
    @ObservationIgnored private let file: URL

    var today: CivilDate { saved.today }
    var ledger: Ledger { saved.ledger }
    var firstOpened: Date { saved.firstOpened }

    init(folder: URL = .applicationSupportDirectory.appending(path: "Trial")) {
        file = folder.appending(path: "trial.json")
        let fresh = Saved(firstOpened: .now, today: Trial.today, ledger: Trial.ledger)
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-startFresh") { try? FileManager.default.removeItem(at: file) }
        #endif
        if let data = try? Data(contentsOf: file), let old = try? JSONDecoder().decode(Saved.self, from: data) {
            saved = old
        } else {
            saved = fresh
            save()
        }
    }

    func forecast(for account: AccountID) -> Forecast? { ledger.forecast(for: account, today: today) }

    func draft(for account: AccountID) -> CheckInDraft { CheckInDraft(ledger: ledger, account: account, today: today) }

    func change(_ words: String, to ledger: Ledger) {
        undo = Undo(words: words, ledger: saved.ledger)
        saved.ledger = ledger
        save()
    }

    func markPaid(_ occurrence: Occurrence) {
        var ledger = ledger
        ledger.notes[occurrence.id, default: OccurrenceNote()].paid = true
        change("\(occurrence.name) marked paid", to: ledger)
    }

    func undoLast() {
        guard let undo else { return }
        saved.ledger = undo.ledger
        self.undo = nil
        save()
    }

    func forget(_ undo: Undo) { if self.undo == undo { self.undo = nil } }

    /// A day later on the made-up calendar.
    func nextDay() {
        undo = nil
        saved.today = today + 1
        save()
    }

    /// Back to the beginning. The day the app was first opened is kept.
    func startOver() {
        undo = nil
        saved.today = Trial.today
        saved.ledger = Trial.ledger
        save()
    }

    private func save() {
        do {
            var folder = file.deletingLastPathComponent()
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try folder.setResourceValues(values)
            try JSONEncoder().encode(saved).write(to: file, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            cannotSave = false
        } catch {
            cannotSave = true
        }
    }
}
