# PayStream: plan

Status words: **Not started**, **In progress**, **Waiting on Seth**, **Approved**.

## Milestones

**Approved by Seth, 17 Dec 2026**, with 1.0.0 moved to after Milestone 5. No dates; Seth sets the pace by saying "continue".

| Milestone | At the end Seth can | Sprints | Version | Status |
| --- | --- | --- | --- | --- |
| 0. Plan | Read an approved design, architecture, spec and plan | - | none | Approved 17 Dec 2026 |
| 1. Check-in trial | Do a check-in on his iPhone with made-up accounts, and judge whether it is quick and the number is believable | 3 | 0.1.0 | Approved 17 Dec 2026 |
| 2. My real money | Enter his accounts, paychecks and bills, see the Timeline up to a year out, check in, and save an encrypted copy | 6 | 0.2.0 | Plan waiting on Seth (`proposals/M2-plan.md`) |
| 3. Looking ahead | See the deposit each account needs, try a spending account in What if, and be alerted in time | 4 (estimate) | 0.3.0 | Not started |
| 4. Statements | Import a bank PDF on the phone and have it confirm the month | 4 (estimate) | 0.4.0 | Not started |
| 5. Bill emails | Forward a bill and see the forecast update itself | 4 (estimate) | 0.5.0 | Not started |
| **1.0.0** | Rely on it daily. After Milestone 5 (Seth, 17 Dec 2026) | - | 1.0.0 | - |
| 6. Polish | Widgets, asking Siri what is safe to spend, learned lags and allowance, a layout made for iPad | 4 (estimate) | 1.1.0 | Not started |

**Changed from the brief's four milestones:** its Milestone 1 is split in three, so the check-in is tried first and real figures arrive with a backup; Funding is new; statements and emails move one place each.

## Milestone 1: Check-in trial: approved by Seth, 17 Dec 2026

Everything uses made-up figures. Seth asked for all three sprints to run without a stop: "Proceed to development, stop after M1."

### Sprint 1.1: Project setup: done, 17 Dec 2026

A new app on the iPhone with five tabs, three themes and an About page.

- [x] Builds under its own bundle ID. Installing it and checking against the old app are Seth's, in `docs/setup/install-on-iphone.md`.
- [x] Light, Dark, Classic Dark and Match iPhone work and are remembered.
- [x] Settings > About shows the version, build date and commit, stamped by a script.
- [ ] A saved test value survives installing again from Xcode. *Ready to try: the "First opened" time. Only a real phone can show it.*
- [x] The rules check fails when a banned import or remote model name is added on purpose.

Left out: anything to do with money.

### Sprint 1.2: The engine: done, 17 Dec 2026

No new screens. The math, tested on its own, with an in-sprint review.

- [x] Paydays: every other Friday, holidays moved to the business day before, 26 and 27 paycheck years, three-paycheck months.
- [x] Every repeat, business-day and amount rule in the spec, including month ends, leap years and daylight saving.
- [x] The spec's worked example, a check-in over two pay periods, and a negative result.
- [x] Late money out counts tomorrow; late money in is left out.
- [x] Safe to spend drops when a bill after payday needs the money.
- [x] A 12-month forecast for three accounts is quick enough to run as a number is typed.

### Sprint 1.3: The check-in on the phone: done in the simulator, 17 Dec 2026

- [x] Today shows two made-up accounts as designed; tapping a balance opens the check-in in place.
- [x] Figures update while typing; a pasted "$1,234.56" works.
- [x] Saving changes Today at once and can be undone. *The light tap can only be felt on a phone.*
- [x] The negative-result question appears.
- [x] Passes the accessibility audit in all three themes, and works at the largest text. *VoiceOver by ear is on the phone checklist.*

Then the gate: full tests, independent review, walkthrough and questions.

## Later milestones (outline)

Each gets its sprint plan when reached.

- **2. My real money:** storage; accounts, pay calendar and deposit splits; the Bills tab; posting, skipping and moving; Timeline; encrypted export and import. Options for the Bills list and setup screens come first. *Done when* a full month of made-up bills matches a hand-worked answer, every edit opens in place, and an export restores onto an empty app.
- **3. Looking ahead:** funding (recommended and actual amounts, more or less) and lead time; the sign-ins and renewals page; What if; all alerts but email and statement ones; a week of daily use. *Done when* the spec's truck example gives $330, March 20 and $180; a what-if changes nothing live; each alert fires once.
- **4. Statements:** reader, totals check, matching, testing each check-in against the statement, review, apply. *Done when* a clean, a scanned and an odd-line statement import correctly, an unbalanced one is refused by page, a check-in with pending items lines up and a mistyped one is caught, and airplane mode makes no difference.
- **5. Bill emails:** a sign-in trial first, then senders, readers, review and background checks. *Done when* a forwarded bill updates the right item with one alert, an unknown sender changes nothing, and a repeat counts once.
- **6. Polish:** after a full review by discipline.

## Milestone 0 steps

| Step | Record | Status |
| --- | --- | --- |
| 1. Research | `RESEARCH.md` | Approved 17 Dec 2026 |
| 1a. Design direction (added, Seth 17 Dec 2026) | [Options](https://claude.ai/artifact/9hjhBHwQBduGhyyPYtnJsY), then the [final design](https://claude.ai/artifact/JE2ceNrCeSPyzehoUkn7UW) | Approved 17 Dec 2026 |
| 2. Kickoff questions | `DECISIONS.md` | Answered 17 Dec 2026 |
| 3. Architecture | `ARCHITECTURE.md` | Approved 17 Dec 2026 |
| 4. Spec | `SPEC.md` | Approved 17 Dec 2026 |
| 5. Milestone plan | this file | Approved 17 Dec 2026 |
| 6. What Seth needs to set up | below | Approved 17 Dec 2026 |

Steps 3 to 6 are put to Seth together, at his word ("go ahead and send those docs for approval").

## What Seth needs to do

| Item | When | Status |
| --- | --- | --- |
| Create the GitHub repository | Milestone 0 | Done 17 Dec 2026 |
| Approve the research | Milestone 0 | Done 17 Dec 2026 |
| Approve the final design, architecture, spec and this plan | Milestone 0 | Done 17 Dec 2026 |
| Say how long a Workday deposit change takes to reach a paycheck | Milestone 0 | Done: 14 days, with padding |
| Choose Microsoft 365 or Gmail for bills | Milestone 0 | Done: Microsoft 365 |
| Decide how an iPad and iPhone stay in step, if they should | Before Milestone 6 | Open |
| Clone the repository on the Mac, into ~/Paystream | Milestone 1 gate | Seth doing it |
| Have Xcode 26 or later, signed in with the developer account | Milestone 1 gate | Seth doing it |
| Turn on Developer Mode on the iPhone | Milestone 1 gate | Seth doing it |
| Push the v0.1.0 tag from the Mac | Milestone 1 gate | Seth doing it |
| Describe the statement's columns, or redact a page on the Mac | Before Milestone 4 | Not started |
| Create the bills mailbox and app registration | Before Milestone 5 | Not started |
