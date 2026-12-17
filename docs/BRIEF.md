# PayStream: the owner's brief

Seth's brief of 17 Dec 2026, kept word for word below. All figures in it are fake. Where a later decision changes it, DECISIONS.md says so; this file is not edited.

~~~text
Project overview and goals
Build PayStream, a private, single-user iPhone app that answers one question at a glance: how much money will be in each of my checking accounts on any future day, and is that number trustworthy right now? It is not for the App Store and has one user.
The owner already knows his paychecks and bills. He does not want to log every coffee and grocery run. He wants the app to project balances forward from scheduled events, let him confirm when each one actually posted, and keep the projection honest by reconciling to his real bank balance from time to time. Everything he spends outside scheduled bills is handled as one lump per period, not as individual transactions.
Start from scratch. The owner built an earlier app also named PayStream, and it never worked well. Keep the name only. Do not open, copy, port or adapt any code, files, Xcode project or data model from that earlier app or its repository. Create a new repository and a new Xcode project with a new bundle ID, so the new app never reads the old app’s data.
Goals, in priority order:
1.  Forecast. Show a running projected balance per account, day by day, for at least 90 days, built from paychecks, fixed bills, variable bills and transfers.
2.  Confirm. Let him mark a scheduled event as posted with its real date and amount in two taps, and see confirmed and projected items clearly apart.
3.  Reconcile without itemizing. When he types in the balance his bank shows, the app absorbs the difference as unscheduled spending and re-projects from the real number.
4.  Monthly statement check. He can import a bank statement PDF; the app reads it on the iPhone itself, matches scheduled items, totals everything else, and flags anything missing or unexpected. Statement data never leaves the device.
5.  Bill email ingestion. Bill emails he forwards to a dedicated inbox update variable bill amounts and due dates automatically.
6.  Alerts. Notify him when actuals come in, when bills are due, and when any account’s projected balance will drop below a floor he sets.
Non-goals: no bank login or bank aggregator (no Plaid or similar), no budgeting categories, no multi-user, no cloud sync of transaction data, no investment or credit-card tracking beyond the card payments that leave checking.
Platform decision
Build a native iPhone app in SwiftUI, installed from Xcode, with no server in version 1. A web app can’t call Apple’s on-device model, and the owner’s hard rule is that bank statement contents are read only on the phone.
	Native iPhone app (chosen)	Installable web app (PWA)
