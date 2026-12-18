# Decisions

Newest first.

## 18 Dec 2026: App icon (Seth)

- Five icon ideas went on a canvas. Seth leaned toward the forecast line, then said the smooth curve "looks like a worm", liked it with no floor line, and asked for four new shapes before working on color.
- Of the four chart shapes he picked **F2, the area chart**. Of four color schemes he picked **F2b, PayStream blue**, and asked for the Dark version to be "just slightly lightened up so you can see the app icon outline". After seeing all six iOS styles: "Looks great."
- The art and colors are in `design/app-icon/`. It goes into the app in a later build.

## 18 Dec 2026: Sprint 2.5

- The Timeline is built from the approved final design (Timeline from direction B), so no new canvas was made.
- **Swipe right posts only what is due** (today or earlier). Posting something early is done by opening its row, which asks for the real date (review S25-R3). The design said only "swipe right posts".
- Skip and Move apply to every account a time touches (both sides of a move, every part of a paycheck), except a side that has already posted. Posted is for one account at a time, since each account sees its own.
- Move keeps the time's own due date, so the Bills tab and later changes to the bill still know which time it is.

## 18 Dec 2026: the keyboard strip everywhere (Seth)

- "When updating the city water and trash, the 'done' button is hidden by the popup number keypad, and that's the only way to get that keypad to go away. It's not very intuitive either. We should apply the same methodology we did with the previous keyboard input, and make that a global rule for input fields." Every form now has the strip from option B, with its Done and a button to put the keyboard away. A rule in `CLAUDE.md` (conventions) and in the framework, section 12.
- **Pull to refresh** (Seth asked why there is none): everything is on the phone and every figure is worked out again the moment anything changes, so there is nothing to fetch yet. The one thing that could go stale was the date on a screen left open overnight; that now follows the clock. Pull to refresh is parked for Milestone 4 and 5, where it would look for new statements and bill emails.

## 18 Dec 2026: Sprint 2.4

- Coming up has a third group, **Later**, with the next time of every bill not in the two pay periods, so a yearly bill can always be found and edited without a third view.
- Every kind of schedule now follows the paycheck rule: a change counts from its next unseen time (`savingSchedule`).
- Paychecks stay in Settings > Accounts and pay; the Bills tab shows them but edits bills and moves.

## 18 Dec 2026: Sprint 2.3

- New installs start empty now that accounts can be added (as planned on 17 Dec). Existing installs keep what they have.
- A change to an allowance or a split counts from the current pay period or next payday; changing when a paycheck comes starts a new one from the next payday and ends the old one, so the past never changes.
- Removing an account is refused while anything uses it, rather than moving or deleting bills behind Seth's back.
- Twice-a-month pay, account colors and roles, and closing an account from a date are not in this sprint (backlog).

## 17 Dec 2026: Sprint 2.1 picks (Seth)

- **Save with the keyboard up:** "I like B. Strip on the keyboard with save and safe to spend." Built in Sprint 2.2.
- **Bills list:** "I really like them all. But lean more towards B. Coming up by pay period. But I'd also like there to be a calendar view like in C. Perhaps 2 different views...." Bills gets two views, Coming up and Calendar, in Sprint 2.4.
- **Accounts and pay:** "I think I prefer A on this one...." A settings list, in Sprint 2.3.
- **GitHub's Mac builders:** Seth had not known they were in use ("I was never made aware of this until now"). Automatic Mac runs are paused until he decides how the app is tested; the money math still runs on Linux with each push.
- **Storage (Seth, 17 Dec 2026):** asked whether to keep SwiftData as approved or use one protected, versioned file per store, he chose "Versioned file (Recommended)". `ARCHITECTURE.md` changed to match.
- **A new install starts with the sample** until accounts can be added in Sprint 2.3, so the app is never empty and useless in between. Settings > Sample figures can clear it.
- **Testing on GitHub's Macs (Seth, 17 Dec 2026):** "I think we're okay to keep doing what you've been doing... if we hit a limit I can upgrade my plan... Although I would try to be as efficient with those runs as possible." So: the money math runs on every push (Linux); the agent starts one Mac run by hand at the end of each sprint, and again only to check a fix. Usage on 17 Dec: 143 Mac minutes, $8.87 gross, $0.00 billed.

## 17 Dec 2026: Milestone 1 approved, with answers to the gate questions (Seth)

"Continue!"

