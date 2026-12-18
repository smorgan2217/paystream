import ForecastEngine
import Foundation

/// One versioned file. Reading never writes; writing replaces the whole file at once, so a crash leaves the old one.
///
/// Version history (each step is tested against a saved copy of the older form):
/// - 0: the Milestone 1 trial, `Trial/trial.json`: `firstOpened`, `today`, `ledger`, with no version.
/// - 1: `{"kind": "paystream.book", "version": 1, "book": Book}`. Sprint 2.2.
public struct BookFile: Sendable {
    public static let version = 1
    static let kind = "paystream.book"

    public let url: URL
    /// Where Milestone 1 kept the trial. Read once, if there is no book yet; never written or removed.
    public let trialURL: URL?

    public init(url: URL, trialURL: URL? = nil) { self.url = url; self.trialURL = trialURL }

    /// The folder PayStream keeps its book in.
    public static func standard(in folder: URL) -> BookFile {
        BookFile(url: folder.appending(path: "Book").appending(path: "book.json"),
                 trialURL: folder.appending(path: "Trial").appending(path: "trial.json"))
    }

    public func open() throws(StoreProblem) -> (book: Book?, opened: Opened) {
        if let data = try? Data(contentsOf: url) { return try Self.decode(data) }
        if let trialURL, let data = try? Data(contentsOf: trialURL) {
            // A damaged trial is only made-up figures; starting fresh is right.
            if let book = try? Self.upgradeTrial(data) { return (book, .upgraded(from: 0)) }
        }
        return (nil, .nothing)
    }

    public func save(_ book: Book) throws {
        let folder = url.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        #if canImport(Darwin)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        var marked = folder
        try marked.setResourceValues(values)
        #endif
        try Self.encode(book).write(to: url, options: Self.writing)
    }

    #if os(iOS)
    // Readable after the first unlock following a restart, so alerts can still work (ARCHITECTURE.md).
    static let writing: Data.WritingOptions = [.atomic, .completeFileProtectionUntilFirstUserAuthentication]
    #else
    static let writing: Data.WritingOptions = [.atomic]
    #endif

    // MARK: The form on disk

    private struct Envelope: Codable {
        var kind: String
        var version: Int
    }

    private struct Current: Codable {
        var kind: String
        var version: Int
        var book: Book
    }

    static func encode(_ book: Book) throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(Current(kind: kind, version: version, book: book))
    }

    static func decode(_ data: Data) throws(StoreProblem) -> (book: Book?, opened: Opened) {
        let decoder = JSONDecoder()
        guard let envelope = try? decoder.decode(Envelope.self, from: data), envelope.kind == kind else { throw .damaged }
        guard envelope.version <= version else { throw .newer(version: envelope.version) }
        guard envelope.version == version, let current = try? decoder.decode(Current.self, from: data) else { throw .damaged }
        return (current.book, .kept)
    }

    private struct TrialV0: Codable {
        var firstOpened: Date
        var today: CivilDate
        var ledger: Ledger
    }

    /// Version 0 to 1: the trial's made-up figures become the sample, on the trial's day.
    static func upgradeTrial(_ data: Data) throws -> Book {
        let old = try JSONDecoder().decode(TrialV0.self, from: data)
        return Book(firstOpened: old.firstOpened, ledger: old.ledger, sampleDay: old.today)
    }
}
