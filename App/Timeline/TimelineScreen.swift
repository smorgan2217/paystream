import Charts
import ForecastEngine
import SwiftUI

/// The Timeline, as in the approved design (direction B, 17 Dec 2026): account buttons, 30 days to a year,
/// the balance curve with the floor and the low point, then day by day. A row opens in place with its date,
/// amount, Posted, Skip and Move. Swipe right posts, swipe left skips. Every figure comes from `Ledger.timeline`.
struct TimelineScreen: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    enum Span: Int, CaseIterable, Identifiable {
        case month = 30, quarter = 91, half = 182, year = 365
        var id: Int { rawValue }
        var label: String {
            switch self { case .month: "30 days"; case .quarter: "3 months"; case .half: "6 months"; case .year: "1 year" }
        }
    }

    @State private var chosen: AccountID?
    @State private var span = Span.month
    @State private var open: OccurrenceID?

    private var account: AccountID? {
        chosen.flatMap { id in book.ledger.accounts.contains { $0.id == id } ? id : nil } ?? book.ledger.accounts.first?.id
    }

    var body: some View {
        NavigationStack {
            List {
                Group {
                    if book.ledger.accounts.isEmpty {
                        Text("Add an account in Settings > Accounts and pay first.").foregroundStyle(theme.secondary)
                    } else {
                        controls
                        if book.failure?.place == .timeline, let words = book.failure?.words {
                            Text(words).font(.subheadline).foregroundStyle(theme.attention)
                        }
                        if let account, let timeline = book.ledger.timeline(for: account, today: book.today, days: span.rawValue) {
                            BalanceCurve(timeline: timeline, span: span)
                            ForEach(Array(timeline.rows.enumerated()), id: \.element.id) { index, row in
                                TimelineRow(row: row, showsDate: index == 0 || timeline.rows[index - 1].date != row.date,
                                            isLast: index == timeline.rows.count - 1, open: $open)
                            }
                            if timeline.rows.isEmpty {
                                Text("Nothing comes in or goes out in this stretch.").foregroundStyle(theme.secondary)
                            }
                        } else if account != nil {
                            Text("Check in to this account on Today to start its Timeline.").foregroundStyle(theme.secondary)
                        }
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
            .keyboardStripHost()
            .background(theme.background)
            .navigationTitle("Timeline")
            .animation(.default, value: open)
            .onChange(of: account) { open = nil }
            .onChange(of: span) { open = nil }
            .onDisappear { book.clearFailure(at: .timeline) }
        }
        .safeAreaInset(edge: .bottom) { UndoBar() }
    }

    /// The account buttons and the stretch to show.
    @ViewBuilder private var controls: some View {
        Flexible(spacing: 8) {
            ForEach(book.ledger.accounts) { item in
                let isOn = item.id == account
                let low = book.ledger.forecast(for: item.id, today: book.today, days: span.rawValue)?.low(within: span.rawValue)
                let short = low.map { $0.balance < $0.floor } ?? false
                Button { chosen = item.id } label: {
                    HStack(spacing: 8) {
                        if short && !isOn {
                            Circle().fill(theme.bad).frame(width: 8, height: 8).accessibilityHidden(true)
                        }
                        Text(short && !isOn ? "\(item.name), low \(low?.date.short ?? "")" : item.name)
                            .font(.subheadline.weight(isOn ? .semibold : .medium))
                    }
                    .padding(.horizontal, 14)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .foregroundStyle(isOn ? theme.background : theme.ink)
                    .background(isOn ? theme.ink : theme.card, in: .capsule)
                    .contentShape(.capsule)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isOn ? .isSelected : [])
                .accessibilityIdentifier("timeline-account-\(item.name)")
            }
        }
        Picker("Show", selection: $span) {
            ForEach(Span.allCases) { Text($0.label).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("timeline-span")
    }
}

/// The balance at the end of each day, with the floor dashed and the lowest point marked.
private struct BalanceCurve: View {
    let timeline: Timeline
    let span: TimelineScreen.Span
    @Environment(\.theme) private var theme

    var body: some View {
        let low = timeline.low
        let floor = timeline.forecast.account.floor
        VStack(alignment: .leading, spacing: 4) {
            Chart {
                ForEach(timeline.points, id: \.date) { point in
                    AreaMark(x: .value("Day", point.date.phoneDate), y: .value("Balance", point.balance.value))
                        .foregroundStyle(theme.accent.opacity(0.12))
                        .interpolationMethod(.stepEnd)
                    LineMark(x: .value("Day", point.date.phoneDate), y: .value("Balance", point.balance.value))
                        .foregroundStyle(low.balance < floor ? theme.bad : theme.accent)
                        .lineStyle(StrokeStyle(lineWidth: 2.5, lineJoin: .round))
                        .interpolationMethod(.stepEnd)
                }
                RuleMark(y: .value("Floor", floor.value))
                    .foregroundStyle(theme.secondary)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 4]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Floor \(floor.brief)").font(.caption).foregroundStyle(theme.secondary)
                    }
                PointMark(x: .value("Day", low.date.phoneDate), y: .value("Balance", low.balance.value))
                    .foregroundStyle(low.balance < floor ? theme.bad : theme.accent)
                    .symbolSize(90)
                    .annotation(position: .top, spacing: 6) {
                        VStack(spacing: 0) {
                            Text("Low \(low.balance.brief)").font(.subheadline.weight(.semibold))
                            Text(low.date.short).font(.caption)
                        }
                        .foregroundStyle(low.balance < floor ? theme.bad : theme.ink)
                    }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .chartYScale(domain: .automatic(includesZero: false))
            .frame(height: 170)
            HStack {
                Text("Today")
                Spacer()
                Text((timeline.points.last?.date ?? timeline.forecast.today).short)
            }
            .font(.footnote).foregroundStyle(theme.secondary)
            .accessibilityHidden(true)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(words)
        .accessibilityIdentifier("timeline-curve")
    }

    private var words: String {
        let low = timeline.low
        let floor = timeline.forecast.account.floor
        let place = low.balance < floor ? "\(low.underFloor.spoken) under" : "above"
        return "Projected balance for the next \(span.label). Lowest is \(low.balance.spoken) on \(low.date.withDay), \(place) the \(floor.spoken) floor."
    }
}

/// One time something comes in or goes out. Tapping it opens Posted, Skip and Move right here.
private struct TimelineRow: View {
    let row: Timeline.Row
    let showsDate: Bool
    let isLast: Bool
    @Binding var open: OccurrenceID?
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    private var isOpen: Bool { open == row.id }
    private var isSettled: Bool { row.status == .posted || row.status == .skipped }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            VStack(alignment: .trailing, spacing: 0) {
                if showsDate {
                    Text(weekday).font(.footnote).foregroundStyle(theme.secondary)
                    Text(row.date.short).font(.subheadline).foregroundStyle(theme.ink)
                }
            }
            .frame(width: 56, alignment: .trailing)
            .accessibilityHidden(true)

            marker
                .frame(width: 22)
                .frame(maxHeight: .infinity, alignment: .top)
                .background(alignment: .top) {
                    if !isLast { Rectangle().fill(theme.line).frame(width: 2).padding(.top, 10).accessibilityHidden(true) }
                }

            VStack(alignment: .leading, spacing: 0) {
                Button { open = isOpen ? nil : row.id } label: { summary }
                    .buttonStyle(.plain)
                    .accessibilityLabel(spoken)
                    .accessibilityHint(isOpen ? "Closes it" : "Opens Posted, Skip and Move here")
                    .accessibilityIdentifier("timeline-\(row.occurrence.name)-\(row.occurrence.id.due.short)")
                if isOpen {
                    RowEditor(row: row) { open = nil }
                }
            }
            .padding(isOpen ? 14 : 0)
            .background(isOpen ? theme.card : .clear, in: .rect(cornerRadius: 20))
        }
        .padding(.bottom, 8)
        .swipeActions(edge: .leading, allowsFullSwipe: true) {
            // Only something whose day has come posts with a swipe; posting early is done in the open row,
            // with its real date (review S25-R3).
            if !isSettled, row.occurrence.expected <= book.today {
                Button("Posted") { post() }.tint(theme.good)
            }
        }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if !isSettled {
                Button("Skip") { skip() }.tint(theme.secondary)
            }
        }
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(row.occurrence.name)
                    .strikethrough(row.status == .skipped)
                    .foregroundStyle(isSettled ? theme.secondary : theme.ink)
                Spacer(minLength: 0)
                Text(signed)
                    .monospacedDigit()
                    .foregroundStyle(row.occurrence.isMoneyIn && !isSettled ? theme.good : (isSettled ? theme.secondary : theme.ink))
            }
            HStack(spacing: 8) {
                Text(status.words).foregroundStyle(status.needsSeth ? theme.attention : theme.secondary)
                Spacer(minLength: 0)
                if let after = row.balanceAfter {
                    Text(after.formatted).monospacedDigit()
                        .foregroundStyle(after < row.occurrenceFloor(in: book.ledger) ? theme.bad : theme.secondary)
                }
            }
            .font(.footnote)
        }
        .frame(minHeight: 44)
        .contentShape(.rect)
    }

    @ViewBuilder private var marker: some View {
        switch row.status {
        case .posted, .takenAsPosted:
            Image(systemName: "checkmark").font(.footnote.weight(.bold)).foregroundStyle(theme.secondary)
                .frame(width: 22, height: 22).background(theme.background)
        case .skipped:
            Image(systemName: "minus").font(.footnote.weight(.bold)).foregroundStyle(theme.secondary)
                .frame(width: 22, height: 22).background(theme.background)
        default:
            Circle()
                .strokeBorder(status.needsSeth ? theme.attention : (row.occurrence.isMoneyIn ? theme.good : theme.accent), lineWidth: 3)
                .background(Circle().fill(theme.background))
                .frame(width: 14, height: 14)
                .padding(4)
        }
    }

    private var weekday: String { ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][row.date.weekday.rawValue] }

    private var signed: String {
        let size = row.occurrence.amount
        return size.isNegative ? size.formatted : "+" + size.formatted
    }

    private var status: (words: String, needsSeth: Bool) {
        switch row.status {
        case .posted: ("Posted", false)
        case .skipped: ("Skipped", false)
        case .takenAsPosted: ("Counted as posted", false)
        case .notSeenYet: ("Not seen yet, expected tomorrow", false)
        case .lateNotCounted: ("Late, not counted until it arrives", true)
        case .notMarkedPaid: ("Not marked paid", true)
        case .markedPaid: ("Marked paid", false)
        case .changed: ("Changed", false)
        case .expected: (row.occurrence.isPaycheck ? "Deposit" : "Expected", false)
        }
    }

    private var spoken: String {
        var words = "\(row.date.withDay), \(row.occurrence.name), \(row.occurrence.amount.spoken), \(status.words)"
        if let after = row.balanceAfter { words += ", balance after \(after.spoken)" }
        return words
    }

    private func post() {
        let date = book.today
        let ledger = book.ledger.posting(row.id, on: date, amount: Cents(abs(row.occurrence.amount.value)))
        book.change("\(row.occurrence.name) posted", at: .timeline, to: ledger)
    }

    private func skip() {
        book.change("\(row.occurrence.name) skipped", at: .timeline, to: book.ledger.skipping(row.id))
    }
}

