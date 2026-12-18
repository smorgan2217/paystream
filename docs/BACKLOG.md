# Backlog

## Waiting on Seth's decision

- How an iPad and iPhone stay in step: an encrypted copy by hand, or sync through iCloud, which changes a product rule (`SPEC.md`, iPad). Before Milestone 6.

## Before 1.0.0

- Account colors and roles (everyday, bills, spending), from the spec, section 1. Milestone 3, where spending accounts arrive.
- Closing an account from a date while keeping its history (spec, section 1). Today an account can only be removed once nothing uses it.
- Pay twice a month (on two set days).
- A list of removed bills, to look back at (review S24-N3).
- A paycheck whose parts reach different accounts on different days shows in two places (review S24-N4).
- The keyboard strip's Save is refreshed only when its line changes; make a missing host fail softly (review S25-R6).
- A failed Undo on the Timeline or Bills is reported on Today (review S25-R7).
- The Timeline's account buttons work out each account's forecast on every redraw; measure on the phone (review S25-R9).
- Changing the pay period's start day can make the current period use the previous allowance (review S23-R7).

- On an iPad the Today title does not line up with the cards. Milestone 6 at the latest.
- The build date uses the builder's time zone.

## Ideas Seth liked

- Ask again whether safe to spend is believable, once real bills are in: the Milestone 2 gate (Seth, 17 Dec 2026).
- Ask again whether a check-in is quick enough as features arrive (Seth, 17 Dec 2026).

- What if: try a change before making it (in the spec, Milestone 3).
- Pull to refresh on Inbox, to look for new statements and bill emails at once (Milestones 4 and 5; Seth asked about it, 18 Dec 2026).

## After version 1

- A small server with inbound email and push, so bill emails arrive at once (brief).
- A share extension for statement PDFs (brief).

## Parked findings and known limits

- Put the approved icon in the app (Seth, 18 Dec 2026). The art is in `design/app-icon/`; the PNGs go into `AppIcon.appiconset`, or make an Icon Composer file for the full glass effect.
- A trial file that cannot be read is replaced by a fresh one. Fine for made-up data; Milestone 2's storage must never do this.

## Closed

- Taking back Paid after Undo has gone (M1-R14): Not paid under Needs you. 0.1.2.
- A failed save says so where it happened (M1-R16). 0.1.2.
- Tests of a remembered theme, Match iPhone and a small iPhone (M1-R15). 0.1.2.
- SwiftData storage: replaced by a versioned file, Seth's choice. 0.1.2.

- Money that posts before its date (M1-R8): a check-in will also list the next three days, unticked. Seth, 17 Dec 2026, at 0.1.0. Sprint 2.1.
- Save with the keyboard up: keep it reachable. Seth, 17 Dec 2026, at 0.1.0. Options in Sprint 2.1, built in 2.2.

- What 1.0.0 means, and which release checks apply: answered by Seth, 17 Dec 2026 (`SPEC.md`).
- The money rules and framework disagreements in `RESEARCH.md`, parts 1 and 7: approved by Seth, 17 Dec 2026.
