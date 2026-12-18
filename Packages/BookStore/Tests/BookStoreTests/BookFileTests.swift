import BookStore
import ForecastEngine
import ForecastSamples
import Foundation
import Testing

@Suite struct BookFileTests {
    let folder: URL

    init() throws {
        folder = FileManager.default.temporaryDirectory.appending(path: "BookStoreTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    var file: BookFile { .standard(in: folder) }
    var sample: Book { Book(firstOpened: Date(timeIntervalSinceReferenceDate: 800_000_000), ledger: Trial.ledger, sampleDay: Trial.today) }

    @Test func nothingKeptYet() throws {
        let opened = try file.open()
        #expect(opened.book == nil && opened.opened == .nothing)
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
    }

    @Test func whatIsSavedOpensTheSame() throws {
        var book = sample
        var draft = CheckInDraft(ledger: book.ledger, account: Trial.everyday, today: Trial.today)
        draft.balance = Cents(parsing: "2237.60")
        book.ledger = try #require(draft.result(id: "a")).ledger
        book.ledger.notes[OccurrenceID(schedule: "home", due: CivilDate(2026, 3, 1)!, account: Trial.everyday), default: OccurrenceNote()].paid = true
        try file.save(book)
        let opened = try file.open()
        #expect(opened.book == book && opened.opened == .kept)
    }

    @Test func realFiguresHaveNoSampleDay() throws {
        var book = sample
        book.sampleDay = nil
        try file.save(book)
        #expect(try file.open().book?.isSample == false)
    }

    /// The saved copy of a Milestone 1 trial file, two days in, with one check-in.
    @Test func theTrialBecomesTheSample() throws {
        let fixture = try #require(Bundle.module.url(forResource: "trial-v0", withExtension: "json", subdirectory: "Fixtures"))
        let trial = try #require(file.trialURL)
        try FileManager.default.createDirectory(at: trial.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: fixture, to: trial)
        let opened = try file.open()
        #expect(opened.opened == .upgraded(from: 0))
        let book = try #require(opened.book)
        #expect(book.sampleDay == Trial.today + 2)
        #expect(book.firstOpened == Date(timeIntervalSinceReferenceDate: 787_000_000))
        #expect(book.ledger.checkIns.last?.balance == Cents(parsing: "2237.60"))
        #expect(book.ledger.forecast(for: Trial.everyday, today: Trial.today)?.balanceNow == Cents(parsing: "2237.60"))
        // Opening wrote nothing; the next save writes the new form and leaves the trial alone.
        #expect(!FileManager.default.fileExists(atPath: file.url.path))
        try file.save(book)
        #expect(try file.open().opened == .kept)
        #expect(FileManager.default.fileExists(atPath: trial.path))
    }

    @Test func aBookWinsOverTheTrial() throws {
        try file.save(sample)
        let trial = try #require(file.trialURL)
        try FileManager.default.createDirectory(at: trial.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("{}".utf8).write(to: trial)
        #expect(try file.open().opened == .kept)
    }

    /// Never replaced, whatever is wrong with it.
    @Test(arguments: ["", "not a PayStream file", #"{"kind":"something else","version":1}"#, #"{"kind":"paystream.book","version":1,"book":{}}"#])
    func aDamagedFileIsLeftAlone(contents: String) throws {
        try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(contents.utf8).write(to: file.url)
        #expect(throws: StoreProblem.damaged) { try file.open() }
        #expect(try Data(contentsOf: file.url) == Data(contents.utf8))
    }

    @Test func aFileFromALaterVersionIsLeftAlone() throws {
        let later = #"{"kind":"paystream.book","version":7,"book":{"anything":true}}"#
        try FileManager.default.createDirectory(at: file.url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(later.utf8).write(to: file.url)
        #expect(throws: StoreProblem.newer(version: 7)) { try file.open() }
        #expect(try String(contentsOf: file.url, encoding: .utf8) == later)
    }

    @Test func savingReplacesTheWholeFile() throws {
        try file.save(sample)
        var smaller = sample
        smaller.ledger.schedules = []
        try file.save(smaller)
        #expect(try file.open().book == smaller)
    }
}
