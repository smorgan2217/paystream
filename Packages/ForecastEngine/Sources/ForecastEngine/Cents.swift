/// An amount of money in whole cents. Money in is positive, money out is negative.
public struct Cents: Hashable, Comparable, Codable, Sendable, ExpressibleByIntegerLiteral {
    public var value: Int

    public init(_ value: Int) { self.value = value }
    public init(integerLiteral value: Int) { self.value = value }
    public init(dollars: Int, cents: Int = 0) { value = dollars * 100 + (dollars < 0 ? -cents : cents) }

    public static let zero = Cents(0)

    public static func < (a: Cents, b: Cents) -> Bool { a.value < b.value }
    public static func + (a: Cents, b: Cents) -> Cents { Cents(a.value + b.value) }
    public static func - (a: Cents, b: Cents) -> Cents { Cents(a.value - b.value) }
    public static prefix func - (a: Cents) -> Cents { Cents(-a.value) }
    public static func += (a: inout Cents, b: Cents) { a.value += b.value }
    public static func -= (a: inout Cents, b: Cents) { a.value -= b.value }

    public var isNegative: Bool { value < 0 }
    public var magnitude: Cents { Cents(abs(value)) }

    /// The part of this amount that falls on parts `from..<to` when it is spread evenly over `count` parts.
    /// Every cent lands somewhere: the parts always add up to the whole.
    public func share(from: Int, to: Int, of count: Int) -> Cents {
        guard count > 0, to > from else { return .zero }
        return Cents(value * to / count - value * from / count)
    }
}

extension Cents {
    /// Reads what a person types or pastes: `1234.5`, `$1,234.56`, `-20`, `(20.00)`. Anything doubtful is nil.
    public init?(parsing text: String) {
        var body = text.filter { !$0.isWhitespace }
        var negative = false
        if body.hasPrefix("("), body.hasSuffix(")") {
            negative = true
            body = String(body.dropFirst().dropLast())
        }
        func takeSign() {
            if let first = body.first, first == "-" || first == "−" {
                negative = true
                body.removeFirst()
            }
        }
        takeSign()
        if body.first == "$" { body.removeFirst() }
        if !negative { takeSign() }

        let parts = body.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count <= 2 else { return nil }
        let whole = parts[0], fraction = parts.count == 2 ? parts[1] : ""
        guard !(whole.isEmpty && fraction.isEmpty), fraction.count <= 2 else { return nil }

        // Commas are optional, but where they are used they must be in the right places.
        let groups = whole.split(separator: ",", omittingEmptySubsequences: false)
        if groups.count > 1 {
            guard (1...3).contains(groups[0].count), groups.dropFirst().allSatisfy({ $0.count == 3 }) else { return nil }
        }
        let digits = groups.joined()
        guard digits.count <= 12, (digits + fraction).allSatisfy({ $0.isASCII && $0.isNumber }) else { return nil }

        let dollars = digits.isEmpty ? 0 : Int(digits)!
        let cents = fraction.isEmpty ? 0 : Int(fraction)! * (fraction.count == 1 ? 10 : 1)
        value = (dollars * 100 + cents) * (negative ? -1 : 1)
    }

    private var digits: (dollars: String, cents: String) {
        let plain = String(abs(value) / 100), cents = abs(value) % 100
        var grouped = ""
        for (index, digit) in plain.enumerated() {
            if index > 0, (plain.count - index) % 3 == 0 { grouped.append(",") }
            grouped.append(digit)
        }
        return (grouped, cents < 10 ? "0\(cents)" : "\(cents)")
    }

    /// `$1,234.56`, or `−$20.00` with a real minus sign.
    public var formatted: String { (isNegative ? "−$" : "$") + digits.dollars + "." + digits.cents }

    /// `1,234.56`, for a box to type in.
    public var plain: String { (isNegative ? "-" : "") + digits.dollars + "." + digits.cents }

    /// What VoiceOver says: `minus 142 dollars and 50 cents`.
    public var spoken: String {
        let dollars = abs(value) / 100, cents = abs(value) % 100
        var words = isNegative ? "minus " : ""
        if dollars > 0 || cents == 0 { words += "\(dollars) dollar\(dollars == 1 ? "" : "s")" }
        if dollars > 0, cents > 0 { words += " and " }
        if cents > 0 { words += "\(cents) cent\(cents == 1 ? "" : "s")" }
        return words
    }
}
