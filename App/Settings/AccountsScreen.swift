import ForecastEngine
import SwiftUI

/// Settings > Accounts and pay (Seth's pick A, 17 Dec 2026): a settings list whose rows open their editor in place.
struct AccountsScreen: View {
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    enum Open: Hashable {
        case account(AccountID), newAccount, paycheck(ScheduleID), newPaycheck, period
    }

    @State private var open: Open?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                heading("Accounts")
                VStack(spacing: 0) {
                    ForEach(book.ledger.accounts) { account in
                        if open == .account(account.id) {
                            AccountEditor(account: account, close: close)
                        } else {
                            row(account.name, detail: words(for: account), id: "account-\(account.name)") { open = .account(account.id) }
                        }
                        Divider().overlay(theme.line)
                    }
                    if open == .newAccount {
                        AccountEditor(account: nil, close: close)
                    } else {
                        addRow("Add account") { open = .newAccount }
                    }
                }
                .card(padding: 16)

                heading("Pay")
                VStack(spacing: 0) {
                    ForEach(book.ledger.currentPaychecks(today: book.today)) { paycheck in
                        if open == .paycheck(paycheck.id) {
                            PaycheckEditor(paycheck: paycheck, close: close)
                        } else {
                            row(paycheck.name, detail: words(for: paycheck), id: "paycheck-\(paycheck.name)") { open = .paycheck(paycheck.id) }
                        }
                        Divider().overlay(theme.line)
                    }
                    if open == .newPaycheck {
                        PaycheckEditor(paycheck: nil, close: close)
                    } else if !book.ledger.accounts.isEmpty {
                        addRow("Add a paycheck") { open = .newPaycheck }
                        Divider().overlay(theme.line)
                    }
                    if open == .period {
                        PeriodEditor(close: close)
                    } else {
                        row("Pay period", detail: periodWords, id: "pay-period") { open = .period }
                    }
                }
                .card(padding: 16)

                if book.failure?.place == .setup, let words = book.failure?.words {
                    Text(words).font(.subheadline).foregroundStyle(theme.attention).padding(.horizontal, 4)
                }

                let paydays = book.ledger.paydays(from: book.today, count: 4)
                if !paydays.isEmpty {
                    heading("Next paydays")
                    VStack(spacing: 0) {
                        ForEach(paydays, id: \.self) { payday in
                            Flexible(spacing: 2) {
                                Text(payday.date.withDay).font(.body.weight(.semibold))
                                Spacer(minLength: 8)
                                if let moved = payday.movedFrom {
                                    Text("Moved from \(moved.withDay)" + (payday.holiday.map { ", \($0)" } ?? ", a weekend"))
                                        .font(.footnote).foregroundStyle(theme.secondary)
                                }
                            }
                            .padding(.vertical, 10)
                            .accessibilityElement(children: .combine)
                            .accessibilityIdentifier("payday")
                        }
                    }
                    .card(padding: 16)
                }
            }
            .padding(16)
            .frame(maxWidth: 620)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
        .keyboardStripHost()
        .background(theme.background)
        .navigationTitle("Accounts and pay")
        .animation(.default, value: open)
        .onDisappear { book.clearFailure(at: .setup) }
    }

    private func close() { open = nil }

    private func heading(_ text: String) -> some View {
        Text(text).font(.headline).accessibilityAddTraits(.isHeader).padding(.horizontal, 4).padding(.top, 4)
    }

    private func row(_ title: String, detail: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).foregroundStyle(theme.ink)
                    Text(detail).font(.footnote).foregroundStyle(theme.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.footnote.weight(.semibold)).foregroundStyle(theme.secondary)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 10)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens it here to change")
        .accessibilityIdentifier(id)
    }

    private func addRow(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: "plus").font(.body.weight(.semibold)).foregroundStyle(theme.accent)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func words(for account: Account) -> String {
        let period = book.ledger.payPeriod.holding(book.today)
        let allowance = account.allowance(in: period)
        return "Keep at least \(account.floor.formatted) · "
            + (allowance == .zero ? "No everyday spending" : "Everyday spending \(allowance.formatted) a pay period")
    }

    private func words(for paycheck: Schedule) -> String {
        var parts = [PaycheckEditor.Often(paycheck.repeats).words]
        if case .fixed(let amount) = paycheck.amount { parts.insert(amount.formatted, at: 0) }
        if let split = paycheck.split(on: book.today + 1000), split.parts.count > 1 {
            let fixed = split.parts.compactMap { part in part.amount.map { "\($0.formatted) to \(name(of: part.account))" } }
            parts.append(fixed.joined(separator: ", ") + ", the rest to " + (split.parts.first { $0.amount == nil }.map { name(of: $0.account) } ?? ""))
        } else if let only = paycheck.split(on: book.today + 1000)?.parts.first {
            parts.append("all to \(name(of: only.account))")
        }
        return parts.joined(separator: " · ")
    }

    private var periodWords: String {
        let period = book.ledger.payPeriod
        return "Starts on \(CivilDate.weekdayNames[period.start.weekday.rawValue]), " + (period.days == 7 ? "one week long" : "two weeks long")
    }

    private func name(of id: AccountID) -> String { book.ledger.accounts.first { $0.id == id }?.name ?? "an account" }
}

