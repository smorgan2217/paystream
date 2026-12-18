import ForecastEngine
import Foundation

/// Everything PayStream keeps about Seth's money, apart from statements (Milestone 4).
public struct Book: Codable, Hashable, Sendable {
    /// When PayStream first opened on this device. Shown in About, so an install that kept the data can be told apart.
    public var firstOpened: Date
    public var ledger: Ledger
    /// Sample figures carry their own made-up calendar, which can be moved along. Real figures use the phone's date.
    public var sampleDay: CivilDate?

    public init(firstOpened: Date, ledger: Ledger, sampleDay: CivilDate? = nil) {
        self.firstOpened = firstOpened; self.ledger = ledger; self.sampleDay = sampleDay
    }

    public var isSample: Bool { sampleDay != nil }
}

/// Why a file could not be opened. Whatever the reason, the file is left exactly as it was.
public enum StoreProblem: Error, Hashable, Sendable {
    /// Not a PayStream file, or damaged.
    case damaged
    /// Written by a later version of PayStream than this one.
    case newer(version: Int)
}

/// How a book came to be open.
public enum Opened: Hashable, Sendable {
    /// Nothing was kept yet.
    case nothing
    case kept
    /// Kept by an older version, and brought up to date in memory. It is written in the new form at the next save.
    case upgraded(from: Int)
}
