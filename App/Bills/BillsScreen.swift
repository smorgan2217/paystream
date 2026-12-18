import ForecastEngine
import SwiftUI

/// The Bills tab (Seth, 17 Dec 2026): "Coming up" by pay period, and a month calendar. Every row opens in place.
struct BillsScreen: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    enum Mode: String, CaseIterable { case comingUp = "Coming up", calendar = "Calendar" }

    @State private var view = Mode.comingUp
    /// The row open for editing: an item's id, or "new".
    @State private var open: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Picker("Show", selection: $view) {
                        ForEach(Mode.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.segmented)
                    .accessibilityIdentifier("bills-view")

                    if open == "new" {
                        BillEditor(schedule: nil, firstDue: book.today, close: close).card(padding: 16)
                    }
                    if book.failure?.place == .bills, let words = book.failure?.words {
                        Text(words).font(.subheadline).foregroundStyle(theme.attention).padding(.horizontal, 4)
                    }
                    if book.ledger.accounts.isEmpty {
                        Text("Add an account in Settings > Accounts and pay first.").foregroundStyle(theme.secondary)
                    } else if view == .comingUp {
                        ComingUp(open: $open)
                    } else {
                        BillCalendar(open: $open)
                    }
                }
                .padding(16)
                .frame(maxWidth: 680)
                .frame(maxWidth: .infinity)
            }
            .background(theme.background)
            .scrollDismissesKeyboard(.interactively)
            .keyboardStripHost()
            .navigationTitle("Bills")
            .toolbar {
                if !book.ledger.accounts.isEmpty {
                    Button("Add a bill", systemImage: "plus") { open = "new" }.accessibilityIdentifier("add-bill")
                }
            }
            .animation(.default, value: open)
            .onChange(of: view) { open = nil }
        }
        .safeAreaInset(edge: .bottom) { UndoBar() }
    }

    private func close() { open = nil }
}

/// The groups by pay period.
private struct ComingUp: View {
    @Binding var open: String?
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    var body: some View {
        ForEach(book.ledger.billGroups(today: book.today), id: \.kind) { group in
            if !group.items.isEmpty {
                VStack(alignment: .leading, spacing: 0) {
                    Flexible(spacing: 2) {
                        Text(title(group)).font(.headline).accessibilityAddTraits(.isHeader)
                        Spacer(minLength: 8)
                        Text(range(group)).font(.footnote).foregroundStyle(theme.secondary)
                    }
                    if group.kind != .later {
                        Text(totals(group)).font(.subheadline).foregroundStyle(theme.secondary).padding(.top, 2)
                            .accessibilityIdentifier("totals-\(group.kind)")
                    }
                    ForEach(group.items) { item in
                        Divider().overlay(theme.line).padding(.top, 8)
                        BillRow(item: item, showsDate: true, open: $open)
                    }
                }
                .card(padding: 16)
            }
        }
    }

    private func title(_ group: BillGroup) -> String {
        switch group.kind {
        case .thisPeriod: "This pay period"
        case .nextPeriod: "Next pay period"
        case .later: "Later"
        }
    }

    private func range(_ group: BillGroup) -> String {
        switch group.kind {
        case .thisPeriod: "to \(group.end.withDay)"
        case .nextPeriod: "\(group.start.short) to \(group.end.short)"
        case .later: "the next time of everything else"
        }
    }

    private func totals(_ group: BillGroup) -> String {
        var words = "\(group.moneyOut.formatted) out"
        if group.moneyIn != .zero { words += " · \(group.moneyIn.formatted) in" }
        return words
    }
}