// MARK: - Editors

/// The Done and Cancel row every editor ends with.
private struct EditorButtons: View {
    let canSave: Bool
    let save: () -> Void
    let cancel: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button("Done", action: save).buttonStyle(MainButtonStyle()).disabled(!canSave).accessibilityIdentifier("editor-done")
            Button("Cancel", action: cancel).buttonStyle(SmallButtonStyle())
        }
        .padding(.top, 8)
    }
}

/// A labeled amount box. Text that isn't an amount is outlined.
private struct MoneyBox: View {
    let label: String
    @Binding var text: String
    var id: String
    @Environment(\.theme) private var theme

    var body: some View {
        Flexible(spacing: 4) {
            Text(label).foregroundStyle(theme.secondary)
            Spacer(minLength: 8)
            HStack(spacing: 2) {
                Text("$").accessibilityHidden(true)
                TextField(label, text: $text, prompt: Text("0.00").foregroundStyle(theme.secondary))
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .accessibilityIdentifier(id)
            }
            .padding(.horizontal, 12)
            .frame(minWidth: 140, minHeight: 44)
            .background(theme.field, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(isAmount ? theme.edge : theme.attention, lineWidth: isAmount ? 1 : 2))
        }
    }

    var isAmount: Bool { text.isEmpty || Cents(parsing: text) != nil }
}

