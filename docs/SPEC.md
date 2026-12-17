# PayStream: spec

Proposed 17 Dec 2026. Status: **waiting for Seth's approval.** The brief (`BRIEF.md`) is the starting point; where they differ, this document decides. All figures here are made up.

## What it answers

How much will be in each account on any future day, can I trust that number, and **does each account get enough from every paycheck?**

## 1. Accounts

- Any number of checking accounts, each with a name, color, floor and role: **everyday** (bills and spending together), **bills** or **spending**. The role only decides which number leads on its card.
- An everyday spending allowance is optional on any account and has a start date. To begin with, only the main account has one.
- An account can be added, closed or given a new role from a date. Bills can be moved to another account from a date, one or many at once. The past is untouched.

## 2. Paydays and pay periods

- Pay is every other Friday. The **pay period runs Saturday to Friday**, 14 days.
- A payday on a bank holiday moves to the business day before. The period's own dates don't move. Example: the payday due Friday, January 1 arrives Thursday, December 31, and the period still ends on the Friday.
- Months with three paychecks come out of the rule by themselves, counted by the day the money arrives.
- A paycheck is split between accounts: a fixed amount to some and the rest to one. Every split has a from-date.

## 3. Bills and other schedules

- **Repeats:** every N weeks; monthly on a day or the last day; **every N months; yearly; one time** (added, since insurance and registrations matter for long projections).
- **Dates:** business-day rule (none, before, after); due date apart from the usual posting date; grace period; a lag suggested after three confirmations.
- **Amounts:** fixed; estimated (last actual, average of the last N, same month last year); range; **a monthly pattern** (added: twelve amounts, for a gas bill that rises in winter). A range uses the high end for money out and the low end for money in.
- One occurrence can be changed without changing the schedule.
- States: projected, updated, overdue, posted, skipped. A manual bill also has **paid**, set when the payment is sent.

## 4. Check-in

1. Tap the balance; the card opens in place. Type the available balance from the bank.
2. Below it are the items due by today and not yet posted. Autopay items two or more days past start ticked. Each has an editable amount.
3. The card shows, as you type, what was spent since the last check-in, what is left of the allowance, and what safe to spend will be.
4. Save. The forecast restarts from the real number.

Rules:

- **Spending** = last balance, plus or minus what posted, less the new balance. Never itemized. Split by day count when it covers two pay periods.
- **If it comes out negative,** nothing is saved silently. The app asks whether it was a refund or deposit, or whether something ticked hasn't really posted.
- A check-in uses up its own day, except on the first day of a period, when it counts as the start.
- Unticked money out is assumed to come out tomorrow. **Unticked money in is left out** until confirmed.
- Each check-in remembers which items it included, so correcting one later fixes the spending figure and never the bank's balance.

**Worked example** (a test). Period Saturday, March 7 to Friday, March 20, allowance $280, $20 a day.

| Step | Result |
| --- | --- |
| Friday, March 6: balance $2,600.00 | Starting point |
| Electric posts March 10 at $162.40 | Expected balance $2,437.60 |
| Friday, March 13: balance $2,237.60 | $200.00 spent |
| Pace | 7 days used, so $140: **$60 ahead of pace** |
| Left | $80.00 over 7 days, about $11.43 a day |

With your Saturday start, the brief's "$60 more than the 7-day pace of $140" is exactly right. It replaces the $40 in the research. The daily figure becomes $11.43 instead of $13.33, because the period runs through the Friday.

## 5. The forecast

- Starts at the latest check-in and runs **12 months** ahead.
- Each day: scheduled money in and out at its best-known amount, less that day's share of the allowance.
- Overspending doesn't shrink the next period. Once over, no more spending is assumed until the next period, with an "over by" note. Leftover isn't carried forward.

| Number | Meaning |
| --- | --- |
| Balance now (est.) | Last check-in and everything confirmed or expected since |
| Safe to spend | Lowest balance before the next paycheck, less the floor, ignoring the rest of the allowance. **Lowered, with the bill named,** if the pay period after would go under the floor |
| Projected low | Lowest balance in the next 30 days, and its day |

## 6. Funding (new)

For the plan of a bills account on autopilot and a spending account that is truly yours.