/// One time a bill or paycheck falls due. Tapping it opens the editor right here.
struct BillRow: View {
    let item: BillItem
    let showsDate: Bool
    @Binding var open: String?
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button { open = open == item.id ? nil : item.id } label: {
                HStack(spacing: 12) {
                    if showsDate {
                        VStack(spacing: 0) {
                            Text(weekday).font(.caption2.weight(.semibold)).foregroundStyle(theme.secondary)
                            Text("\(item.date.day)").font(.title3.weight(.semibold))
                        }
                        .frame(minWidth: 36)
                        .accessibilityHidden(true)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(item.name).foregroundStyle(theme.ink)
                            if !item.automatic && item.direction == .moneyOut && !item.posted {
                                Text(item.paid ? "Paid" : "You pay").font(.caption.weight(.semibold))
                                    .foregroundStyle(item.paid ? theme.good : theme.attention)
                            }
                        }
                        Text(detail).font(.footnote).foregroundStyle(theme.secondary)
                    }
                    Spacer(minLength: 0)
                    Text(amount).font(.body.weight(.semibold))
                        .foregroundStyle(item.direction == .moneyIn ? theme.good : theme.ink)
                }
                .frame(minHeight: 44)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(item.name), \(item.date.withDay), \(amount), \(detail)")
            .accessibilityHint(open == item.id ? "Closes the editor" : "Opens it here to change")
            .accessibilityIdentifier("bill-\(item.name)")

            if open == item.id {
                if !item.automatic, item.direction == .moneyOut, !item.posted, let occurrence = occurrence {
                    Button(item.paid ? "Not paid" : "Mark paid") { book.markPaid(occurrence, !item.paid, at: .bills) }
                        .buttonStyle(SmallButtonStyle())
                }
                if item.direction == .moneyIn {
                    NavigationLink("Change it in Accounts and pay") { AccountsScreen() }
                        .buttonStyle(SmallButtonStyle())
                } else if let schedule = book.ledger.schedules.first(where: { $0.id == item.schedule }) {
                    let due = book.ledger.nextUnseenPayday(of: schedule.id, today: book.today)?.due ?? item.due
                    BillEditor(schedule: schedule, firstDue: due) { open = nil }
                        .padding(14)
                        .background(theme.note, in: .rect(cornerRadius: 16))
                }
            }
        }
    }

    private var weekday: String { ["SUN", "MON", "TUE", "WED", "THU", "FRI", "SAT"][item.date.weekday.rawValue] }

    private var amount: String {
        switch item.direction {
        case .moneyIn: "+" + item.amount.formatted
        case .moneyOut, .transfer: (item.estimated ? "about " : "") + item.amount.formatted
        }
    }

    private var detail: String {
        let names = item.accounts.compactMap { id in book.ledger.accounts.first { $0.id == id }?.name }
        var parts: [String] = []
        switch item.direction {
        case .transfer: parts.append(names.joined(separator: " to "))
        case .moneyIn: parts.append(names.joined(separator: " and "))
        case .moneyOut: parts.append(names.first ?? "")
        }
        if item.posted { parts.append("Posted") }
        else if item.skipped { parts.append("Skipped") }
        else if item.due != item.date, item.direction == .moneyOut { parts.append("Due \(item.due.short)") }
        if item.estimated && !item.posted { parts.append("Estimate") }
        return parts.joined(separator: " · ")
    }

    /// The bill's occurrence in its account, to mark paid.
    private var occurrence: Occurrence? {
        guard let account = item.accounts.first else { return nil }
        return book.forecast(for: account)?.days.flatMap(\.occurrences).first { $0.id.schedule == item.schedule && $0.id.due == item.due }
            ?? book.forecast(for: account)?.unconfirmed.first { $0.id.schedule == item.schedule && $0.id.due == item.due }
    }
}

/// A month at a glance; tap a day to see what falls on it.
private struct BillCalendar: View {
    @Binding var open: String?
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @State private var year = 0
    @State private var month = 0
    @State private var picked: CivilDate?

    private static let monthNames = ["January", "February", "March", "April", "May", "June", "July", "August",
                                     "September", "October", "November", "December"]