struct AccountEditor: View {
    let account: Account?
    let close: () -> Void
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @State private var name = ""
    @State private var floor = ""
    @State private var spends = false
    @State private var allowance = ""
    @State private var askingToRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Name", text: $name, prompt: Text("Account name").foregroundStyle(theme.secondary))
                .font(.body.weight(.semibold))
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(theme.field, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.edge))
                .accessibilityIdentifier("account-name")
            MoneyBox(label: "Keep at least", text: $floor, id: "account-floor")
            Toggle("Everyday spending", isOn: $spends).tint(theme.good).accessibilityIdentifier("account-spends")
            if spends {
                MoneyBox(label: "Each pay period", text: $allowance, id: "account-allowance")
                Text("Groceries, gas and the like, spent a little at a time. A change counts from this pay period on.")
                    .font(.footnote).foregroundStyle(theme.secondary)
            }
            EditorButtons(canSave: canSave, save: save, cancel: close)
            if let account { removal(account) }
        }
        .padding(.vertical, 12)
        .onAppear(perform: load)
        .keyboardStrip(stripLine, save: { if canSave { save() } })
    }

    /// What the strip on the keyboard shows while a box is being typed in.
    private var stripLine: KeyboardStrip.Line {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let detail: String
        if trimmed.isEmpty {
            detail = "Give it a name."
        } else if let floorCents, !spends || Cents(parsing: allowance) != nil {
            detail = "Keep at least \(floorCents.formatted)" + (spends ? ", everyday spending \(Cents(parsing: allowance)?.formatted ?? "")" : "")
        } else {
            detail = "Type the amount."
        }
        return KeyboardStrip.Line(heading: trimmed.isEmpty ? "New account" : trimmed, detail: detail, canSave: canSave)
    }

    @ViewBuilder private func removal(_ account: Account) -> some View {
        let uses = book.ledger.uses(of: account.id, today: book.today)
        if askingToRemove {
            VStack(alignment: .leading, spacing: 8) {
                Text("Remove \(account.name), with its check-ins? This can’t be undone.")
                HStack {
                    Button("Remove", role: .destructive) { remove(account) }.buttonStyle(SmallButtonStyle()).accessibilityIdentifier("confirm-remove")
                    Button("Keep it") { askingToRemove = false }.buttonStyle(SmallButtonStyle())
                }
            }
        } else if uses.isEmpty {
            Button("Remove account", role: .destructive) { askingToRemove = true }
                .foregroundStyle(theme.bad).frame(minHeight: 44)
        } else {
            Text("To remove it, first change what uses it: \(uses.formatted(.list(type: .and))).")
                .font(.footnote).foregroundStyle(theme.secondary)
        }
    }

    private var canSave: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty && floorCents != nil
            && (!spends || Cents(parsing: allowance) != nil)
    }

    /// Left empty, the floor is zero.
    private var floorCents: Cents? { floor.trimmingCharacters(in: .whitespaces).isEmpty ? .zero : Cents(parsing: floor) }

    private func load() {
        guard let account else { return }
        name = account.name
        floor = account.floor.boxText
        let current = account.allowance(in: book.ledger.payPeriod.holding(book.today))
        spends = current != .zero
        allowance = spends ? current.boxText : ""
    }

    private func save() {
        guard let floorCents else { return }
        let period = book.ledger.payPeriod.holding(book.today)
        let amount = spends ? (Cents(parsing: allowance) ?? .zero) : .zero
        var ledger = book.ledger
        var edited = account ?? Account(id: AccountID(rawValue: UUID().uuidString), name: "")
        edited.name = name.trimmingCharacters(in: .whitespaces)
        edited.floor = floorCents
        edited = edited.settingAllowance(amount, period: period)
        if let index = ledger.accounts.firstIndex(where: { $0.id == edited.id }) {
            ledger.accounts[index] = edited
        } else {
            ledger.accounts.append(edited)
        }
        if book.change("\(edited.name) saved", at: .setup, to: ledger) { close() }
    }

    private func remove(_ account: Account) {
        guard let ledger = book.ledger.removing(account.id, today: book.today) else { return }
        if book.change("\(account.name) removed", at: .setup, to: ledger) { close() }
    }
}

struct PaycheckEditor: View {
    let paycheck: Schedule?
    let close: () -> Void
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    enum Often: String, CaseIterable, Identifiable {
        case weekly, everyOtherWeek, monthly
        var id: String { rawValue }
        var label: String {
            switch self { case .weekly: "Every week"; case .everyOtherWeek: "Every other week"; case .monthly: "Monthly" }
        }

        init(_ repeats: Repeat) {
            switch repeats {
            case .weeks(let every, _): self = every == 1 ? .weekly : .everyOtherWeek
            default: self = .monthly
            }
        }

        var words: String {
            switch self { case .weekly: "every week"; case .everyOtherWeek: "every other week"; case .monthly: "monthly" }
        }

        func repeats(from date: CivilDate) -> Repeat {
            switch self {
            case .weekly: .weeks(every: 1, from: date)
            case .everyOtherWeek: .weeks(every: 2, from: date)
            case .monthly: .months(every: 1, on: date.day == 31 ? .last : .day(date.day), from: date)
            }
        }
    }

    struct Share: Identifiable {
        enum Kind: String, CaseIterable { case nothing = "Nothing", fixed = "Fixed", rest = "The rest" }
        let id: AccountID
        var kind: Kind
        var amount: String
    }

