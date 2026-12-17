import ForecastEngine

/// The made-up accounts in the approved design. Every name and figure is invented.
public enum Trial {
    public static let today = CivilDate(clamping: 2026, 3, 13)
    public static let everyday: AccountID = "everyday"
    public static let truck: AccountID = "truck"

    public static var ledger: Ledger {
        func day(_ month: Int, _ day: Int) -> CivilDate { CivilDate(clamping: 2026, month, day) }
        func bill(
            _ id: ScheduleID, _ name: String, on dayOfMonth: Int, _ amount: AmountRule, lag: Int = 0, grace: Int = 0,
            automatic: Bool = true, account: AccountID = everyday, businessDays: BusinessDayRule = .none, from: CivilDate = day(3, 7)
        ) -> Schedule {
            Schedule(
                id: id, name: name, money: .bill([Home(from: day(1, 1), account: account)]),
                repeats: .months(every: 1, on: .day(dayOfMonth), from: day(1, 1)), businessDays: businessDays,
                usualLag: lag, grace: grace, amount: amount, automatic: automatic, activeFrom: from
            )
        }

        return Ledger(
            accounts: [
                Account(id: everyday, name: "Everyday checking", floor: Cents(dollars: 300), allowances: [Allowance(from: day(1, 1), amount: Cents(dollars: 280))]),
                Account(id: truck, name: "Truck account", floor: Cents(dollars: 100)),
            ],
            schedules: [
                Schedule(
                    id: "paycheck", name: "Paycheck",
                    money: .paycheck([DepositSplit(from: day(1, 1), parts: [.init(truck, Cents(dollars: 300)), .init(everyday, nil)])]),
                    repeats: .weeks(every: 2, from: day(3, 20)), businessDays: .previous,
                    amount: .fixed(Cents(dollars: 2400)), activeFrom: day(3, 7)
                ),
                bill("power", "Prairie Power", on: 10, .last(estimate: Cents(dollars: 150))),
                bill("mobile", "Summit Mobile", on: 13, .fixed(Cents(dollars: 95))),
                bill("home", "Home payment", on: 1, .fixed(Cents(dollars: 1450)), lag: 15, grace: 15, automatic: false),
                bill("water", "City water and trash", on: 17, .last(estimate: Cents(dollars: 84, cents: 20))),
                bill("tunebox", "Tunebox", on: 18, .fixed(Cents(dollars: 14, cents: 99))),
                bill("internet", "Plains Internet", on: 22, .fixed(Cents(dollars: 70))),
                bill("loan", "Small loan", on: 19, .fixed(Cents(dollars: 210)), lag: 4, automatic: false),
                bill("card", "Card payment", on: 25, .last(estimate: Cents(dollars: 480))),
                bill("insurance", "Insurance", on: 27, .fixed(Cents(dollars: 128))),
                bill("gas", "Valley Gas", on: 30, .last(estimate: Cents(dollars: 126))),
                bill("truck", "Truck payment", on: 9, .fixed(Cents(dollars: 650)), account: truck, businessDays: .previous, from: day(3, 12)),
            ],
            notes: [
                OccurrenceID(schedule: "power", due: day(3, 10), account: everyday): OccurrenceNote(newAmount: Cents(dollars: 162, cents: 40)),
                OccurrenceID(schedule: "gas", due: day(3, 30), account: everyday): OccurrenceNote(newAmount: Cents(dollars: 118, cents: 40)),
            ],
            checkIns: [
                CheckIn(id: "start-everyday", account: everyday, date: day(3, 6), balance: Cents(dollars: 2600)),
                CheckIn(id: "start-truck", account: truck, date: day(3, 11), balance: Cents(dollars: 120)),
            ],
            payPeriod: PayPeriod(start: day(3, 7), days: 14)
        )
    }
}
