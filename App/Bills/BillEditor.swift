import ForecastEngine
import SwiftUI

/// Everything about a bill or a transfer, edited in place. A change counts from the next time it hasn't reached
/// an account; earlier times keep what they had (`Ledger.savingSchedule`).
struct BillEditor: View {
    let schedule: Schedule?
    /// The plain due date of its next time, or today for a new one.
    let firstDue: CivilDate
    let close: () -> Void
    @Environment(BookModel.self) private var book
    @Environment(\.theme) private var theme

    enum Unit: String, CaseIterable, Identifiable {
        case months = "Months", weeks = "Weeks", once = "Once"
        var id: String { rawValue }
    }

    enum AmountKind: String, CaseIterable, Identifiable {
        case fixed = "The same each time", last = "Like last time", average = "Average of recent ones"
        case lastYear = "Like this month last year", range = "Somewhere in a range", byMonth = "Different each month"
        var id: String { rawValue }
    }

    @State private var isTransfer = false
    @State private var name = ""
    @State private var kind = AmountKind.fixed
    @State private var amount = ""
    @State private var high = ""
    @State private var count = 3
    @State private var months = Array(repeating: "", count: 12)
    @State private var unit = Unit.months
    @State private var every = 1
    @State private var lastDay = false
    @State private var due = Date.now
    @State private var lag = 0
    @State private var rule = BusinessDayRule.none
    @State private var grace = 0
    @State private var automatic = true
    @State private var account: AccountID?
    @State private var toAccount: AccountID?
    @State private var askingToRemove = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if schedule == nil {
                Picker("Kind", selection: $isTransfer) {
                    Text("Bill").tag(false)
                    Text("Move between accounts").tag(true)
                }
                .pickerStyle(.segmented)
            }
            TextField("Name", text: $name, prompt: Text(isTransfer ? "What it’s for" : "Who you pay").foregroundStyle(theme.secondary))
                .font(.body.weight(.semibold))
                .padding(.horizontal, 12).frame(minHeight: 44)
                .background(theme.field, in: .rect(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(theme.edge))
                .accessibilityIdentifier("bill-name")

            amountSection
            Divider().overlay(theme.line)
            datesSection
            Divider().overlay(theme.line)
            accountsSection

            if let problem { Text(problem).font(.footnote).foregroundStyle(theme.attention) }
            if schedule != nil {
                Text("Changes count from the next time it hasn’t reached your account; earlier times stay as they were.")
                    .font(.footnote).foregroundStyle(theme.secondary)
            }
            HStack(spacing: 8) {
                Button("Done", action: save).buttonStyle(MainButtonStyle()).disabled(problem != nil).accessibilityIdentifier("editor-done")
                Button("Cancel", action: close).buttonStyle(SmallButtonStyle())
            }
            if let schedule { removal(schedule) }
        }
        .onAppear(perform: load)
        .keyboardStrip(stripLine, save: save)
    }

    /// What the strip on the keyboard shows while a box is being typed in.
    private var stripLine: KeyboardStrip.Line {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        let heading = trimmed.isEmpty ? (isTransfer ? "New move between accounts" : "New bill") : trimmed
        return KeyboardStrip.Line(heading: heading, detail: problem ?? "Next time: \(nextWords)", canSave: problem == nil)
    }

    // MARK: Sections

    @ViewBuilder private var amountSection: some View {
        Picker("Amount", selection: $kind) {
            ForEach(AmountKind.allCases) { Text($0.rawValue).tag($0) }
        }
        .accessibilityIdentifier("bill-amount-kind")
        switch kind {
        case .fixed:
            Money(label: "Amount", text: $amount, id: "bill-amount")
        case .last, .lastYear:
            Money(label: "Until there is one, about", text: $amount, id: "bill-amount")
        case .average:
            Stepper("The last \(count)", value: $count, in: 2...12)
            Money(label: "Until there are some, about", text: $amount, id: "bill-amount")
        case .range:
            Money(label: "At least", text: $amount, id: "bill-amount")
            Money(label: "At most", text: $high, id: "bill-high")
            Text("The forecast plans on the most for a bill, the least for money coming in.").font(.footnote).foregroundStyle(theme.secondary)
        case .byMonth:
            let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 3)
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(0..<12, id: \.self) { index in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(Self.monthShort[index]).font(.caption).foregroundStyle(theme.secondary)
                        TextField(Self.monthShort[index], text: $months[index], prompt: Text("0.00"))
                            .keyboardType(.decimalPad)
                            .padding(.horizontal, 8).frame(minHeight: 44)
                            .background(theme.field, in: .rect(cornerRadius: 10))
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Cents(parsing: months[index]) == nil ? theme.attention : theme.edge))
                    }
                }
            }
        }
    }

    @ViewBuilder private var datesSection: some View {
        Picker("Repeats", selection: $unit) {
            ForEach(Unit.allCases) { Text($0.rawValue).tag($0) }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("bill-often")
        if unit != .once {
            Stepper(everyWords, value: $every, in: 1...(unit == .months ? 24 : 12)).accessibilityIdentifier("bill-every")
        }
        DatePicker(unit == .once ? "Due" : "Next due", selection: $due, displayedComponents: .date)
        if unit == .months {
            Toggle("On the last day of the month", isOn: $lastDay).tint(theme.good)
        }
        Stepper(lag == 0 ? "Leaves the account the day it’s due" : "Leaves the account \(lag) day\(lag == 1 ? "" : "s") after it’s due",
                value: $lag, in: 0...31)
        Flexible(spacing: 4) {
            Text("On a weekend or holiday").foregroundStyle(theme.secondary)
            Spacer(minLength: 8)
            Picker("On a weekend or holiday", selection: $rule) {
                Text("Same day").tag(BusinessDayRule.none)
                Text("Day before").tag(BusinessDayRule.previous)
                Text("Day after").tag(BusinessDayRule.next)
            }
            .labelsHidden()
        }
        Text("Next time: \(nextWords)").font(.footnote).foregroundStyle(theme.secondary).accessibilityIdentifier("bill-next")
    }

    @ViewBuilder private var accountsSection: some View {
        if isTransfer {
            accountPicker("From", selection: $account)
            accountPicker("To", selection: $toAccount)
        } else {
            accountPicker("Comes out of", selection: $account)
            Picker("Paid by", selection: $automatic) {
                Text("Autopay").tag(true)
                Text("I pay it").tag(false)
            }
            .pickerStyle(.segmented)
            if !automatic {
                Stepper(grace == 0 ? "Late the day after it’s due" : "Late \(grace + 1) days after it’s due", value: $grace, in: 0...30)
            }
        }
    }

    private func accountPicker(_ label: String, selection: Binding<AccountID?>) -> some View {
        Flexible(spacing: 4) {
            Text(label).foregroundStyle(theme.secondary)
            Spacer(minLength: 8)
            Picker(label, selection: selection) {
                ForEach(book.ledger.accounts) { Text($0.name).tag(Optional($0.id)) }
            }
            .labelsHidden()
        }
    }

    @ViewBuilder private func removal(_ schedule: Schedule) -> some View {
        if askingToRemove {
            VStack(alignment: .leading, spacing: 8) {
                Text("Remove \(schedule.name) from its next time on? Its past stays in the forecast and on the calendar.")
                HStack {
                    Button("Remove", role: .destructive) { remove(schedule) }.buttonStyle(SmallButtonStyle()).accessibilityIdentifier("confirm-remove")
                    Button("Keep it") { askingToRemove = false }.buttonStyle(SmallButtonStyle())
                }
            }
        } else {
            Button(isTransfer ? "Remove this move" : "Remove bill", role: .destructive) { askingToRemove = true }
                .foregroundStyle(theme.bad).frame(minHeight: 44)
        }
    }

    // MARK: The form, as a schedule

    private static let monthShort = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    private var amountRule: AmountRule? {
        guard kind != .byMonth else {
            let values = months.compactMap { Cents(parsing: $0) }
            return values.count == 12 ? .byMonth(values) : nil
        }
        guard let first = Cents(parsing: amount) else { return nil }
        switch kind {
        case .fixed: return .fixed(first)
        case .last: return .last(estimate: first)
        case .average: return .average(of: count, estimate: first)
        case .lastYear: return .sameMonthLastYear(estimate: first)
        case .range: return Cents(parsing: high).map { .range(low: first, high: $0) }
        case .byMonth: return nil
        }
    }

    private var everyWords: String {
        switch (unit, every) {
        case (.months, 1): "Every month"
        case (.months, 12): "Every 12 months (yearly)"
        case (.weeks, 1): "Every week"
        default: "Every \(every) \(unit == .months ? "months" : "weeks")"
        }
    }

    private var repeats: Repeat {
        let date = CivilDate(due)
        if unit == .months {
            // Keep a 29th to 31st bill on its own day unless the day itself changed.
            if let schedule, case .months(let was, let on, _) = schedule.repeats, was == every, date.day == firstDue.day, !lastDay, on != .last {
                return .months(every: every, on: on, from: date)
            }
            return .months(every: every, on: lastDay ? .last : .day(date.day), from: date)
        }
        if unit == .weeks { return .weeks(every: every, from: date) }
        return .once(date)
    }

    private var form: Schedule? {
        guard let amountRule, let account else { return nil }
        let money: Schedule.Money
        if isTransfer {
            guard let toAccount, toAccount != account else { return nil }
            money = .transfer(from: account, to: toAccount)
        } else {
            money = .bill([Home(from: CivilDate(due), account: account)])
        }
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        return Schedule(
            id: schedule?.id ?? "new", name: trimmed, money: money, repeats: repeats, businessDays: rule, usualLag: lag,
            grace: automatic ? 0 : grace, amount: amountRule, automatic: isTransfer ? true : automatic, activeFrom: CivilDate(due)
        )
    }

    private var problem: String? {
        if name.trimmingCharacters(in: .whitespaces).isEmpty { return "Give it a name." }
        if amountRule == nil { return kind == .byMonth ? "Type an amount for each month." : "Type the amount." }
        if case .range(let low, let high) = amountRule, high < low { return "At most should be more than at least." }
        if isTransfer && (toAccount == nil || toAccount == account) { return "Choose two different accounts." }
        return nil
    }

    private var nextWords: String {
        guard let form else { return "fill in the amount and account to see" }
        let first = form.businessDays.apply(to: CivilDate(due) + lag)
        return first == CivilDate(due) ? first.withDay : "\(first.withDay), due \(CivilDate(due).withDay)"
    }

    private func load() {
        account = book.ledger.accounts.first?.id
        toAccount = book.ledger.accounts.dropFirst().first?.id
        due = firstDue.phoneDate
        guard let schedule else { return }
        name = schedule.name
        lag = schedule.usualLag
        rule = schedule.businessDays
        grace = schedule.grace
        automatic = schedule.automatic
        switch schedule.money {
        case .transfer(let from, let to):
            isTransfer = true; account = from; toAccount = to
        case .bill:
            account = schedule.splitAccounts(on: firstDue).first ?? account
        case .paycheck:
            break
        }
        switch schedule.repeats {
        case .months(let every, let on, _):
            unit = .months; self.every = every
            lastDay = on == .last
        case .weeks(let every, _):
            unit = .weeks; self.every = every
        case .once:
            unit = .once
        }
        switch schedule.amount {
        case .fixed(let cents): kind = .fixed; amount = cents.boxText
        case .last(let cents): kind = .last; amount = cents.boxText
        case .average(let n, let cents): kind = .average; count = n; amount = cents.boxText
        case .sameMonthLastYear(let cents): kind = .lastYear; amount = cents.boxText
        case .range(let low, let top): kind = .range; amount = low.boxText; high = top.boxText
        case .byMonth(let values): kind = .byMonth; months = values.count == 12 ? values.map(\.boxText) : months
        }
    }

    private func save() {
        guard let form, problem == nil else { return }
        let ledger = book.ledger.savingSchedule(schedule?.id, form, firstDue: CivilDate(due), today: book.today,
                                                newID: ScheduleID(rawValue: UUID().uuidString))
        if book.change("\(form.name) saved", at: .bills, to: ledger) { close() }
    }

    private func remove(_ schedule: Schedule) {
        if book.change("\(schedule.name) removed", at: .bills, to: book.ledger.stoppingSchedule(schedule.id, today: book.today)) { close() }
    }
}

/// A labeled amount box.
private struct Money: View {
    let label: String
    @Binding var text: String
    let id: String
    @Environment(\.theme) private var theme

    var body: some View {
        Flexible(spacing: 4) {
            Text(label).foregroundStyle(theme.secondary)
            Spacer(minLength: 8)
            HStack(spacing: 2) {
                Text("$").accessibilityHidden(true)
                TextField(label, text: $text, prompt: Text("0.00").foregroundStyle(theme.secondary))
                    .keyboardType(.decimalPad).multilineTextAlignment(.trailing).accessibilityIdentifier(id)
            }
            .padding(.horizontal, 12)
            .frame(minWidth: 140, minHeight: 44)
            .background(theme.field, in: .rect(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(text.isEmpty || Cents(parsing: text) != nil ? theme.edge : theme.attention))
        }
    }
}