    var body: some View {
        let shown = book.ledger.billMonth(year: year == 0 ? book.today.year : year, month: month == 0 ? book.today.month : month, today: book.today)
        let day = picked ?? book.today
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(Self.monthNames[shown.first.month - 1]) \(String(shown.first.year))").font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                Button("Last month", systemImage: "chevron.left") { step(-1, from: shown.first) }.labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44)
                Button("Next month", systemImage: "chevron.right") { step(1, from: shown.first) }.labelStyle(.iconOnly).frame(minWidth: 44, minHeight: 44)
            }
            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
            LazyVGrid(columns: columns, spacing: 4) {
                // Each kind of cell has its own ids: the grid drops cells whose ids repeat.
                ForEach(Array(["S", "M", "T", "W", "T", "F", "S"].enumerated()).map { ("letter-\($0.offset)", $0.element) }, id: \.0) { _, letter in
                    Text(letter).font(.caption.weight(.semibold)).foregroundStyle(theme.secondary).accessibilityHidden(true)
                }
                ForEach((0..<shown.first.weekday.rawValue).map { "blank-\($0)" }, id: \.self) { _ in Color.clear.frame(height: 44) }
                ForEach((0...(shown.last - shown.first)).map { (id: "day-\($0)", date: shown.first + $0) }, id: \.id) { cell in
                    let date = cell.date
                    dayButton(date, items: shown.days[date] ?? [], picked: day)
                }
            }
            HStack(spacing: 14) {
                legend(theme.secondary, "Autopay")
                legend(theme.attention, "You pay it")
                legend(theme.good, "Money in")
            }
            .font(.footnote).foregroundStyle(theme.secondary)
            Divider().overlay(theme.line)
            Flexible(spacing: 4) {
                Text("This month").foregroundStyle(theme.secondary)
                Spacer(minLength: 8)
                Text("+\(shown.moneyIn.formatted) in · \(shown.moneyOut.formatted) out").font(.subheadline.weight(.semibold))
            }
            .accessibilityElement(children: .combine)
        }
        .card(padding: 14)

        let items = book.ledger.billItems(in: day...day, today: book.today).filter { !$0.skipped }
        VStack(alignment: .leading, spacing: 0) {
            Text(day.withDay).font(.headline).accessibilityAddTraits(.isHeader)
            if items.isEmpty {
                Text("Nothing on this day.").foregroundStyle(theme.secondary).padding(.top, 8)
            }
            ForEach(items) { item in
                Divider().overlay(theme.line).padding(.top, 8)
                BillRow(item: item, showsDate: false, open: $open)
            }
        }
        .card(padding: 16)
    }

    private func dayButton(_ date: CivilDate, items: [BillItem], picked: CivilDate) -> some View {
        let isPicked = date == picked
        return Button { self.picked = date; open = nil } label: {
            VStack(spacing: 3) {
                Text("\(date.day)").font(.body.weight(items.isEmpty ? .regular : .semibold))
                HStack(spacing: 2) {
                    ForEach(Array(dots(items).enumerated()), id: \.offset) { _, color in
                        Circle().fill(isPicked ? theme.onAccent : color).frame(width: 6, height: 6)
                    }
                }
                .frame(height: 6)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .foregroundStyle(isPicked ? theme.onAccent : (items.isEmpty ? theme.secondary : theme.ink))
            .background(isPicked ? theme.accent : .clear, in: .rect(cornerRadius: 12))
            .overlay { if date == book.today && !isPicked { RoundedRectangle(cornerRadius: 12).stroke(theme.accent, lineWidth: 1.5) } }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(date.withDay), \(items.isEmpty ? "nothing" : items.map(\.name).formatted(.list(type: .and)))")
        .accessibilityAddTraits(isPicked ? .isSelected : [])
        .accessibilityIdentifier("day-\(date.month)-\(date.day)")
    }

    private func dots(_ items: [BillItem]) -> [Color] {
        var colors: [Color] = []
        if items.contains(where: { $0.direction != .moneyIn && $0.automatic }) { colors.append(theme.secondary) }
        if items.contains(where: { $0.direction == .moneyOut && !$0.automatic }) { colors.append(theme.attention) }
        if items.contains(where: { $0.direction == .moneyIn }) { colors.append(theme.good) }
        return colors
    }

    private func legend(_ color: Color, _ words: String) -> some View {
        HStack(spacing: 5) { Circle().fill(color).frame(width: 6, height: 6); Text(words) }
    }

    private func step(_ by: Int, from first: CivilDate) {
        let index = first.year * 12 + first.month - 1 + by
        year = index / 12
        month = index % 12 + 1
        picked = CivilDate(clamping: year, month, 1)
        open = nil
    }
}
