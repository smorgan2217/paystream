# Proposal: Milestone 2, my real money (0.2.0)

*Approved by Seth, 17 Dec 2026: "Approved, continue."*

**At the end Seth can** enter his own accounts, paychecks and bills, see the Timeline up to a year out, check in, and save an encrypted copy.

**Done when** a full month of made-up bills matches a hand-worked answer, every edit opens in place, and an export restores onto an empty app.

Six sprints, each ending in a stop. Two of them start with a design canvas for you to pick from before anything is built.

## Sprint 2.1: Early items, and design options

- **Early items** (your answer to question 1). A check-in also lists anything due in the next three days, unticked, under "Arrived early?". Ticking one counts it as posted today, so an early paycheck is never taken for a deposit and then counted again.
- **A design canvas** in all three themes, with options for:
  - **Save with the keyboard up** (your answer to question 4), below.
  - **The Bills list,** and editing a bill in place.
  - **Setting up** accounts, the pay calendar and how a paycheck is split.
- *Acceptance:* the engine tests cover early money in and out, including a paycheck a day early. The canvas is ready for you to pick from.
- *Left out:* building any of the new screens.

### Save with the keyboard up: what the guidelines and Apple's own apps do

The usual rule is that the main action of a form stays in reach while you type. Apple's apps do this in one of three ways, so these are the canvas's options:

| Option | How it works | Trade-off |
| --- | --- | --- |
| **A. In the bar above the keyboard** | Save takes the place of Done; tapping it saves and closes the keyboard | Smallest change. The bar is narrow, so the new safe-to-spend figure can't sit beside the button |
| **B. A panel that rides on the keyboard** | A strip just above the keyboard shows "Safe to spend will be $293.41" and a full-width Save, like the confirm step of a payment app | The result and the button stay in view as you type. It covers a little more of the list |
| **C. In the card's top corner** | Save sits where Cancel is now, and Cancel moves to the left, as in Calendar and Contacts | Familiar from Apple's apps, but it is far from your thumb on a large iPhone |

My recommendation is **B**, because it keeps the answer and the button together. The choice is yours on the canvas.

## Sprint 2.2: Real storage, and Save with the keyboard up

- The trial file gives way to SwiftData, in the two stores the architecture sets out, kept out of iCloud backup. The trial becomes a sample you can load and clear from Settings.
- **The option you picked** for Save with the keyboard up.
- Paid can be taken back at any time, not only while Undo shows (review M1-R14).
- A save that fails says so where it happened (M1-R16).
- *Acceptance:* data survives quitting and installing again. A store that can't be read is never replaced: the app says so and changes nothing. Tests of a remembered theme, Match iPhone and a small iPhone (M1-R15).

## Sprint 2.3: Accounts and the pay calendar

- Add, rename and remove accounts, each with its floor and, if it has one, an everyday allowance from a date.
- The pay calendar: the period start and length, and paydays with the holiday rule.
- How a paycheck is split between accounts, from a date.
- *Acceptance:* your real calendar gives Dec 18 then Dec 31. Every edit opens in place.

## Sprint 2.4: The Bills tab

- Bills listed by account, as you picked on the canvas, and edited in place: repeats, dates, the business-day rule, a due date apart from the posting date, grace, amounts (fixed, estimated, range, a monthly pattern), and automatic or paid by you.
- Transfers between accounts.
- *Acceptance:* every repeat and amount rule in the spec can be entered and shows the right next dates. Removing a bill asks first, in place, and keeps its history.

## Sprint 2.5: Timeline

- The design's Timeline: account buttons, 30 days to a year, the balance curve with floor and low, then day by day.
- A row opens in place with date, amount, Posted, Skip and Move. Swipe right posts, swipe left skips. Each has Undo.
- *Acceptance:* a full month of made-up bills matches a hand-worked answer, in a test. A year scrolls smoothly on the simulator.

## Sprint 2.6: An encrypted copy

- Export everything to one file locked with a passphrase only you know, and import it onto an empty app.
- *Acceptance:* an export restores onto an empty app exactly. A wrong passphrase changes nothing. A file from a later version is refused with a reason. **This is the first sprint where your real figures go in.** Before it you can enter them, but there is no backup.
- *Left out:* any automatic backup or sync.

## Then the gate

As in Milestone 1: records check, a full test pass, an independent review, the walkthrough, your questions, then a stop.

## For you

- **Approve this plan,** or change it.
- **Real figures:** I suggest entering them after Sprint 2.6, once there is an encrypted copy to fall back on. Entering them earlier is your call.