For each account the app works out **the deposit needed from each paycheck** to stay at or above its floor for the chosen window (6 months to start; 3 to 12).

- **Lead time.** A Workday change takes a while, so a lead time you set gives the first paycheck a change can reach and the **last day to make it**.
- **Two ways to fix a shortfall,** side by side: a new deposit amount, or one transfer that lets the deposit stay as it is. Amounts round up to the next $5.
- **If trouble comes sooner than a change can help,** it says so and gives the transfer needed and the day.
- **I changed it** records the new amount as requested, from its paycheck. The forecast uses it at once and marks it confirmed when that paycheck posts at the new amount. If it posts at the old one, it warns.
- **Cautious on purpose:** estimated bills use the higher of the average and the same month last year.
- If an account is getting clearly more than it needs, Funding says so quietly. It never alerts.
- It advises only. It can't change Workday or move money.

Example: the truck account has $120, gets $300 a paycheck and pays $650 on the 9th, with a $100 floor. It dips to $70 on April 9 and to −$80 on July 9. Needed: **$330 from the April 3 paycheck, changed by March 20**, or one $180 transfer.

**What if.** Try a change before making it: add a spending account, move bills, set new deposits. It shows each account's low point and needed deposit beside today's. Nothing live changes until **Make this my plan**, which asks for the start date. One what-if at a time in version 1.

## 7. Screens

Final design: [PayStream final design](https://claude.ai/artifact/JE2ceNrCeSPyzehoUkn7UW). Today and check-in from direction A, Timeline from B.

| Tab | Holds |
| --- | --- |
| Today | A card per account; then **Needs you**: overdue, unpaid manual bills, funding changes, emails to review |
| Timeline | Account buttons, 30 days to 1 year, balance curve with floor and low, then day by day. A row opens in place with date, amount, Posted, Skip, Move. Swipe right posts, left skips |
| Bills | **Bills** (schedules by account, edited in place) and **Funding** |
| Inbox | Bill emails and statements |
| Settings | Accounts, pay calendar, appearance, alerts, bill inbox, export and import, AI status, About |

- **Themes:** Light, Dark (blue-black), Classic Dark (true black). Or Match iPhone: Light by day, and the dark theme last chosen at night.
- Red is only for a balance under its floor. Amber needs you. Green is money in.
- Everyday actions have Undo. Only what can't be undone is confirmed, in place.
- VoiceOver reads amounts in words; text follows the phone's size; contrast is tested in all three themes.
- Screens not on the canvas (the Bills list, Inbox, statement review, the what-if editor, the rest of Settings) get options to pick from before their sprint.

## 8. Alerts

| Alert | When |
| --- | --- |
| **Funding change needed (new)** | A deposit won't keep an account over its floor: when found, again 3 days before the last day to change it |
| Low balance ahead | A dip under the floor within 21 days. Once per dip, again only if it worsens |
| Actual amount came in | An email updated a bill |
| Bill coming up | Day before an autopay over $100 |
| Manual bill due | Daily from 3 days before until marked paid |
| Overdue | 3 days late, with Posted and Not yet buttons |
| Check-in nudge | 7 days without one; off by default for spending accounts |
| Statement time | A few days after a statement ends |

Each has its own switch and threshold. Quiet from 9 PM to 8 AM. Amounts follow the iPhone's Show Previews setting, with a switch to hide them.

## 9. Statements

As in the brief: import, read, check that it balances to the cent, match, review, apply. Seth's statements have selectable text, so scanned pages are a fallback. A statement corrects history; it becomes the forecast's starting point only if there is no later check-in. An unbalanced statement is never saved. No network at any step.

## 10. Bill emails

As in the brief: known senders update bills; the first email from a sender, or an amount more than 50% from the estimate, waits for review. Links, pictures and instructions are ignored. The same bill forwarded twice counts once, by email id and by biller, amount and date.

## Not in version 1

Bank login, categories, itemized spending, credit card balances, investments, other people, iPad, web, sync between devices, a server, App Store.

## What 1.0.0 means

Seth, 17 Dec 2026: "the first build I can rely on daily." Seth says when. The earliest is after Milestone 3. The release checklist lines that apply are only necessary data, accessibility, contrast and button labels.
