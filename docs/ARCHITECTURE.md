# PayStream: architecture

Status: **approved by Seth, 17 Dec 2026**, with his notes of the same day written in. Locked; it changes only through the change process.

## In short

One native iPhone app, no server, no account. All the money math sits in one tested package that knows nothing about screens or storage. Statements are kept apart from everything else and can't be read while the phone is locked. Nothing about your money leaves the phone; the only network use is fetching bill emails.

## Stack

| Part | Choice | Why |
| --- | --- | --- |
| Language and screens | Swift 6, SwiftUI, Swift Charts | Native feel, and the only way to reach Apple's on-device model |
| Runs on | iOS and iPadOS 26.0 and later | The on-device model and table reading start there |
| Storage | Two protected, versioned files (`BookStore` package) | Changed from SwiftData on 17 Dec 2026, with Seth's approval: the figures are small, the engine's model needs no database copy, and the saving code is tested on every push |
| Money math | `ForecastEngine`, a local package | One source for every balance; tested on its own in seconds |
| Statement reading | PDFKit, then Vision, then Apple's on-device model | Yours have selectable text, so PDFKit should do nearly all of it |
| Bill email | Microsoft Graph over Apple's own networking | See "Bill inbox" |
| Alerts | Local notifications | No server needed |
| Outside packages | **None** | Everything needed is in Apple's frameworks |

## How the code is arranged

| Piece | Holds | May not touch |
| --- | --- | --- |
| `ForecastEngine` (package) | Dates, holidays, repeating rules, forecast, check-ins, safe to spend, funding | Screens, storage, network |
| `BookStore` (package) | Reading and writing the forecast store, its versions and their upgrades | Screens, network |
| `StatementReader` (package) | PDF text to checked lines, matching | Network |
| `BillReader` (package) | Email text to amount and dates | Network; it is handed text |
| `OnDeviceModel` (package) | The only file that may use Apple's model | Any remote model |
| App | Screens by feature (Today, Timeline, Bills, Inbox, Settings), storage, alerts, mail | Working out a balance itself |
| Widgets (Milestone 6) | Reads a small summary the app writes | The stores |

`scripts/check-rules.sh` runs with the tests and fails if a package imports something it may not, if a remote model's name appears anywhere, or if a PDF or secret is about to be committed.

**Dates** are plain calendar dates (year, month, day), never moments in a time zone, so daylight saving and travel cannot shift a bill. **Money** is whole cents.

## Data model

Built on the brief's table. Changes for what Seth asked on 17 Dec are marked **new**.

| Entity | Main fields |
| --- | --- |
| Account | Name, color, floor, alert window, order, **new** role (everyday, bills, spending), **new** open and closed dates |
| Allowance | **new** Account, amount per pay period, from and to dates. Any account can have one; today only the main account does |
| Pay calendar | **new** Normal payday and interval, first day of the pay period, holiday rule |
| Schedule | Name, payee names, kind, amount rule, repeat rule, business-day rule, autopay or manual, posting lag, active dates, notes |
| Schedule home | **new** Which account a schedule uses, from which date, so a bill can move accounts without losing its history |
| Deposit split | Income schedule, account, fixed amount or "the rest", **new** from-date and state (planned, requested, confirmed) |
| Occurrence | Schedule, account, expected date and amount, updated amount and source, actual date and amount, state, paid flag, link to its email or statement line |
| Check-in | Account, date, balance, unscheduled spending, the occurrences that balance already included |
| Renewal | **new** Name, what it is for, expiry date or last time it worked. Never the secret itself |
| What-if plan | **new** A name and a list of changes (accounts, splits, bill moves). Kept apart; never used for live figures or alerts |
| Email bill, sender rule | As in the brief |
| Alert rule, alert sent | Type, account, threshold, switch; what was sent, so nothing repeats |
| Statement, statement line | As in the brief, in the statement store |

From-dates are what make the accounts flexible: adding a spending account, moving the bills and changing a deposit are dated facts, so the past stays true and the future forecasts correctly.

## Storage, protection and backup

| Store | Holds | Protection |
| --- | --- | --- |
| Forecast | `Book/book.json`: everything except statement lines (Sprint 2.2) | Encrypted; readable after the first unlock following a restart, so alerts and email checks work |
| Statements | Statement lines (Milestone 4) | Complete: unreadable while the phone is locked |