    @State private var name = "Paycheck"
    @State private var amount = ""
    @State private var often = Often.everyOtherWeek
    @State private var next = Date.now
    @State private var rule = BusinessDayRule.previous
    @State private var shares: [Share] = []
    @State private var askingToStop = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextField("Name", text: $name)
                .font(.body.weight(.semibold))
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(theme.field, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.edge))
            MoneyBox(label: "Take-home pay", text: $amount, id: "paycheck-amount")
            Picker("How often", selection: $often) {
                ForEach(Often.allCases) { Text($0.label).tag($0) }
            }
            .pickerStyle(.segmented)
            DatePicker("Next payday", selection: $next, displayedComponents: .date)
            if arrives != CivilDate(next) {
                Text("Arrives \(arrives.withDay)" + (holiday.map { ", because of \($0)" } ?? ", because of the weekend"))
                    .font(.footnote).foregroundStyle(theme.secondary)
            }
            Flexible(spacing: 4) {
                Text("On a weekend or holiday").foregroundStyle(theme.secondary)
                Spacer(minLength: 8)
                Picker("On a weekend or holiday", selection: $rule) {
                    Text("Day before").tag(BusinessDayRule.previous)
                    Text("Day after").tag(BusinessDayRule.next)
                    Text("Same day").tag(BusinessDayRule.none)
                }
                .labelsHidden()
            }

            Text("Where it goes").font(.subheadline.weight(.semibold)).padding(.top, 4)
            ForEach($shares) { $share in
                VStack(alignment: .leading, spacing: 6) {
                    Flexible(spacing: 4) {
                        Text(accountName(share.id))
                        Spacer(minLength: 8)
                        Picker(accountName(share.id), selection: $share.kind) {
                            ForEach(Share.Kind.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                        }
                        .labelsHidden()
                    }
                    if share.kind == .fixed {
                        MoneyBox(label: "Each payday", text: $share.amount, id: "share-\(accountName(share.id))")
                    }
                }
            }
            if let problem {
                Text(problem).font(.footnote).foregroundStyle(theme.attention)
            } else if paycheck != nil {
                Text("A new split counts from the next payday; earlier paydays keep theirs.").font(.footnote).foregroundStyle(theme.secondary)
            }

            EditorButtons(canSave: problem == nil && Cents(parsing: amount) != nil, save: save, cancel: close)
            if paycheck != nil { stopping }
        }
        .padding(.vertical, 12)
        .onAppear(perform: load)
        .keyboardStrip(stripLine, save: save)
    }

    /// What the strip on the keyboard shows while a box is being typed in.
    private var stripLine: KeyboardStrip.Line {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let pay = Cents(parsing: amount)
        let detail = problem ?? pay.map { "\($0.formatted) \(often.words), next \(arrives.withDay)" } ?? "Type the take-home pay."
        return KeyboardStrip.Line(heading: trimmed.isEmpty ? "Paycheck" : trimmed, detail: detail, canSave: problem == nil && pay != nil)
    }

    @ViewBuilder private var stopping: some View {
        if askingToStop {
            VStack(alignment: .leading, spacing: 8) {
                Text("Stop this paycheck from \(stopDay.withDay) on? Paydays before then stay in the forecast.")
                HStack {
                    Button("Stop it", role: .destructive, action: stop).buttonStyle(SmallButtonStyle())
                    Button("Keep it") { askingToStop = false }.buttonStyle(SmallButtonStyle())
                }
            }
        } else {
            Button("Stop this paycheck", role: .destructive) { askingToStop = true }
                .foregroundStyle(theme.bad).frame(minHeight: 44)
        }
    }

    private var parts: [DepositSplit.Part] {
        shares.compactMap { share in
            switch share.kind {
            case .nothing: nil
            case .rest: DepositSplit.Part(share.id, nil)
            case .fixed: DepositSplit.Part(share.id, Cents(parsing: share.amount) ?? Cents(-1))
            }
        }
    }

    private var problem: String? {
        if shares.contains(where: { $0.kind == .fixed && Cents(parsing: $0.amount) == nil }) { return "Type an amount for each fixed share." }
        return DepositSplit.problem(with: parts, paycheck: Cents(parsing: amount))
    }

    private func accountName(_ id: AccountID) -> String { book.ledger.accounts.first { $0.id == id }?.name ?? "" }

    /// The next payday no account has seen yet, for an existing paycheck. Changes count from it.
    private var upcoming: (due: CivilDate, expected: CivilDate)? {
        paycheck.flatMap { book.ledger.nextUnseenPayday(of: $0.id, today: book.today) }
    }

    private var arrives: CivilDate { rule.apply(to: CivilDate(next)) }
    private var holiday: String? {
        let due = CivilDate(next)
        return (0...abs(due - arrives)).lazy.compactMap { BankCalendar.holiday(on: min(due, arrives) + $0) }.first
    }

    private var stopDay: CivilDate { upcoming?.expected ?? book.today }

    /// How often, keeping a monthly paycheck's own day (the 31st stays the last day) unless the day itself changed.
    private var repeats: Repeat {
        let date = CivilDate(next)
        if let paycheck, Often(paycheck.repeats) == often, case .months(_, let on, _) = paycheck.repeats, date.day == upcoming?.due.day {
            return .months(every: 1, on: on, from: date)
        }
        if let paycheck, Often(paycheck.repeats) == often, case .weeks(let every, _) = paycheck.repeats,
           (date - (upcoming?.due ?? date)) % (7 * max(every, 1)) == 0 {
            return paycheck.repeats
        }
        return often.repeats(from: date)
    }

    private func load() {
        let accounts = book.ledger.accounts
        guard let paycheck else {
            // Next Friday, and all of it to the first account, to start from.
            let today = book.today
            next = (today + ((CivilDate.Weekday.friday.rawValue - today.weekday.rawValue + 7) % 7)).phoneDate
            shares = accounts.enumerated().map { Share(id: $1.id, kind: $0 == 0 ? .rest : .nothing, amount: "") }
            return
        }
        name = paycheck.name
        if case .fixed(let cents) = paycheck.amount { amount = cents.boxText }
        often = Often(paycheck.repeats)
        rule = paycheck.businessDays
        if let due = upcoming?.due { next = due.phoneDate }
        let split = paycheck.split(on: upcoming?.due ?? book.today)
        shares = accounts.map { account in
            let part = split?.parts.first { $0.account == account.id }
            return Share(id: account.id, kind: part == nil ? .nothing : (part?.amount == nil ? .rest : .fixed), amount: part?.amount?.boxText ?? "")
        }
    }

    private func save() {
        guard let pay = Cents(parsing: amount), problem == nil else { return }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let title = trimmed.isEmpty ? "Paycheck" : trimmed
        let plan = PaycheckPlan(name: title, amount: pay, repeats: repeats, businessDays: rule, parts: parts)
        let ledger = book.ledger.savingPaycheck(paycheck?.id, plan, firstDue: CivilDate(next), today: book.today,
                                                newID: ScheduleID(rawValue: UUID().uuidString))
        if book.change("\(title) saved", at: .setup, to: ledger) { close() }
    }

    private func stop() {
        guard let paycheck else { return }
        if book.change("\(paycheck.name) stopped", at: .setup, to: book.ledger.stoppingPaycheck(paycheck.id, today: book.today)) { close() }
    }
}

