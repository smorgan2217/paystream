# PayStream: plan

Status words: **Not started**, **In progress**, **Waiting on Seth**, **Approved**.

## Milestones

Proposed 17 Dec 2026, **waiting for Seth's approval**. No dates; Seth sets the pace by saying "continue".

| Milestone | At the end Seth can | Sprints | Version | Status |
| --- | --- | --- | --- | --- |
| 0. Plan | Read an approved design, architecture, spec and plan | - | none | In progress |
| 1. Check-in trial | Do a check-in on his iPhone with made-up accounts, and judge whether it is quick and the number is believable | 3 | 0.1.0 | Not started |
| 2. My real money | Enter his accounts, paychecks and bills, see the Timeline up to a year out, check in, and save an encrypted copy | 6 (estimate) | 0.2.0 | Not started |
| 3. Looking ahead | See the deposit each account needs, try a spending account in What if, and be alerted in time | 4 (estimate) | 0.3.0 | Not started |
| **1.0.0** | Rely on it daily. Seth says when; the earliest is after Milestone 3 | - | 1.0.0 | - |
| 4. Statements | Import a bank PDF on the phone and have it confirm the month | 4 (estimate) | 1.1.0 | Not started |
| 5. Bill emails | Forward a bill and see the forecast update itself | 4 (estimate) | 1.2.0 | Not started |
| 6. Polish | Widgets, asking Siri what is safe to spend, learned lags and allowance | 3 (estimate) | 1.3.0 | Not started |

If 1.0.0 comes later than Milestone 3, the versions after it shift; the order does not.

**Changed from the brief's four milestones:** its Milestone 1 is split in three, so the check-in is tried first and real figures arrive with a backup; Funding is new; statements and emails move one place each.

## Milestone 1: Check-in trial

Everything uses made-up figures. Runs in Claude Code on Seth's Mac.

### Sprint 1.1: Project setup

A new app on the iPhone with five tabs, three themes and an About page.

- [ ] Builds and installs from Xcode under its own bundle ID, checked against the old app's.
- [ ] Light, Dark, Classic Dark and Match iPhone work and are remembered.
- [ ] Settings > About shows the version, build date and commit, stamped by a script.
- [ ] A saved test value survives installing again from Xcode.
- [ ] The rules check fails when a banned import or remote model name is added on purpose.

Left out: anything to do with money.

### Sprint 1.2: The engine

No new screens. The math, tested on its own, with an in-sprint review.

- [ ] Paydays: every other Friday, holidays moved to the business day before, 26 and 27 paycheck years, three-paycheck months.
- [ ] Every repeat, business-day and amount rule in the spec, including month ends, leap years and daylight saving.
- [ ] The spec's worked example, a check-in over two pay periods, and a negative result.
- [ ] Late money out counts tomorrow; late money in is left out.
- [ ] Safe to spend drops when a bill after payday needs the money.
- [ ] A 12-month forecast for three accounts is quick enough to run as a number is typed.

### Sprint 1.3: The check-in on the phone

- [ ] Today shows two made-up accounts as designed; tapping a balance opens the check-in in place.
- [ ] Figures update while typing; a pasted "$1,234.56" works.
- [ ] Saving changes Today at once, with a light tap, and can be undone.
- [ ] The negative-result question appears.
- [ ] Works with VoiceOver and the largest text, in all three themes.

Then the gate: full tests, independent review, walkthrough and questions.

## Later milestones (outline)

Each gets its sprint plan when reached.

- **2. My real money:** storage; accounts, pay calendar and deposit splits; the Bills tab; posting, skipping and moving; Timeline; encrypted export and import. Options for the Bills list and setup screens come first. *Done when* a full month of made-up bills matches a hand-worked answer, every edit opens in place, and an export restores onto an empty app.
- **3. Looking ahead:** funding and lead time; What if; all alerts but email and statement ones; a week of daily use. *Done when* the spec's truck example gives $330, March 20 and $180; a what-if changes nothing live; each alert fires once.
- **4. Statements:** reader, totals check, matching, review, apply. *Done when* a clean, a scanned and an odd-line statement import correctly, an unbalanced one is refused by page, and airplane mode makes no difference.
- **5. Bill emails:** a sign-in trial first, then senders, readers, review and background checks. *Done when* a forwarded bill updates the right item with one alert, an unknown sender changes nothing, and a repeat counts once.
- **6. Polish:** after a full review by discipline.

## Milestone 0 steps

| Step | Record | Status |
| --- | --- | --- |
| 1. Research | `RESEARCH.md` | Approved 17 Dec 2026 |
| 1a. Design direction (added, Seth 17 Dec 2026) | [Options](https://claude.ai/artifact/9hjhBHwQBduGhyyPYtnJsY), then the [final design](https://claude.ai/artifact/JE2ceNrCeSPyzehoUkn7UW) | Final waiting on Seth |
| 2. Kickoff questions | `DECISIONS.md` | Answered 17 Dec 2026 |
| 3. Architecture | `ARCHITECTURE.md` | Waiting on Seth |
| 4. Spec | `SPEC.md` | Waiting on Seth |
| 5. Milestone plan | this file | Waiting on Seth |
| 6. What Seth needs to set up | below | Waiting on Seth |

Steps 3 to 6 are put to Seth together, at his word ("go ahead and send those docs for approval").

## What Seth needs to do

| Item | When | Status |
| --- | --- | --- |
| Create the GitHub repository | Milestone 0 | Done 17 Dec 2026 |
| Approve the research | Milestone 0 | Done 17 Dec 2026 |
| Approve the final design, architecture, spec and this plan | Now | Waiting |
| Say how long a Workday deposit change takes to reach a paycheck | Before Milestone 3 | Open |
| Choose Microsoft 365 or Gmail for bills | Before Milestone 5 | Recommendation in `ARCHITECTURE.md` |
| Clone the repository on the Mac and open it in Claude Code | Sprint 1.1 | Not started |
| Have Xcode 26 or later, signed in with the developer account | Sprint 1.1 | Not started |
| Turn on Developer Mode on the iPhone | Sprint 1.1 | Not started |
| Describe the statement's columns, or redact a page on the Mac | Before Milestone 4 | Not started |
| Create the bills mailbox and app registration | Before Milestone 5 | Not started |
