import ForecastEngine
import SwiftUI

/// The check-in, in place of the account's summary. Every figure comes from the engine's draft.
struct CheckInForm: View {
    let account: Account
    let close: () -> Void

    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @Environment(KeyboardStrip.self) private var strip
    @Environment(\.dynamicTypeSize) private var textSize
    @State private var draft: CheckInDraft
    @State private var balanceText = ""
    @State private var amountTexts: [OccurrenceID: String]
    @State private var saves = 0
    @FocusState private var focus: Box?
    @ScaledMetric(relativeTo: .largeTitle) private var balanceSize = 36

    private enum Box: Hashable { case balance, amount(OccurrenceID) }

    init(account: Account, draft: CheckInDraft, close: @escaping () -> Void) {
        self.account = account
        self.close = close
        _draft = State(initialValue: draft)
        _amountTexts = State(initialValue: Dictionary(uniqueKeysWithValues: draft.items.map { ($0.id, $0.amount?.plain ?? "") }))
    }

    var body: some View {
        let result = draft.result(id: UUID().uuidString)
        VStack(alignment: .leading, spacing: 16) {
            Flexible(spacing: 0) {
                Text(account.name).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Button("Cancel", action: close).foregroundStyle(theme.accent).frame(minHeight: 44)
            }

            balanceBox

            group(draft.items.contains { !$0.early && $0.occurrence.isMoneyIn } ? "Has this posted?" : "Has this come out?", early: false)
            group("Arrived early?", early: true)

            outcome(result)

            Button("Save check-in") { save(result) }
                .buttonStyle(MainButtonStyle())
                .disabled(result == nil || result?.needsAnswer == true)
                .accessibilityIdentifier("save-check-in")

            if book.failure?.place == .checkIn(account.id), let words = book.failure?.words {
                Text(words).font(.subheadline).foregroundStyle(theme.attention).accessibilityIdentifier("save-failed")
            }
        }
        .onAppear { focus = .balance }
        .onChange(of: stripLine(result), initial: true) { _, line in publish(line) }
        .onDisappear {
            strip.content = nil
            book.clearFailure(at: .checkIn(account.id))
        }
        .onChange(of: book.ledger) { follow() }
        .onChange(of: book.today) { follow() }
        .sensoryFeedback(.success, trigger: saves)
        .sensoryFeedback(.selection, trigger: draft.items.map(\.ticked))
    }