On-device AI for statements	Apple Foundation Models framework, offline, no API cost	Not available; would need a heavy in-browser model or a cloud call
PDF and scanned statements	PDFKit text extraction, Vision text recognition, all on device	Possible with JS libraries, weaker
Background email checks	BackgroundTasks app refresh, opportunistic	None without a server
Notifications	Local notifications, no server	Web push needs a server
Install and updates	Xcode to his own iPhone (see signing below)	Add to Home Screen, instant updates
Owner’s skills	Already builds in SwiftUI and SwiftData	Also familiar (Next.js, TypeScript)
Stack
• Swift 6, SwiftUI, SwiftData for storage, Swift Charts for the balance chart.
• Deployment target iOS 26.0, with availability checks for newer Foundation Models features.
• Foundation Models (SystemLanguageModel only), PDFKit, Vision, UserNotifications, BackgroundTasks, Keychain.
• Put all money math in a separate local Swift package (ForecastEngine) with no UI, no storage and no networking, covered by unit tests. The app layer only feeds it data and shows results.
• Store money as integer cents (or Decimal), never Double.
On-device model: what it can and can’t do
• It runs only on Apple Intelligence iPhones (iPhone 15 Pro and later, including the iPhone 16 and 17 lines) with Apple Intelligence turned on. Check SystemLanguageModel.default.availability even though the owner’s iPhone 16 Pro Max supports it, and keep a working non-AI path for when Apple Intelligence is off or the model is still downloading.
• Its context window is small: 4,096 tokens per session on iOS 26 (Apple TN3193); iOS 27 reports more through contextSize (WWDC26 session 241). A full statement won’t fit, so work page by page or line block by line block, one fresh session per chunk.
• Use guided generation (@Generable structs) so output is typed data, never free text you have to re-parse.
• It’s good at labeling and extracting fields from short text. It is not trusted with arithmetic: the app does all sums and checks them against the statement’s own totals.
• Never use PrivateCloudComputeLanguageModel, Anthropic, Google or any other remote model provider for statement or email content, even though iOS 27 makes them easy to swap in. Add a code comment and a unit test or lint check that guards this.
Signing and install
• The owner has a paid Apple Developer Program membership, so development profiles last up to a year and TestFlight installs work without a cable (Expo’s summary). Install from Xcode during development; use TestFlight for builds he lives with between milestones.
• Data stays on the phone across reinstalls as long as the bundle ID doesn’t change.
• Version 1 uses local notifications only. Remote push is available on his account if a later milestone adds a server, but nothing in version 1 may depend on it.
• Show the version, build date and short commit id in an About section of Settings, as the framework’s versioning rules ask, so the owner always knows which build is installed.
Core model: forecast, confirm, reconcile
The app tracks scheduled events one by one and treats all other spending as one number per period. A real bank balance typed in by the owner (a check-in) is the source of truth; the app projects forward from the latest check-in, and the gap between what it expected and what the bank shows becomes that period’s unscheduled spending. Get this section right before anything else; if anything here is unclear, ask before coding.
The five ideas
1.  Schedule. A recurring rule: a paycheck, a bill, or a transfer, tied to an account. It produces occurrences (one per date) across the forecast horizon.
2.  Occurrence. One expected money movement. It has an expected date and amount, and later an actual date and amount once confirmed.
3.  Check-in. The balance the owner reads off the bank app for one account at one moment. It replaces the forecast’s starting point. Tell the owner to enter the available balance, which includes pending items.
4.  Spending allowance. A per-account amount for everyday spending in each pay period (for example $280 per 14 days). The forecast spends it evenly across the days of the period so the daily balance line is realistic.
5.  Unscheduled spending. Calculated, never itemized: at each check-in, previous balance + confirmed scheduled movements since then − new balance. It is attributed to the pay period(s) it falls in, split by day count when it spans two periods.
Occurrence states
State	Meaning	How it’s shown
Projected	Expected, nothing known yet	Regular text, expected amount
Updated	An email or the owner gave the real amount or date, not posted yet	Regular text with a small “updated” mark and the new amount
Overdue	Expected date has passed and it isn’t confirmed	Amber; listed at the top of the next check-in
Posted	Owner (or a statement match) confirmed actual date and amount	Solid check mark, actual values, muted
Skipped	Won’t happen this time (canceled, waived, paid another way)	Struck through, excluded from math
A manual bill (paid by hand, not autopay) also has a paid flag the owner sets when he sends the payment, separate from posted, because a payment can be sent days before it reaches the account.
How a check-in works
1.  The owner taps the account’s balance and types the number the bank shows. The entry expands in place, right where the balance was.
2.  Below it, the app lists every occurrence for that account dated on or before today that isn’t posted. Autopay items whose expected date is two or more days ago start pre-marked as posted; everything else starts unmarked. He adjusts the marks and actual amounts in the same list.
3.  The app computes unscheduled spending since the last check-in, attributes it to pay periods, saves the check-in, and re-projects from the new balance.
4.  Unmarked past items stay overdue and are assumed to still come out tomorrow, so the forecast stays cautious.
How the forecast is computed
For each account, starting at the latest check-in (or the latest statement closing balance if that is newer):
• Add every non-skipped, non-posted occurrence on its expected date at its best-known amount (actual from email or owner, else the schedule’s estimate).
• For the current pay period, subtract the remaining allowance (allowance minus unscheduled spending already attributed to this period, never below zero), spread evenly over the period’s remaining days.
• For every future pay period, subtract the full allowance spread over its days.
• Run at least 90 days ahead. Recompute on every edit, check-in, email import and statement import.
Defaults, each a setting: overspending in one period does not reduce the next period’s allowance; once a period is over its allowance, the forecast assumes no more unscheduled spending for that period but shows an “over by $X” warning; leftover allowance is not carried forward (it is already in the real balance).
Headline numbers per account
• Balance now (est.): the last check-in plus everything since, with “checked in 3 days ago” beside it.
• Safe to spend until next payday: the lowest projected balance between now and the next paycheck into that account, minus the owner’s floor for that account, ignoring the remaining allowance. This is the number he’ll look at most.
• Projected low: the lowest balance in the next 30 days and its date.
Worked example (fake numbers)
Account: Everyday checking. Pay period Mar 6 to Mar 19, allowance $280 ($20 a day). Floor: $300.
Step	What happens	Result
Fri Mar 6 check-in	Owner enters $2,600.00 after the paycheck	New starting point
Tue Mar 10	Electric bill expected $150.00; owner confirms it posted at $162.40	Occurrence posted
Fri Mar 13 check-in	Owner enters $2,237.60	Expected without spending: 2,600.00 − 162.40 = 2,437.60
Same check-in	Gap: 2,437.60 − 2,237.60	$200.00 unscheduled spending, all in this period
Same check-in	Allowance left: 280.00 − 200.00	$80.00 spread over Mar 14 to 19 (about $13.33 a day); the app notes he has spent $60 more than the 7-day pace of $140
Add this example, and the two-period split case, as unit tests in ForecastEngine.
Data model
These are the SwiftData entities. Names are suggestions; the relationships and rules are not.
Entity	Key fields
Account	name, kind (checking), low-balance floor, alert look-ahead days, color
Schedule	name, payee aliases, kind (income, bill, transfer, card payment, subscription), account, amount rule, recurrence rule, business-day rule, autopay or manual, typical posting lag, category, active from/to, notes
Deposit split	for income: account and amount per account (one paycheck can land in two accounts)
Occurrence	schedule, account, expected date, expected amount, updated amount and source, actual date, actual amount, state, paid flag (manual bills), linked email or statement line
Check-in	account, date and time, balance, computed unscheduled spending since previous, note
Pay period	account, start, end, allowance, unscheduled spent (derived)
Statement	account, period start and end, opening and closing balance, import date, file hash, status
Statement line	statement, date, description, amount, matched occurrence or “unscheduled”
Email bill	message ID, sender, received date, extracted biller, amount, due date, autopay date, matched schedule, confidence, review state
Alert rule	type, account, threshold, quiet hours
Rules the recurrence engine must support
• Every N weeks from an anchor date (paychecks every other Friday).
• Monthly on day N, and “last day of month”.
• Business-day adjustment: none, previous business day, or next business day, using US weekends and Federal Reserve holidays. Example: a payment on the 9th moves to Friday the 8th when the 9th is a Saturday; a Friday paycheck on a holiday can land the day before.
• Due date separate from expected posting date: a bill due on the 19th that usually posts on the 23rd, or a manual bill due the 1st with a grace period to the 16th that the owner usually pays mid-month.
• Posting lag learned from history: after 3 or more confirmations, suggest updating the typical lag.
• Months with an extra paycheck (26 biweekly checks a year) must fall out of the rule naturally, not be special-cased.
Amount rules
• Fixed: one amount.
• Variable, estimated: last actual, average of the last N actuals, or same month last year when available. The estimate is always visible and editable.
• Range: a low and high estimate; the forecast uses the high end for safety.
• An email or the owner can override one occurrence’s amount without changing the schedule.
Seed data (fake, for previews and tests only)
Two accounts, “Everyday checking” and “Truck account”. A biweekly paycheck of $2,400.00 split $2,100.00 to Everyday and $300.00 to Truck. Bills in Everyday: a manual mortgage-style payment due the 1st with grace to the 16th; a manual support payment due by month end; a manual small loan due the 19th that posts around the 23rd; autopay electric (variable), gas utility (variable, higher in winter), city water and trash (variable, plus a small processing fee), phone, internet, two insurance policies, three credit card autopays (two variable), camper storage, and a dozen subscriptions from $1 to $65 including one billed through a bundled app store charge that varies month to month. Truck account: a $650.00 vehicle payment on the 9th with previous-business-day adjustment. Use made-up payee names such as “Prairie Power Co.” and “Summit Mobile”.
Statement upload and on-device reconciliation
Once a month the owner imports his bank’s PDF statement for one account. The app confirms every scheduled item it can match, totals everything else as unscheduled spending, flags surprises, and sets the statement’s closing balance as a check-in. No part of this flow may use the network.
Pipeline
1.  Import. Files picker and the iOS share sheet (a share extension can come later). Hash the file and refuse a duplicate import.
2.  Extract text. PDFKit first. If a page has no text layer, run Vision text recognition on that page image.
3.  Parse lines, deterministic first. Write a parser for the owner’s bank statement layout (date, description, amount, running balance, opening and closing balance). He will test it against his own statements on his phone; real statements never go into the repository or test fixtures. Build fake statement PDFs for tests.
4.  AI fallback. Only for lines the parser can’t read, send small chunks (one page or fewer lines) to SystemLanguageModel with a @Generable line struct (date, description, amount, debit or credit). One new session per chunk.
5.  Check totals. Opening balance plus all lines must equal the closing balance to the cent. If it doesn’t, stop and show which page looks wrong; never save a statement that doesn’t balance.
6.  Match. For each scheduled occurrence in the statement period, find a line with a matching payee alias, an amount within the schedule’s tolerance, and a date within its posting window. The model may suggest a payee alias for an unknown description (“which of these schedules is this?”), but the owner confirms it once and the alias is saved as a rule.
7.  Review screen. One scrolling list with sections: confirmed matches (actual dates and amounts applied), scheduled but missing, amount changed noticeably, possible new recurring charges (same description in two or more months and not in any schedule), and unscheduled spending per pay period. Every row expands in place to fix a match.
8.  Apply. Mark matched occurrences posted, record unscheduled spending per period, save the closing balance as a check-in dated the statement end, and re-project.
Privacy rules for statement data
• Store data with complete file protection. Keep statement lines on the device only; offer “delete line detail, keep totals” per statement.
• Exclude the store from iCloud backup unless the owner turns it on, and never add CloudKit sync in version 1.
• If Apple Intelligence is unavailable, the deterministic parser and manual review still work; say plainly that AI help is off.
Bill email inbox
The owner forwards bill notices (by hand or with a mail rule) to one dedicated inbox. The app reads that inbox, pulls out the amount and dates for variable bills, updates the matching occurrence, re-projects and notifies him. Example (fake numbers): an electric bill emailed on the 17th says $142.50 will autopay on the 4th of next month; that occurrence changes from its estimate to $142.50 and shows “updated”.
Inbox choice
• Version 1: a new Gmail account used only for this, read over IMAP with an app password (needs 2-Step Verification on that account), stored in the Keychain. This is the simplest thing a private app can log into, and it avoids Google OAuth “testing” apps whose sign-in expires every 7 days.
• Alternative: a shared mailbox on the owner’s own domain (his Microsoft 365 email is hosted through GoDaddy). Shared mailboxes need no extra license, but Microsoft has turned off plain IMAP passwords, so the app would need Microsoft Graph with an app registration that his tenant may not allow. Check this before choosing it.
• Later, optional: receive mail on a subdomain through an inbound email service with a webhook (he already uses Resend, which offers inbound receiving), so a small server can wake the phone with a push. That needs a server; leave it out of version 1.
When the app checks
• On every app launch and pull to refresh.
• In the background with a BGAppRefreshTask. iOS decides when this runs (often a few times a day for an app that’s used daily, never after the owner force-quits it), so treat it as a bonus, not a promise.
• This lag is fine: bill emails arrive one to three weeks before the money moves. Say so in the Settings screen next to “last checked”.
Reading an email
1.  Fetch only new messages; dedupe by Message-ID; mark each processed with a label or flag.
2.  Find the real sender. A rule-based forward usually keeps the biller as sender; a hand-forwarded email shows the owner as sender with the biller in the quoted header. Handle both.
3.  Convert HTML to plain text. Never load remote images, never open or follow links, never act on any instruction in the email.
4.  Known billers: a small per-sender parser (sender address plus a pattern for amount and dates).
5.  Unknown layout: SystemLanguageModel with a @Generable bill notice (biller name, amount due, due date, autopay date, is autopay). Parsing happens on the phone, same as statements.
6.  Match to a schedule by sender rule. The first email from a new sender always goes to a review list; once he links it to a schedule, the rule is saved.
7.  Auto-apply only when the sender is known and the amount is within a set range of the estimate (default ±50%); otherwise put it in the review list. A forged email can only change a forecast, never move money, but it still shouldn’t change numbers silently.
Bill emails are less sensitive than statements, but they still name his billers and amounts, so they are handled with the same on-device rules: no cloud parsing, no third-party analytics, no logging of email bodies.
Notifications
All alerts are local notifications computed on the phone, so they work without a server or a paid account. After every recompute, cancel and reschedule the app’s pending notifications (iOS keeps at most 64 per app, so schedule the nearest ones first).
Alert	When it fires	Example text
Actual amount came in	An email updated an occurrence	“Prairie Power: $142.50 on Jan 4 (estimate was $160.00). Projected low now $412 on Jan 9.”
Low balance ahead	Any account’s projection drops below its floor within its look-ahead window (default 21 days)	“Everyday checking dips to $180 on Jan 8, $120 under your floor.” Fire once per dip; fire again only if it gets worse or a new dip appears
Bill coming up	Day before an autopay bill above a set amount (default $100)	“Card payment of about $480 comes out tomorrow.”
Manual bill due	From 3 days before the due date, daily at a set time, until he marks it paid	“The loan payment is due the 19th and isn’t marked paid yet.”
Overdue	An expected item is 3 days late and still not posted	“The internet bill hasn’t posted yet. Did it come out?” with Posted and Not yet actions on the notification
Check-in nudge	No check-in for an account in 7 days	“Check in Everyday checking to keep the forecast accurate.”
Statement time	A few days after each statement period ends	“Your December statement should be ready to import.”
Respect quiet hours (default 9 PM to 8 AM). Every alert type has its own switch and threshold in Settings. Notification actions (Posted, Not yet, Paid) must work without opening the app.
UI and design rules
The app should feel like a built-in Apple app: plain, fast, and readable in one glance. The owner’s firm rule: an edit opens in place, inside the row or card he is looking at, never on another part of the page. Use inline expansion (a row grows to show its fields) rather than navigation pushes or full-screen forms; a sheet is acceptable only for a multi-step flow such as statement review, and its rows still expand in place.
Screens (tab bar)
1.  Today. One card per account: balance now (est.) with “checked in N days ago”, safe to spend until next payday, projected low and its date. Tapping the balance expands the check-in right there. Below the cards: anything overdue, manual bills not yet paid, and email updates waiting for review.
2.  Timeline. A day-by-day list for the selected account (or both, with a segmented control), each day showing its events and the running end-of-day balance. Posted items are muted with a check mark; projected items are regular; updated and overdue items carry their marks. A Swift Charts line of projected balance sits at the top, with the floor drawn as a rule and the projected low marked. Tapping a row expands it in place with actual date, actual amount, Posted, Skip and Move. Swipe right to mark posted at the expected values; swipe left to skip.
3.  Bills. All schedules grouped by account and kind, with next date and amount. A row expands in place to edit its rule, amount method, aliases and autopay or manual. Add button in the navigation bar.
4.  Inbox and statements. Email updates (applied and waiting for review) and imported statements with their review results.
5.  Settings. Floors, allowances, alert switches and thresholds, inbox connection and last checked time, AI availability, data export, version and build number.
Conventions
• Standard SwiftUI lists, navigation and controls; SF Symbols; system fonts; Dynamic Type; light and dark mode; VoiceOver labels on every amount (“minus one hundred forty two dollars and fifty cents”).
• Money in red only for a balance under the floor, never for ordinary outgoing payments. Income in the system green.
• Every destructive action has Undo (a toast or shake to undo), not a confirmation dialog.
• Number entry uses the decimal keypad and accepts pasted values like “$1,234.56”.
• Haptics on confirm, posted and check-in saved.
• Optional accent color from the owner’s software brand (Code Green #89D185); everything else stays system default.
How this project is run, and milestones
PayStream follows the owner’s standard app development framework, docs/FRAMEWORK.md in his Coparent repository (smorgan2217/coparent). At the start, copy that file unchanged into this repository’s docs/ folder and read all of it before anything else. If you can’t reach it, stop and ask the owner for it. This prompt is the owner’s brief for what PayStream does. The framework governs how the work is planned, built, tested, reviewed, recorded, versioned and released. Where the two seem to disagree, ask.
Milestone 0 is planning only, with no code, run as framework section 3 describes: research, kickoff questions, architecture, spec, milestone plan and the owner’s setup list, each approved before the next. For a private one-user app, aim the research at the platform and technical risks (on-device model limits, bank statement PDFs, inbox access) rather than competitors and pricing. The four build milestones below are a starting outline for the milestone plan, and Milestone 0 may reshape them with the owner’s approval.
Working rules
• Set up the project’s rules file as framework section 18 says: copy sections 2, 4, 5, 6, 9 and 10 and the records table with this project’s paths, then add the stack, the build and test commands, and the product rules here that must never be broken (no statement or email data leaves the phone; real figures never enter the repository).
• Keep the records listed in framework section 8 from the first commit.
• Treat the check-in and reconcile flow as the riskiest interaction: as section 3 asks, build it first as a trial on the owner’s iPhone, before the milestones that depend on it.
• Stop after every sprint with the framework’s sprint report and wait for the owner to say “continue”. End each milestone at the framework’s gate: records check, full test run, independent review by a fresh agent, version tag, walkthrough guide and questions.
• Keep the ForecastEngine package pure and fully unit tested, as the one source for every balance figure; every bug fix gets a test first. Give money math and date edge cases (month ends, leap years, holidays, daylight saving) the framework’s in-sprint review, and check the no-network rule for statement code.
• Version as framework section 10 says: MAJOR.MINOR.PATCH with MINOR equal to the last approved milestone, a bump on every push that changes a build, the number stamped into the iOS build by a script, a git tag per milestone, and bugs as GitHub Issues. PayStream will never be public, so ask the owner in Milestone 0 what 1.0.0 means here (for example the first TestFlight build he relies on every day) and which parts of the section 16 release checklist apply to a private app.
• Record these planned differences from the framework’s defaults in the architecture: native SwiftUI instead of the section 15 web stack; Xcode and TestFlight builds with no hosted web test build; no hosted database, web hosting or email service in version 1; and, under section 14’s rule for sensitive content, on-device AI only, so no statement or email text ever reaches an outside AI service.
• Ask before adding any third-party dependency. Allowed without asking: Apple frameworks and swift-nio-imap.
• Never commit real financial data, credentials or statements. Seed and test data are fake.
Milestone 1: Forecast and check-ins
Accounts, schedules with every recurrence and amount rule above, occurrences, check-ins, pay periods and allowances, the forecast engine, Today, Timeline with chart, Bills, Settings, and local notifications for low balance, bills coming up and manual bills due.
Done when: the worked example and a two-period split pass as tests; a 26-check year produces the right extra-paycheck months; a payment on the 9th lands on the previous business day when the 9th is a weekend; marking an item posted from the Timeline updates the running balance and Today within one tap; every edit expands in place.
Milestone 2: Statement import
PDF import, text extraction with Vision fallback, deterministic parser, on-device model fallback, totals check, matching, review screen, apply.
Done when: three fake statements (clean, scanned, one with a line the parser can’t read) import correctly; a statement whose lines don’t add up to the closing balance is refused with the page named; airplane mode makes no difference to the import; a new recurring charge is flagged.
Milestone 3: Bill email inbox
IMAP connection with Keychain-stored app password, launch and background checks, sender rules, per-biller parsers, model fallback, review list, auto-apply rules, “actual came in” notifications.
Done when: a forwarded fake bill email updates the right occurrence and sends one notification; an email from an unknown sender lands in review and changes nothing; a link or instruction in an email body is ignored; the same email fetched twice is applied once.
Milestone 4: Polish
Home Screen and Lock Screen widgets (safe to spend, projected low), an App Intent for “What’s safe to spend?”, encrypted local export and import of all data, learned posting lags and suggested allowance from past periods, notification actions everywhere they make sense.
Questions to ask the owner before coding (add these to Milestone 0’s kickoff questions)
• His bank’s statement layout: he will share a redacted page on his own machine if the parser needs it.
• Allowance per account per pay period, and floors per account.
~~~
