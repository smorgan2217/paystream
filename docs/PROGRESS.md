# Progress

Newest first.

## 18 Dec 2026: Sprint 2.5, the Timeline, v0.1.8

- **Built:** the Timeline tab from the approved design: account buttons, 30 days to a year, the balance curve (Swift Charts) with the floor dashed and the low point marked, then day by day. A row opens in place with Actual date, Actual amount, Posted, Skip and Move; a posted or skipped one can be counted again. Swipe right posts what is due; swipe left skips. Undo for each.
- **Engine:** `Ledger.timeline` (rows with status and the end-of-day balance, curve points, low), `skipping`, `moving`, `posting` and `restoring`.
- **Light review** (`reviews/S2.5.md`): one must-fix: skipping or moving one side of a move or split paycheck undid the other side's posting, counting it twice. Fixed test first, with two should-fix items.
- **Tests:** engine 121 passed on Linux (Swift 6.1), including a full month of made-up bills against balances worked by hand, and the review's cases. Rules script passed. A new simulator test opens the Timeline, opens a row, skips it and undoes it.
- **Not tested:** this session has no Mac, so the app (0.1.7 and 0.1.8) has **not been built or run**, and no GitHub Mac run was started. Seth's ⌘U is the first build; smooth scrolling over a year and swiping are on the phone checklist.

## 18 Dec 2026: feedback on Sprint 2.4, v0.1.7

- **Seth:** in a bill, the number pad hid Done, and Done was the only way to put the pad away. Fix: the keyboard strip from Sprint 2.2 is now shared (`App/Shared/KeyboardStrip.swift`). Every screen with boxes hosts it, and the bill, account and paycheck editors fill it with a summary line, Done and Hide keyboard. Accounts and pay also puts the keyboard away on a swipe down, as Today and Bills already did. Made a standing rule in `CLAUDE.md` and the framework.
- **Found while answering pull to refresh:** "today" was worked out when a screen drew, so a screen left open past midnight kept yesterday's figures until something changed. The phone's day is now kept and moved on at midnight, on a clock change, and when PayStream returns to the front.
- **Tests:** the simulator tests now type in a bill's amount and tap the strip's Done without putting the keyboard away, and the account and paycheck setup use the strip's Done. Rules script passed. The engine was not changed, so its 109 tests were not rerun.
- **Not tested:** this session has no Mac, so the app was **not built or run**. Seth's ⌘U in Xcode is the first build of this change.

## 18 Dec 2026: Sprint 2.4, the Bills tab, v0.1.6