    private var balanceBox: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Available balance your bank shows").font(.subheadline).foregroundStyle(theme.secondary).accessibilityHidden(true)
            HStack(spacing: 2) {
                // A pasted amount may bring its own. What he typed is never rewritten: doing that while he types can lose a digit.
                if !balanceText.contains("$") { Text("$").accessibilityHidden(true) }
                TextField("", text: $balanceText, prompt: Text("0.00").foregroundStyle(theme.secondary))
                    .keyboardType(.decimalPad)
                    .focused($focus, equals: .balance)
                    .accessibilityLabel("Available balance your bank shows")
                    .accessibilityIdentifier("balance-box")
                    .onChange(of: balanceText) { draft.balance = Cents(parsing: balanceText) }
            }
            .font(.system(size: balanceSize, weight: .bold))
            .monospacedDigit()
            .padding(.horizontal, 16)
            .frame(minHeight: 64)
            .background(theme.field, in: .rect(cornerRadius: 16))
            .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(focus == .balance ? theme.accent : theme.edge, lineWidth: focus == .balance ? 2 : 1) }
            .contentShape(.rect)
            .onTapGesture { focus = .balance }
            if !balanceText.isEmpty, draft.balance == nil {
                Text("That isn’t an amount. Try 1234.56.").font(.footnote).foregroundStyle(theme.attention)
            }
        }
    }

    /// Items due by today, or the few due soon in case they came early.
    @ViewBuilder private func group(_ title: String, early: Bool) -> some View {
        if draft.items.contains(where: { $0.early == early }) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title).font(.headline).accessibilityAddTraits(.isHeader)
                ForEach($draft.items) { $item in
                    if item.early == early { row($item) }
                }
            }
        }
    }

    private func row(_ item: Binding<CheckInDraft.Item>) -> some View {
        let occurrence = item.wrappedValue.occurrence, ticked = item.wrappedValue.ticked
        return Flexible(spacing: 8) {
            Button { item.wrappedValue.ticked.toggle() } label: {
                HStack(spacing: 12) {
                    Image(systemName: ticked ? "checkmark.circle.fill" : "circle")
                        .font(.title2)
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(ticked ? theme.onGood : theme.edge, theme.good)
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(occurrence.name).foregroundStyle(theme.ink)
                        Text(status(item.wrappedValue)).font(.footnote).foregroundStyle(theme.secondary)
                    }
                    .multilineTextAlignment(.leading)
                    Spacer(minLength: 0)
                }
                .frame(minHeight: 56)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(occurrence.name), \(status(item.wrappedValue))")
            .accessibilityAddTraits(ticked ? .isSelected : [])
            .accessibilityHint(ticked ? "Marks it as not posted" : "Marks it as posted")
            .accessibilityIdentifier("tick-\(occurrence.id.schedule.rawValue)")

            TextField("Amount", text: amountText(item))
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.trailing)
                .monospacedDigit()
                .focused($focus, equals: .amount(occurrence.id))
                .padding(.horizontal, 12)
                .frame(width: textSize.isAccessibilitySize ? nil : 124)
                .frame(minHeight: 46)
                .background(theme.field, in: .rect(cornerRadius: 12))
                .overlay { RoundedRectangle(cornerRadius: 12).strokeBorder(edge(of: item.wrappedValue), lineWidth: 1) }
                .accessibilityLabel("Actual amount for \(occurrence.name)")
        }
    }

    private func edge(of item: CheckInDraft.Item) -> Color {
        if item.ticked, item.amount == nil { return theme.attention }
        return focus == .amount(item.id) ? theme.accent : theme.edge
    }

    private func amountText(_ item: Binding<CheckInDraft.Item>) -> Binding<String> {
        let id = item.wrappedValue.id
        return Binding {
            amountTexts[id] ?? ""
        } set: { text in
            guard text != amountTexts[id] else { return }
            amountTexts[id] = text
            // An amount here has no sign; the schedule knows which way the money goes.
            item.wrappedValue.amount = Cents(parsing: text).flatMap { $0.isNegative ? nil : $0 }
        }
    }

    private func status(_ item: CheckInDraft.Item) -> String {
        let occurrence = item.occurrence
        if item.ticked { return "Posted \(item.postsOn.short)" }
        if item.early { return "Due \(occurrence.expected.short)" }
        if occurrence.isMoneyIn, occurrence.expected < draft.today { return "Expected \(occurrence.expected.short). Not counted yet" }
        return "Assumed tomorrow"
    }

    @ViewBuilder private func outcome(_ result: CheckInDraft.Result?) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let result {
                if let spent = result.spent, spent.isNegative {
                    tooMuch(-spent)
                } else {
                    spending(result)
                    Rectangle().fill(theme.line).frame(height: 1)
                    let safe = result.forecast.safeToSpend.amount
                    line("Safe to spend will be", max(.zero, safe), bold: false)
                    if safe.isNegative {
                        Text("\(safe.magnitude.brief) short before the next paycheck").font(.subheadline).foregroundStyle(theme.bad)
                    }
                }
            } else {
                Text(draft.balance == nil ? "Type the balance to see what you’ve spent and what is safe to spend." : "Fix the amount outlined above to go on.")
                    .font(.subheadline).foregroundStyle(theme.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(theme.note, in: .rect(cornerRadius: 16))
    }

    @ViewBuilder private func spending(_ result: CheckInDraft.Result) -> some View {
        let spending = result.forecast.spending
        if let spent = result.spent, let last = book.ledger.checkIns(for: account.id).last {
            line(draft.extraIsMoneyIn && spent == .zero ? "Counted as money in" : "Spent since \(last.date.short)", draft.extraIsMoneyIn && spent == .zero ? result.ledger.checkIns.last?.otherMoneyIn ?? .zero : spent, bold: true)
        } else {
            Text("This is the starting point.").font(.headline)
        }
        if draft.extraIsMoneyIn {
            Button("It wasn’t a refund or deposit") { draft.extraIsMoneyIn = false }.buttonStyle(SmallButtonStyle())
        }
        if spending.allowance > .zero {
            Text(allowanceWords(spending)).font(.subheadline).foregroundStyle(theme.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func allowanceWords(_ spending: PeriodSpending) -> String {
        if spending.over > .zero { return "Over by \(spending.over.brief) through \(spending.period.end.short). No more is assumed until then." }
        guard let perDay = spending.leftPerDay else { return "\(spending.left.formatted) left over at the end of this pay period." }
        var words = "\(spending.left.formatted) left through \(spending.period.end.short), about \(perDay.formatted) a day."
        if spending.aheadOfPace > .zero { words += " \(spending.aheadOfPace.formatted) ahead of pace." }
        return words
    }

    /// More money than expected is never saved without a reason.
    private func tooMuch(_ extra: Cents) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            line("More than expected", extra, bold: true)
            Text("Is something ticked above not really posted yet? If so, untick it. Or was there a refund or deposit?")
                .font(.subheadline).foregroundStyle(theme.secondary).fixedSize(horizontal: false, vertical: true)
            Button("It was a refund or deposit") { draft.extraIsMoneyIn = true }.buttonStyle(SmallButtonStyle())
        }
    }

    private func line(_ words: String, _ amount: Cents, bold: Bool) -> some View {
        Flexible(spacing: 4) {
            Text(words).fontWeight(bold ? .semibold : .regular)
            Spacer(minLength: 0)
            Amount(cents: amount).fontWeight(.semibold)
        }
        .accessibilityElement(children: .combine)
    }

    /// What the strip on the keyboard shows. It shows only while the keyboard is up.
    private struct StripLine: Equatable {
        var keyboardUp: Bool, typingBalance: Bool, safe: Cents?, detail: String, canSave: Bool
    }

    private func stripLine(_ result: CheckInDraft.Result?) -> StripLine {
        var detail = "Type the balance to see it."
        if let result {
            if result.needsAnswer {
                detail = "More than expected. Answer above to save."
            } else if let spent = result.spent, let last = book.ledger.checkIns(for: account.id).last {
                detail = "Spent \(spent.formatted) since \(last.date.short)"
            } else {
                detail = "This is the starting point."
            }
        }
        return StripLine(keyboardUp: focus != nil, typingBalance: focus == .balance,
                         safe: result?.needsAnswer == false ? result?.forecast.safeToSpend.amount : nil,
                         detail: detail, canSave: result != nil && result?.needsAnswer == false)
    }

    private func publish(_ line: StripLine) {
        guard line.keyboardUp else { strip.content = nil; return }
        strip.content = KeyboardStrip.Content(
            safe: line.safe, detail: line.detail, canSave: line.canSave,
            save: { save(draft.result(id: UUID().uuidString)) },
            flipSign: line.typingBalance ? { flipSign() } : nil,
            hide: { focus = nil }
        )
    }

    private func flipSign() {
        let digits = balanceText.filter { $0 != "-" && $0 != "−" }
        balanceText = digits == balanceText ? "-" + digits : digits
    }

    /// Something else changed while the card was open. Boxes he has not typed in show the new figures.
    private func follow() {
        draft.follow(book.ledger, today: book.today)
        for item in draft.items where item.amount != nil && Cents(parsing: amountTexts[item.id] ?? "") != item.amount {
            amountTexts[item.id] = item.amount?.plain
        }
    }

    private func save(_ result: CheckInDraft.Result?) {
        guard let result, !result.needsAnswer else { return }
        guard book.change("\(account.name) checked in", at: .checkIn(account.id), to: result.ledger) else { return }
        focus = nil
        saves += 1
        close()
    }
}