- The two link by id. Deleting statement detail keeps the totals.
- Both stay out of iCloud backup unless switched on. There is no CloudKit sync.
- Encrypted export and import arrive in Milestone 2, the first that holds real figures: one file, locked with a passphrase only Seth knows. If it is forgotten, the file can't be opened.
- Storage changes are numbered and tested against a saved copy of the older version. Version 0 is the Milestone 1 trial file, version 1 is Sprint 2.2's.
- A file is written whole, at once, so a crash leaves the old one. Every change is saved before it shows on screen; if the save fails, nothing changes and the screen where it happened says so.
- A file that can't be read, or comes from a later version, is never replaced. The app shows what is wrong and saves nothing until it is sorted out.
- The mail sign-in is kept in the Keychain on this device only.

## Bill inbox: Microsoft 365 is now the better choice

Seth confirmed an app registration is possible on his idlefalse domain. That changes the recommendation from the research.

| | Microsoft 365 shared mailbox | Gmail |
| --- | --- | --- |
| Address | Your own domain | A new Google account |
| Code to write | Small: ordinary web requests; Microsoft can return the email as plain text and list only what is new | Larger: a mail client for an older protocol |
| Sign-in | Microsoft's own page, then renewed quietly. Documented to last 90 days between uses | A 16-character app password |
| Access it grants | **Read access to every mailbox you can open there**, not only the bills one | Only that inbox |
| Main risk | Some developers report being asked to sign in far more often | Google calls app passwords "not recommended" |

**Chosen: Microsoft 365, read-only (Seth, 17 Dec 2026).** The app will only ever ask for the one address. The wider access is the real cost: anyone with the unlocked phone's sign-in could read your other idlefalse mail, including app support mail. Gmail stays the fallback. The address is fixed in one place and a test fails if the app can ask for any other mailbox. Milestone 5 starts with a short trial on the phone; mail sits behind one interface, so switching costs days, not a redesign.

Nothing in the mailbox is changed. The app keeps its own list of what it has read.

## On-device AI

Only for a statement line or an email the ordinary reader can't handle. It works in small pieces, returns typed fields, never does arithmetic, and may refuse. Anything refused or doubtful goes to a review list. The app works fully with it off.

## Personal data and outside services

| What | Why | Where it goes |
| --- | --- | --- |
| Accounts, bills, balances, check-ins | The forecast | Stays on the phone |
| Statement lines | Matching and spending totals | Stays on the phone, stronger protection |
| Bill emails | Amounts and dates | Come from the mailbox to the phone. The app keeps the amount, dates and sender, not the body |
| Mail sign-in | Reading the bills mailbox | Keychain; sent only to Microsoft |

No analytics, crash reporting, advertising or other outside service.

## Builds, versions and testing

- Written in Claude Code. The engine is compiled and tested wherever the work is done; the app is compiled, tested and photographed in a simulator by GitHub Actions on a Mac, or on Seth's Mac. Installed from Xcode. TestFlight is a convenience only: its builds stop after 90 days.
- Bundle ID `com.idlefalse.paystream`, checked against the old app before first use so it can never open the old data.
- The version lives in one file. A script stamps version, date and commit into the build, shown in Settings > About.
- Tests: the packages on the Mac on every change; main paths in the simulator; a numbered list for the real phone (model, alerts, background checks, feel, VoiceOver, largest text).

## Differences from the framework's defaults

| Framework | Here |
| --- | --- |
| React, Capacitor, web version | Native SwiftUI |
| Supabase, hosting, Resend | None |
| Hosted test build on every push | The build on Seth's iPhone |
| Access tests | Tests that statement code has no network and no remote model is used |
| Smoke tests at phone and desktop sizes | Simulator at iPhone 16 Pro Max size, plus a small iPhone |
| Accounts and account deletion | None; "Erase everything" in Settings |

## Later, with room left for it

| Later | What makes it possible |
| --- | --- |
| Instant bill emails through a small server | Mail is behind one interface |
| Credit card tracking | Accounts have a role |
| Sync between iPhone and iPad | The app already runs on both; stored records have fixed ids and dated changes |
| Mac | The engine has no screens in it |
| Sharing a PDF straight from the bank app | `StatementReader` is its own package |

## Change log

- 17 Dec 2026: first version, approved with notes: Microsoft 365 chosen, iPad added, renewals page added, GitHub Actions used to build the app.