- **Built:** the Bills tab (Seth's picks): Coming up by pay period, with a Later group so every bill can be found, and a month Calendar. Every bill opens in its row with all six amount rules, any number of weeks or months, due date, days until it leaves the account, the weekend and holiday rule, autopay or paid by Seth with grace, and the account; moves between accounts too. Mark paid from a row. A paycheck's row points to Accounts and pay. The Undo bar hides while the keyboard is up.
- **Engine:** what is coming up and each month's days and totals; saving and removing any schedule with each due date in exactly one version, keeping everything seen, paid or past; estimates read every version's history.
- **Light review** (`reviews/S2.4.md`): five must-fix problems, including a paycheck that could be turned into a bill and a bill counted twice after a change. All fixed, test first; two should-fix fixed too.
- **Tests:** engine 109 passed. Store 8 passed. GitHub Mac run 50256859412: every iPhone test passed except the accessibility audit, which timed out in Apple's checker without finding anything (noted as flaky); iPad and small iPhone passed. The pictures showed the calendar missing its first week: the weekday letters and first seven days shared ids, so the grid dropped them. Fixed in 0.1.6, with the Bills test now checking for the 1st; rerun alone (run 50262155412), passed. Mac time this sprint: about 38 minutes.
- **Not tested:** a real phone.

## 18 Dec 2026: Sprint 2.3, accounts and the pay calendar, v0.1.4

- **Built:** Settings > Accounts and pay (Seth's pick A): accounts with a floor and everyday spending, paychecks with how often, next payday, the weekend and holiday rule and the split, the pay period, and the next four paydays with why any moved. Every row opens in place. Today offers Set up accounts and pay, or the sample, on a new install, which now starts empty.
- **Engine:** holiday names, next paydays, what uses an account, removing one, allowances and splits from a date, and saving or stopping a paycheck from its next unseen payday.
- **Light review** (`reviews/S2.3.md`): three must-fix money problems in changing and stopping paychecks, found before Seth saw them; all fixed, test first, by moving the logic into the engine. Two should-fix also fixed.
- **Tests:** engine 91 passed (Seth's calendar: Dec 18, Dec 31 for New Year's Day, Jan 15). Store 8 passed. GitHub Mac run 50249024381: every iPhone test passed, including setting up from empty; the small iPhone passed. The iPad failed once: right after a check-in opened, it could not find the card's Save, which sits under the keyboard there. The test now checks the strip's Save, which is the one in view. **Not rechecked**, to save Mac time; it runs again at the next sprint's run.
- **Not tested:** a real phone.

## 17 Dec 2026: Sprint 2.2, storage and Save with the keyboard up, v0.1.3

- **Built:** the `BookStore` package keeps everything in one protected, versioned file (Seth chose this over SwiftData). The trial's file from Milestone 1 is read once and becomes the sample. Every change is saved before it shows; a failed save changes nothing and says so where it happened. A damaged file, or one from a later version, is never replaced.
- **The keyboard strip** (Seth's pick B): safe to spend and Save sit on top of the keyboard, with buttons for below zero and hiding the keyboard. It replaces the bar that had Done.
- **Needs you:** a bill marked paid stays, saying so, with **Not paid** to take it back, until a check-in sees it leave.
- **Settings:** the trial page is now **Sample figures**: move the days on, start over, clear everything (asked first, in place), load the sample.
- **Tests:** engine 73 and store 8 passed here (the store's include a saved copy of the Milestone 1 file and four kinds of damaged file). On GitHub's Mac: the full run of 0.1.2 passed 12 of 15 iPhone tests, the iPad test and both small-iPhone tests. The three failures, rechecked alone after fixing: at the largest text the strip pushed the balance under the top bar (the strip now keeps only its buttons there; 0.1.3); the Match iPhone test switched the simulator to dark and the simulator ignored it (that part moved to the phone checklist); a contrast warning on text in the blurred, faded edge under the top bar (allowed, as the tab bar already was). All passed on the recheck.
- **Mac time:** three runs, 56 minutes, about $3.47 of the included allowance. The rerun switch (Actions > App > Run workflow, "only") now rechecks single tests.
- **Not tested:** a real phone, including keeping data across installs.

## 17 Dec 2026: Sprint 2.1, early items and design options, v0.1.1

- **Built:** a check-in also lists what is due in the next three days, unticked, under "Arrived early?". Ticking one counts it as posted today, so an early paycheck is counted once and never taken for a deposit.
- **Design options:** [a canvas](https://claude.ai/artifact/Seyp1uAcH4w8kTwHP5TLkn) with three options each for Save with the keyboard up, the Bills list, and setting up accounts and pay, in all three themes.
- **Tests:** engine 73 passed (4 new for early items; the trial's expected lists now include the home payment, due March 16, as possibly early). iPhone simulator 7 of 7 and iPad 1 of 1 passed on run 50194008065. On the run before, a screenshot at the largest text size timed out once; it passed on the rerun and is noted as flaky.
- **Found by the simulator tests:** the amount box was too narrow for $1,450.00; widened.
- **Not tested:** a real phone.

## 17 Dec 2026: Milestone 1 gate, v0.1.0 (waiting for Seth)

Sprints 1.1 to 1.3 run together, at Seth's word.

- **1.1** The Xcode project, five tabs, three themes and Match iPhone, About with a stamped version, and a check that fails when a product rule is broken. Runs on iPhone and iPad.
- **1.2** `ForecastEngine`: money in whole cents, dates without time zones, Federal Reserve holidays, repeats, splits, check-ins, spending by pay period, a year of balances, safe to spend.
- **1.3** Today and the check-in as designed, with Needs you showing bills he pays himself and anything late. A trial page moves the made-up calendar along.
- **Found while building:** on the last day of a pay period the forecast would have forgotten the allowance still unspent; now it is taken off the next day. A pasted dollar sign showed twice; the first fix for it could lose a digit while typing, which the simulator tests caught before release, so the box now never rewrites what is typed. All have tests.
- **The independent review** found three must-fix problems, all fixed with a failing test first, and fifteen smaller ones, eleven of them fixed (`reviews/M1.md`). One, money that arrives early, is for Seth to decide.
- **Differences from the plan:** built here and on GitHub's Mac builders rather than on Seth's Mac. The trial is kept in one small file, not SwiftData, which arrives with real accounts in Milestone 2. Needs you leaves out funding and emails until their milestones.
- **Tests:** see the gate notes in `WALKTHROUGH-M1.md`. The engine's tests were themselves tested by breaking the math in ten places: all ten were caught, one only after a missing test was added.
- **Not tested:** anything on a real phone or iPad: installing, data kept after installing again, the light taps, VoiceOver by ear, and how it feels.

## 17 Dec 2026: final design, architecture, spec and milestone plan, for approval. No version: no code

- Kickoff questions answered. Final design drawn in three themes, with a new Funding screen.
- `ARCHITECTURE.md`, `SPEC.md` and `PLAN.md` written and waiting for Seth.
- **Checked:** paydays, the Saturday period, the worked example and the funding example, by throwaway scripts not kept here; text contrast of at least 4.5 to 1 in all three themes, by calculation; every design screen looked at.
- **Not done:** nothing built or run on a phone. Microsoft sign-in not tried.

## 17 Dec 2026: research approved, repository pushed, design options started. No version: no code

- Seth approved the research and created the GitHub repository. Three design directions, each with Today, the check-in and Timeline, are on a canvas (link in `PLAN.md`) for him to choose from. The figures are fake and come from one small forecast, so the directions can be compared.
- **Tests:** none; there is no code.

## 17 Dec 2026: Milestone 0, step 1 (research). No version: no code

- Repository started locally: the framework copied unchanged from the Coparent repository (commit b5b2d8a) and read in full, the brief kept word for word, the rules file and records set up.
- Research on platform and technical risks written; waiting for Seth.
- **Checked:** the copied framework is identical to the original. Paycheck counts, holidays and the worked example's day counts were worked out by a throwaway script, not kept here.
- **Not done:** nothing built or run on a phone. The GitHub repository could not be created from the planning workspace. The earlier PayStream app was not opened.