private extension Timeline.Row {
    func occurrenceFloor(in ledger: Ledger) -> Cents {
        ledger.accounts.first { $0.id == occurrence.account }?.floor ?? .zero
    }
}

/// Posted, Skip and Move for one row, in place. A posted or skipped one can be taken back.
private struct RowEditor: View {
    let row: Timeline.Row
    let close: () -> Void
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @State private var date = Date.now
    @State private var amount = ""

    private var day: CivilDate { CivilDate(date) }
    private var size: Cents? { Cents(parsing: amount).flatMap { $0.value > 0 ? $0 : nil } }
    private var canPost: Bool { size != nil && day <= book.today }
    private var canMove: Bool { size != nil && day >= book.today }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if row.status == .posted || row.status == .skipped {
                Text(row.status == .posted ? "Posted \(row.date.withDay)." : "Skipped. It won’t be counted.")
                    .font(.footnote).foregroundStyle(theme.secondary)
                Button(row.status == .posted ? "Not posted" : "Count it again") { restore() }
                    .buttonStyle(SmallButtonStyle())
                    .accessibilityIdentifier("timeline-restore")
            } else {
                Flexible(spacing: 10) {
                    DatePicker("Actual date", selection: $date, displayedComponents: .date)
                        .accessibilityIdentifier("timeline-date")
                }
                Flexible(spacing: 4) {
                    Text("Actual amount").foregroundStyle(theme.secondary)
                    Spacer(minLength: 8)
                    HStack(spacing: 2) {
                        Text("$").accessibilityHidden(true)
                        TextField("Actual amount", text: $amount, prompt: Text("0.00").foregroundStyle(theme.secondary))
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .accessibilityIdentifier("timeline-amount")
                    }
                    .padding(.horizontal, 12)
                    .frame(minWidth: 140, minHeight: 44)
                    .background(theme.field, in: .rect(cornerRadius: 12))
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(amount.isEmpty || size != nil ? theme.edge : theme.attention))
                }
                if !canPost && size != nil {
                    Text("Posted needs a date up to today. A later date is a move.").font(.footnote).foregroundStyle(theme.secondary)
                }
                HStack(spacing: 8) {
                    Button("Posted", action: post)
                        .buttonStyle(MainButtonStyle())
                        .disabled(!canPost)
                        .layoutPriority(1)
                        .accessibilityIdentifier("timeline-posted")
                    Button("Skip", action: skip)
                        .buttonStyle(SmallButtonStyle())
                        .accessibilityIdentifier("timeline-skip")
                    Button("Move", action: move)
                        .buttonStyle(SmallButtonStyle())
                        .disabled(!canMove)
                        .accessibilityIdentifier("timeline-move")
                }
            }
        }
        .padding(.top, 12)
        .onAppear {
            date = min(row.date, book.today).phoneDate
            amount = Cents(abs(row.occurrence.amount.value)).boxText
        }
        .keyboardStrip(stripLine, save: { if canPost { post() } })
    }

    private var stripLine: KeyboardStrip.Line {
        let detail: String
        if let size {
            detail = canPost ? "Posted \(day.short), \(size.formatted)" : "A later date is a move; put the keyboard away for Move"
        } else {
            detail = "Type the amount."
        }
        return KeyboardStrip.Line(heading: row.occurrence.name, detail: detail, action: "Posted", canSave: canPost)
    }

    private func post() {
        guard let size, canPost else { return }
        if book.change("\(row.occurrence.name) posted", at: .timeline, to: book.ledger.posting(row.id, on: day, amount: size)) { close() }
    }

    private func skip() {
        if book.change("\(row.occurrence.name) skipped", at: .timeline, to: book.ledger.skipping(row.id)) { close() }
    }

    private func move() {
        guard let size, canMove else { return }
        let changed = size == Cents(abs(row.occurrence.amount.value)) ? nil : size
        if book.change("\(row.occurrence.name) moved to \(day.short)", at: .timeline, to: book.ledger.moving(row.id, to: day, amount: changed)) { close() }
    }

    private func restore() {
        let words = row.status == .posted ? "\(row.occurrence.name) not posted" : "\(row.occurrence.name) counted again"
        if book.change(words, at: .timeline, to: book.ledger.restoring(row.id)) { close() }
    }
}
