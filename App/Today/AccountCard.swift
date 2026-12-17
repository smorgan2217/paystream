import ForecastEngine
import SwiftUI

/// One account. Tapping the balance opens the check-in right here.
struct AccountCard: View {
    let account: Account
    let isOpen: Bool
    let open: (Bool) -> Void

    @Environment(TrialModel.self) private var trial
    @Environment(\.theme) private var theme
    @ScaledMetric(relativeTo: .largeTitle) private var balanceSize = 38

    var body: some View {
        Group {
            if isOpen {
                CheckInForm(account: account, draft: trial.draft(for: account.id)) { open(false) }
            } else if let forecast = trial.forecast(for: account.id) {
                summary(forecast)
            } else {
                Button("Check in to start \(account.name)") { open(true) }.buttonStyle(MainButtonStyle())
            }
        }
        .card()
    }

    private func summary(_ forecast: Forecast) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Flexible(spacing: 4) {
                Text(account.name).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text("Checked in \(daysAgo(forecast.daysSinceCheckIn))").font(.footnote).foregroundStyle(theme.secondary)
            }

            Button { open(true) } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Balance now (est.)").font(.footnote).foregroundStyle(theme.secondary)
                    Flexible(spacing: 4) {
                        Text(forecast.balanceNow.formatted)
                            .font(.system(size: balanceSize, weight: .bold))
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.5)
                            .foregroundStyle(theme.ink)
                        Spacer(minLength: 0)
                        Text("Check in").font(.subheadline.weight(.semibold)).foregroundStyle(theme.accent)
                    }
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(account.name), balance now, estimated, \(forecast.balanceNow.spoken)")
            .accessibilityHint("Opens a check-in")
            .accessibilityIdentifier("balance-\(account.id.rawValue)")

            Rectangle().fill(theme.line).frame(height: 1)

            Flexible(spacing: 16) {
                safeToSpend(forecast.safeToSpend)
                projectedLow(forecast.low(within: 30))
            }
        }
    }

    private func safeToSpend(_ safe: Forecast.SafeToSpend) -> some View {
        let when = safe.until.map { "until \($0.withDay)" } ?? "for 30 days"
        let words = if safe.amount.isNegative { "\(safe.amount.magnitude.brief) short \(when)" }
            else if let bill = safe.heldDownBy { "\(when), kept for \(bill.name)" }
            else { when }
        return Figure(title: "Safe to spend", amount: max(.zero, safe.amount), words: words, color: safe.amount.isNegative ? theme.bad : nil)
            .accessibilityIdentifier("safe-\(account.id.rawValue)")
    }

    private func projectedLow(_ low: Forecast.Low) -> some View {
        let under = low.underFloor > .zero
        return Figure(
            title: "Projected low", amount: low.balance,
            words: under ? "\(low.date.short), \(low.underFloor.brief) under floor" : low.date.withDay,
            color: under ? theme.bad : nil
        )
        .accessibilityIdentifier("low-\(account.id.rawValue)")
    }
}

/// A small heading, an amount and a line about it, read aloud as one.
private struct Figure: View {
    let title: String, amount: Cents, words: String
    /// Only for a balance under its floor.
    let color: Color?
    @Environment(\.theme) private var theme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.footnote).foregroundStyle(theme.secondary)
            Text(amount.formatted).font(.title3.weight(.semibold)).monospacedDigit().foregroundStyle(color ?? theme.ink)
            Text(words).font(.footnote).foregroundStyle(color ?? theme.secondary).fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title), \(amount.spoken), \(words)")
    }
}
