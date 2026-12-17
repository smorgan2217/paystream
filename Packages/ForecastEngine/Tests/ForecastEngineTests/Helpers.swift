@testable import ForecastEngine

func on(_ year: Int, _ month: Int, _ day: Int) -> CivilDate {
    guard let date = CivilDate(year, month, day) else { fatalError("Not a date: \(year)-\(month)-\(day)") }
    return date
}

func usd(_ text: String) -> Cents {
    guard let cents = Cents(parsing: text) else { fatalError("Not an amount: \(text)") }
    return cents
}

let main: AccountID = "main"

/// One account, Saturday to Friday periods from 7 March 2026, $280 a period.
func ledger(_ schedules: [Schedule] = [], balance: String = "1000", on date: CivilDate = on(2026, 3, 6), allowance: String = "280", floor: String = "0") -> Ledger {
    Ledger(
        accounts: [Account(id: main, name: "Main", floor: usd(floor), allowances: [Allowance(from: on(2026, 1, 1), amount: usd(allowance))])],
        schedules: schedules,
        checkIns: [CheckIn(id: "first", account: main, date: date, balance: usd(balance))],
        payPeriod: PayPeriod(start: on(2026, 3, 7), days: 14)
    )
}

func bill(_ amount: String, once date: CivilDate, automatic: Bool = true) -> Schedule {
    bill("bill", amount, once: date, automatic: automatic)
}

func bill(_ id: ScheduleID, _ amount: String, once date: CivilDate, automatic: Bool = true) -> Schedule {
    Schedule(id: id, name: id.rawValue, money: .bill([Home(from: on(2026, 1, 1), account: main)]), repeats: .once(date),
             amount: .fixed(usd(amount)), automatic: automatic, activeFrom: on(2026, 1, 1))
}

func pay(_ amount: String, _ repeats: Repeat, automatic: Bool = true) -> Schedule {
    Schedule(id: "pay", name: "Pay", money: .paycheck([DepositSplit(from: on(2026, 1, 1), parts: [.init(main, nil)])]),
             repeats: repeats, businessDays: .previous, amount: .fixed(usd(amount)), automatic: automatic, activeFrom: on(2026, 1, 1))
}

func key(_ schedule: ScheduleID, _ due: CivilDate, _ account: AccountID = main) -> OccurrenceID {
    OccurrenceID(schedule: schedule, due: due, account: account)
}

extension Forecast {
    func balance(on date: CivilDate) -> Cents { days[date - today].balance }
}