struct PeriodEditor: View {
    let close: () -> Void
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme
    @State private var weekday = CivilDate.Weekday.saturday
    @State private var days = 14

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Starts on", selection: $weekday) {
                ForEach(0..<7, id: \.self) { index in
                    Text(CivilDate.weekdayNames[index]).tag(CivilDate.Weekday(rawValue: index)!)
                }
            }
            Picker("Length", selection: $days) {
                Text("One week").tag(7)
                Text("Two weeks").tag(14)
            }
            .pickerStyle(.segmented)
            Text("Everyday spending is counted per pay period. This one runs \(range).")
                .font(.footnote).foregroundStyle(theme.secondary)
            EditorButtons(canSave: true, save: save, cancel: close)
        }
        .padding(.vertical, 12)
        .onAppear {
            weekday = book.ledger.payPeriod.start.weekday
            days = book.ledger.payPeriod.days == 7 ? 7 : 14
        }
    }

    private var range: String {
        let period = book.ledger.settingPayPeriod(startingOn: weekday, days: days, today: book.today).payPeriod
        return "\(period.start.withDay) to \(period.end.withDay)"
    }

    private func save() {
        if book.change("Pay period saved", at: .setup, to: book.ledger.settingPayPeriod(startingOn: weekday, days: days, today: book.today)) { close() }
    }
}
