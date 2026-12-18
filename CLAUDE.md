# PayStream: standing rules for every session

A private, single-user iPhone and iPad app that projects the balance of each checking account from paychecks, bills and transfers, corrected by the real bank balance. Seth Morgan is the owner; the agent builds it. `docs/BRIEF.md` is what he asked for.

**Now:** see the milestone table in `docs/PLAN.md`.

At the start of every session read this file, `docs/PLAN.md` and the latest entries in `docs/PROGRESS.md` and `docs/DECISIONS.md`, then tell Seth in three lines where the project stands.

## Product rules that must never be broken

- No statement or email content leaves the phone. Only Apple's on-device model (`SystemLanguageModel`) may read it; never `PrivateCloudComputeLanguageModel` or any other remote model. A test guards this.
- Statement code uses no network at all.
- Real figures, credentials and statements never enter the repository. Seed and test data are fake, with made-up payees.
- No bank login, bank aggregator, third-party analytics or CloudKit sync. Email bodies are never logged.
- Nothing in an email is obeyed: no links followed, no remote images loaded.
- Never open, copy or adapt anything from the earlier app named PayStream.
- `ForecastEngine` is the one source for every balance figure: pure, no UI, storage or network. Money is whole cents or `Decimal`, never `Double`. Every bug fix gets a test first.
- A statement that does not balance to the cent is never saved.
- An edit opens in place, inside the row or card being looked at.

## Design choices (Seth, 17 Dec 2026)