1. **Early items.** A check-in should list the next three days, unticked: "Yes, that's fine." Sprint 2.1.
2. **Is a check-in quick enough?** "Yes, I think it is. Will test more as more features come online."
3. **Is safe to spend believable?** "until I can add bills and everything it's hard to say. Will have to revisit later in development." Asked again at the Milestone 2 gate.
4. **Save with the keyboard up.** "Prefer save to be available without collapsing keyboard, from a UX perspective. Look into best practices for UI if we need to pop the save button out elsewhere so it feels natural when the keyboard is up." Options on the Sprint 2.1 canvas, built in 2.2.
5. **Anything to change?** "Nothing yet, but we're very early on. So can revisit."
6. **Where the project lives:** "the local repo will be in the root, Paystream folder". Taken as `~/Paystream`, linked to GitHub there.

Milestone 2's sprints are proposed in `proposals/M2-plan.md` and start once Seth approves them.

## 17 Dec 2026: design, spec, plan and architecture approved, with notes (Seth)

"All approved, with the notes from above added. Proceed to development, stop after M1."

1. **Workday lead time.** "14 days is good enough. It's probably a little less than that, but for planning purposes that's good to have some padding built in."
2. **Bill inbox.** Microsoft 365: "That's fine. It will have permissions to reach it, but we can still specify that we only want it pulling emails from one inbox, right?" Yes: fixed in one place and held by a test.
3. **Check-ins and statements.** "the 'check in' is just kind of a snapshot in time, whereas the monthly reconcile will go back and validate those check-ins ... So those will need to be planned out to work together, not against each other. The reconciliation is a true up, but is not real time". Written into the spec, section 9.
4. **Funding.** "Funding will work for all accounts, including the truck account. The app can make a recommended funding amount, and I will put in what I'm actually funding it with." It may recommend less: "Then I can decide if that's something I actually want to do."
5. **What if.** "I like the 'what if' scenario builder concept."
6. **iPad.** "it may be worth adding in an iPad version alongside. It seems it would be easier done now than after the fact?? Just a thought." Taken as: run on iPad from the start, a layout made for it in Milestone 6, and how the two stay in step is asked later.
7. **1.0.0** "can be after Milestone 5."
8. **Renewals.** "If app registration, or other tokens, keys, etc. are needed, there should be a place in the app to set when those expire, and be accompanied by proactive alerts to update them."

## 17 Dec 2026: kickoff answers and the design choice (Seth)

1. **Design.** "I like the overall look of Today and Check In for A. But I like the Timeline from B more. And I always prefer a few theme options. Light (like A), Dark (like B), and Classic Dark (black with typical lighter accents)." Direction C was not chosen.
2. **Allowance.** "Only the main one will have an everyday spending allowance. But I need the flexibility to change things up if needed. Like adding a new account that will be primarily for spending, and breaking out the bills to their own account." Not decided yet.
3. **Funding (new).** He needs "projected balances out several months, so that I can know exactly the amount I need to fund the bills checking with each pay period", since the change is made in Workday and "takes some time to take effect", and "a prompt if I needed to adjust my future funding of that account if we got below a certain threshold. That way, the spending account is truly mine to manage, and the bills account is sort of on auto-pilot, other than confirming the actuals for the variable bills."
4. **Pay period.** "My pay period starts on Saturday, and I'm paid every other Friday", the next on 18 Dec, then 31 Dec "because of the holiday on the 1st".
5. **Statement.** "a normal PDF with selectable text."
6. **1.0.0.** "the first build I can rely on daily."
7. **Release checks** (accessibility, contrast, button labels, data privacy only): "That's fine."
8. **Bill inbox.** "Gmail is fine. But I did confirm that I can do an app registration through godaddy on the idlefalse domain accounts. So that remains an option if there are benefits there." Benefits found; the recommendation is in `ARCHITECTURE.md`, waiting for him.

What follows: the pay period starting on Saturday makes the brief's "$60 over the 7-day pace" right, so it replaces the $40 in `RESEARCH.md`, R1. The rule itself stands.

## 17 Dec 2026: research approved; designs are chosen from options (Seth)

- Research: "Approve." Its recommendations now stand: the money rules R1 to R8, the framework answers F1 to F3, two data stores with different protection, encrypted export in Milestone 1, installing from Xcode with TestFlight as a convenience, and building in Claude Code on the Mac.
- Design: "refer to this awesome design repo for UI/UX elements, and always propose a few different options in a design canvas first, then I'll pick from that and we can begin the initial buildout." The repo is awesome-design-md, a folder on his Mac of written design analyses of well-known sites. It is used for ideas (color, type, spacing, tone), never to copy a brand's look, name or fonts.

## 17 Dec 2026: the brief (Seth)

- The brief is in `BRIEF.md`. Its firm rules: start from scratch and keep only the name ("Do not open, copy, port or adapt any code"); statements are read only on the phone; no bank login; an edit opens in place.
- Process: the framework governs how the work is done; where the two disagree, ask. Open disagreements are in `RESEARCH.md`, part 7.