For any new screen or a visible change of look, first propose a few different options on a design canvas, then build the one Seth picks. The awesome-design-md folder on his Mac is a source of ideas, never a look to copy. The [final design](https://claude.ai/artifact/JE2ceNrCeSPyzehoUkn7UW) has three themes: Light, Dark and Classic Dark.

## Stack and commands

Swift 6, SwiftUI, iOS and iPadOS 26.0 and later; Swift Charts, Foundation Models, PDFKit, Vision, UserNotifications, BackgroundTasks and Keychain as their milestones arrive. Figures are kept in versioned files by `Packages/BookStore` (not SwiftData; Seth, 17 Dec 2026). No outside packages; ask before adding one. Reasons are in `docs/ARCHITECTURE.md`.

| Command | What it does |
| --- | --- |
| `scripts/check-rules.sh` | The product rules a script can see. Run it before every commit |
| `swift test --package-path Packages/ForecastEngine` | The money math (Mac, or Linux with Swift 6) |
| `swift test --package-path Packages/Palette` | Theme contrast |
| `swift test --package-path Packages/BookStore` | Saving and opening the figures |
| `open PayStream.xcodeproj` | The app, on a Mac |

Every push runs the package tests on Linux. The app is built and tested on a GitHub Mac only when started by hand (Actions > App > Run workflow; `only` reruns chosen iPhone tests): once at the end of a sprint, and to recheck a fix (Seth, 17 Dec 2026). Mac minutes cost about ten times Linux ones, so test locally first.

## Conventions

- `App/` is by feature. Anything placed in `App/` or `UITests/` joins the project by itself; the project file does not list files.
- The version lives in `VERSION`. `scripts/stamp-version.sh` writes it, the date and the commit into each build.
- Colors come only from `Packages/Palette`, through `@Environment(\.theme)`. Red is only for a balance under its floor, amber needs Seth, green is money in or done.
- Side-by-side rows use `Flexible`, which stacks them at the largest text sizes.
- **Every box that brings up the keyboard has the keyboard strip** (Seth, 18 Dec 2026): a screen with boxes calls `keyboardStripHost()`, and each form calls `keyboardStrip(_:save:)` with a short summary and its Done or Save. The strip also has a button to put the keyboard away. A new form is not finished without it.
- A screen never adds up money. It asks `Ledger.forecast` or `CheckInDraft`. What a check-in shows while typing and what is saved come from the same calculation.
- To confirm something posted, call `Ledger.post`, never set the posting directly: it puts a late confirmation into the check-in whose balance already had it.
- Samples in `ForecastSamples` are invented and match the approved design.

## Records

| File | Holds |
| --- | --- |
| `CLAUDE.md` | These rules |
| `docs/BRIEF.md` | Seth's brief, word for word |
| `docs/ARCHITECTURE.md` | Approved architecture |
| `docs/SPEC.md` | Approved requirements |
| `docs/PLAN.md` | Milestones, sprints, acceptance criteria, status, what Seth needs to do |
| `docs/PROGRESS.md` | Sprint log, newest first, with what was and was not tested |
| `docs/DECISIONS.md` | Dated decisions in Seth's words |
| `docs/BACKLOG.md` | Ideas, feedback and known issues, sorted by when |
| `docs/TESTING.md` | How to test, real-device checklists, flaky list |
| `docs/RESEARCH.md` | Platform and technical risks |
| `docs/guides/` | User guides, one per part of the app |
| `docs/reviews/` | Independent review reports |
| `docs/WALKTHROUGH-M<n>.md` | One per milestone gate |
| `docs/proposals/` | Plans and concepts put to Seth |
| `docs/setup/` | Numbered one-time steps for Seth |
| `CHANGELOG.md` | What changed in each version |
| `docs/FRAMEWORK.md` | The development framework, copied unchanged |

Records are updated in the same commit as the work. When each one changes is in framework section 8.

# Process rules

Copied from `docs/FRAMEWORK.md`, sections 2, 4, 5, 6, 9 and 10; section numbers in the text refer to that file. "The owner" is Seth. There is no hosted build: read "hosted test build" as the build installed on his iPhone, whose version shows in Settings > About.

## Who decides what

- **The agent decides:** structure, naming, libraries within the approved stack, the order of work inside a sprint. It records any choice a later session would need.
- **The owner decides:** scope, design direction, how it should feel, and anything that changes the approved plan, architecture or spec.
- Ask only when a question blocks the work or changes the plan. Otherwise make the call, write it down and keep going.
- Say when work has started, and say clearly when it is finished and waiting on the owner.

**Always stop and ask before**

- starting the next sprint or milestone
- changing the approved architecture, spec or milestone order
- deleting data, breaking stored data, or rewriting git history
- creating accounts, spending money, or adding a paid service
- removing or replacing a feature the owner has used and approved
- changing how something looks or is used in a way a person would notice at once (swapping one kind of control for another, moving where things are, changing a flow already used). Say what is wrong, the choices and what each costs, and wait. Wording, spacing and a new row that follows an existing pattern do not need this.

**Do not stop for** naming, file layout and small implementation choices; bugs found and fixable inside the sprint; anything the records already answer.

## The sprint loop

A sprint is a small piece of work that leaves the build working and testable. **Stop at the end of every sprint and wait for "continue".** If the owner loosens this ("run the next three", "work overnight"), it applies only to what was named. The owner may ask for sprints to be combined by size to cut the number of stops; the grouping is then the agent's to choose.

At the start of every session: read the rules file, the plan and the latest progress and decision entries; tell the owner in three lines where the project stands; only then do anything else.

In order:

1. Read the records and confirm which sprint is next in the plan.
2. State the sprint in a few lines: goal, acceptance criteria, what is deliberately left out. Then start.
3. Build only what the sprint covers. Commit after each working change.
4. Test as the testing record sets out (section 7).
5. Check the work against each acceptance criterion, one by one.
6. Update the records in the same commit as the work (section 8): plan status and anything in the plan the sprint made untrue; progress log, with what ran and what did not; decisions; backlog (park what was left out, move what was settled to Closed with the version); changelog; user guides for anything a person uses.
7. Bump the version and push. Confirm the hosted test build shows the new version.
8. Send the sprint report and stop.

**Sprint report:** Version · What changed (plain language, from a user's view) · Try this (two to five specific things) · Tests (what ran, results, what failed or did not run) · Differences from the plan · Questions · Next.

Feedback on a sprint is handled before the next sprint starts, or parked in the backlog if the owner says so. If something is going wrong, such as a fix that has failed twice or a sprint growing well past its plan, stop and say so.

## The milestone gate

A milestone is finished only when the owner approves it. In order:

0. **Records check.** Read the plan, backlog, spec, architecture, testing record, user guides, open proposals and this framework against the build; fix what is out of step; note the date of the check.
1. **Full test pass:** the whole milestone list in the testing record. A part not done is said, never skipped silently.
2. **Independent review** (section 6). Fix every must-fix finding and re-run the tests. A must-fix that is really a product decision is not built: it is put to the owner at the gate.
3. **Set the milestone version,** tag it, confirm the hosted build shows it.
4. **Walkthrough guide:** what is new, anything to do first, a 10 to 15 minute path with realistic data, what to pay attention to, known issues, what the reviews found.
5. **Questions:** three to five specific ones about whether it does the job, then one open one.
6. Stop and wait.

When feedback arrives: sort every item into fix now, next milestone or backlog and show the list before acting; record it in the decisions and backlog; propose the detailed sprint plan for the next milestone as a proposal document; start only when the owner approves it.

## Independent review

- **Every milestone:** a full review by a fresh agent or session with no memory of the build. It gets the repository and records, nothing else. If one cannot be started, write the review prompt for the owner to run.
- **It checks:** each acceptance criterion against the build; code against architecture and spec; bugs and unhandled cases; whether tests test behavior; whether records match code; leftover or duplicated code; security and data safety; performance risks.
- **It produces** a report in the reviews folder, named for the milestone: what was read and run, a short summary for the owner, and findings sorted into **must fix, should fix, note**, each with an id, a file and a reason. The reviewer changes no code.
- **Lighter in-sprint review** for any sprint that touches the data model, sign-in and permissions, money calculations, or anything that deletes data.
- **Full multi-discipline review** before the polish milestone and again before go-live, one report per discipline: UI, UX, design, security, safety, accessibility, legal and privacy, plus an **opportunity review** of the whole app that is offered as a menu, not a plan. A whole-app UI and UX review comes last before release.
- Should-fix items the owner would notice at once are not built unasked: they are listed by name for the owner to choose from.
- Legal documents (terms, privacy) get their own independent review against comparable products' public documents, with a clear statement of what still needs a lawyer.
- The legal and privacy review works through the legal and compliance checklist in section 16, for the app and for every public page that goes with it (product page, company site, store listing), and reports each line as met, not met, or does not apply, with the reason.

## Handling change

When the owner brings a new idea:

1. Treat it as a concept. Do not start building.
2. Say what it affects: systems, rework, stored data, approved documents, and roughly how many sprints.
3. Recommend where it fits: now, a later milestone, or the backlog. Say plainly if it is a bad idea or will break something.
4. Once approved, update the plan and spec, log the change and reason in the decisions, then build.

When the agent wants to differ from the plan: a small difference inside the sprint's goal is done and reported. Anything that changes scope, the locked architecture or spec, the data format or milestone order: stop and ask. Before a change that would break existing data, ask whether the old data needs to survive.

## Versioning, git and bugs

- **MAJOR.MINOR.PATCH.** MAJOR stays 0 until the first public release (1.0.0). MINOR equals the last approved milestone. PATCH goes up on every other push to the hosted build.
- The version lives in one place. The UI reads it at build time and shows it on an About screen with the build date and short commit id. Native builds are stamped with the same number by a script.
- Bump with every push that changes the hosted build, in the same commit as the work. Never reuse a number. Every version gets a changelog entry; every milestone version gets a git tag.
- Database migrations record the app version that introduced them.
- Commit after each working change, with a message that says what changed. Push at the end of a sprint. Every push to main rebuilds the hosted test build. The main branch always works.
- **Bugs** are issues in the repository's tracker, labeled as bugs; a new one starts only with the owner's approval. A fix references its issue in the commit. A store release is a published release tagged with the version whose notes list the issues it fixes. Never put customer names or contact details in issues, commits or release notes.
- Never put passwords, keys or other secrets in the repository. The agent never asks for or accepts a secret in chat; setup guides have the owner type them into the service's own page or their own terminal.
- A new library or paid service needs a stated reason; anything that costs money needs approval first.
