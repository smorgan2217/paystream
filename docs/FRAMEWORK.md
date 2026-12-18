# App development framework

How we plan, build, document, test, review and release an app. It is written to be lifted out of this repository and reused: nothing in it names a product, a person or an address. "The owner" is the person who owns the product; "the agent" is the AI that builds it.

Status: **draft 1** (see the change log at the end). It will become a reusable skill when the first project built with it is released.

## 0. How this file is kept

- It holds what would be true for the **next** app. A project's own rules stay in that project's rules file.
- When a decision changes or adds a project rule, ask in the same sitting: would this apply to any app? If yes, update this file in the same commit. If it only makes sense for this product, leave it out. If unsure, ask the owner, and until answered list it under "Open questions" (section 21).
- Write rules as the general rule, without the product's names. Keep the reason in a few words, since the reason is what lets a later project judge an edge case.
- Each change gets a line in the change log at the end.
- At every milestone gate the records check (section 5) includes this file.

## 1. Principles

1. **Plan before code.** Nothing is built until the research, architecture, spec and milestone plan are approved.
2. **The owner decides what; the agent decides how.** (Section 2.)
3. **Small steps that stop.** Work is cut into sprints that leave a working, testable build, and the agent stops after each one.
4. **The repository is the project's memory, not the chat.** Any new session can pick up from the records alone.
5. **Records and build never disagree.** A sprint whose records are not updated is not finished.
6. **Say what is true about testing.** "Not tested" is acceptable. "Tested" when it was not never is.
7. **The work is checked by someone who did not do it.** Independent review at every milestone.
8. **New ideas are concepts first.** Impact and a recommendation come before any code.
9. **Rules and content as data** where they are likely to change, so they change without a rebuild.
10. **Reuse before making new.** Screens, components, patterns, wording.
11. **Feel matters as much as function.** Automated tests show it works; only the owner on real devices can say whether it does the job.

## 2. Who decides what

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

## 3. Project lifecycle

**Milestone 0: plan (no code).** In order, each approved by the owner before the next:

1. **Research.** Competitors, platforms, features, pricing, and what their customers say is missing, from reviews. Summarized in a research record with the opening the product is aiming at and the risks.
2. **Kickoff questions.** The agent asks the owner what it needs to settle the shape: who it is for, what version 1 must include and leave out, platforms, pricing model, what must feel exceptional, accounts already held.
3. **Architecture.** Stack with a reason for each choice, app structure, data model, roles and access, hosting, versioning, testing, security and privacy (including a list of what personal data is collected and why, and every outside service that receives any), and a "deferred, with room left for it" table. Approved, then locked.
4. **Spec.** Requirements by part of the app, what version 1 is, and an explicit "not in version 1" list. Approved, then locked.
5. **Milestone plan.** A table of milestones, each stated as "at the end the owner can …", with the version it will carry. Only the next milestone has a detailed sprint plan; later ones are outlines and get their sprint plan when reached, adjusted for what the last walkthrough showed.
6. **What the owner needs to set up,** as a list with status: accounts, domains, developer programs, keys.

No calendar dates are set. The owner controls the pace by saying "continue".

**Build milestones.** Each ends at a gate (section 5). The riskiest thing that must feel right is built first as a trial on a real device (for example the core interaction of the app), before the milestones that depend on it.

**Late milestones.** After the feature milestones: a polish, safety and accessibility milestone driven by a full review (section 6), then a release milestone (section 16). Version 1.0.0 is the first public release.

## 4. The sprint loop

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

## 5. The milestone gate

A milestone is finished only when the owner approves it. In order:

0. **Records check.** Read the plan, backlog, spec, architecture, testing record, user guides, open proposals and this framework against the build; fix what is out of step; note the date of the check.
1. **Full test pass:** the whole milestone list in the testing record. A part not done is said, never skipped silently.
2. **Independent review** (section 6). Fix every must-fix finding and re-run the tests. A must-fix that is really a product decision is not built: it is put to the owner at the gate.
3. **Set the milestone version,** tag it, confirm the hosted build shows it.
4. **Walkthrough guide:** what is new, anything to do first, a 10 to 15 minute path with realistic data, what to pay attention to, known issues, what the reviews found.
5. **Questions:** three to five specific ones about whether it does the job, then one open one.
6. Stop and wait.

When feedback arrives: sort every item into fix now, next milestone or backlog and show the list before acting; record it in the decisions and backlog; propose the detailed sprint plan for the next milestone as a proposal document; start only when the owner approves it.

## 6. Independent review

- **Every milestone:** a full review by a fresh agent or session with no memory of the build. It gets the repository and records, nothing else. If one cannot be started, write the review prompt for the owner to run.
- **It checks:** each acceptance criterion against the build; code against architecture and spec; bugs and unhandled cases; whether tests test behavior; whether records match code; leftover or duplicated code; security and data safety; performance risks.
- **It produces** a report in the reviews folder, named for the milestone: what was read and run, a short summary for the owner, and findings sorted into **must fix, should fix, note**, each with an id, a file and a reason. The reviewer changes no code.
- **Lighter in-sprint review** for any sprint that touches the data model, sign-in and permissions, money calculations, or anything that deletes data.
- **Full multi-discipline review** before the polish milestone and again before go-live, one report per discipline: UI, UX, design, security, safety, accessibility, legal and privacy, plus an **opportunity review** of the whole app that is offered as a menu, not a plan. A whole-app UI and UX review comes last before release.
- Should-fix items the owner would notice at once are not built unasked: they are listed by name for the owner to choose from.
- Legal documents (terms, privacy) get their own independent review against comparable products' public documents, with a clear statement of what still needs a lawyer.
- The legal and privacy review works through the legal and compliance checklist in section 16, for the app and for every public page that goes with it (product page, company site, store listing), and reports each line as met, not met, or does not apply, with the reason.

## 7. Testing

**Every sprint**

- The project builds; type checks and lint pass.
- Logic tests for the logic added or changed. All tests pass, old and new.
- Access tests for any sprint that touches the database: an outsider is refused, each role sees only what it should, locked records cannot be changed.
- A smoke test of the running build at phone and desktop sizes, covering the main paths built so far.
- Every bug fixed gets a test that would have caught it.

**Every milestone, in addition**

- The full suite, plus each acceptance criterion listed one by one.
- Every screen at phone and desktop sizes.
- Stored data checked across the version change, or a clear note that old data no longer works.
- A performance check on the slowest realistic case (seeded data for several years of use).
- The owner's walkthrough on real devices with realistic data.

**Rules**

- Report failures as failures. Never weaken, skip or delete a test to get a pass.
- Say exactly what ran and what did not.
- Keep a list of **known flaky tests** with the version each joined. One that fails in a full run is reported as a failure, then run alone; a test on the list that fails alone is a real failure. Each is a problem not yet understood, not an accepted failure.
- Keep a **"cannot be automated here"** section per area with numbered real-device steps and what to expect (notifications, native features, feel, screen readers, large text). Anything native that cannot be built in the build environment is listed in the report as not tested.
- Say what each kind of test proves and does not prove (a stand-in server proves the screens, not the real server).
- Where the same rule lives in two places (database and app, server copy and app copy), a test compares them. Bundled copies of shared code have a test that fails when the copy is out of date.
- **Structural tests** guard conventions that are easy to break: every screen keeps clear of safe areas; every table has its access rules; color contrast for every theme; no file names differing only by capitals; the records' own consistency.
- Use real-world samples as fixtures (with anything personal removed or paraphrased).

## 8. Records

| Record | Holds | Updated |
| --- | --- | --- |
| Rules file (loaded by every session) | Standing rules, stack, commands, conventions | When a rule or convention changes |
| Architecture | Approved architecture, with its own change log | Only through the change process |
| Spec | Approved requirements | Only through the change process |
| Plan | Milestones, sprints, acceptance criteria, status, what the owner needs to do | Every sprint |
| Progress | Sprint log, newest first, with what was and was not tested | Every sprint |
| Decisions | Dated decisions, the owner's principles, approved changes with reasons | When a decision is made |
| Backlog | Ideas, feedback, known issues not yet scheduled | When something is parked, picked up or closed |
| Testing | How to run each kind of test, real-device checklists, flaky list | When tests are added |
| User guides | One per part of the app, for the people who use it | Every sprint that changes what a person uses |
| Reviews | Independent review reports | Every milestone, and in-sprint reviews |
| Walkthroughs | One per milestone gate | Every milestone |
| Proposals | Plans and concepts put to the owner, kept as the record of what was asked | When proposed; marked when approved or superseded |
| Setup guides | Numbered one-time steps for the owner (services, keys, stores) | When a step is added |
| Research | Market and competitor summary | When research is redone |
| Changelog | What changed in each version, in plain language | Every version |
| Brand folder | Logo sources, palette, typeface, how each file is used | When the brand changes |
| This framework | What carries to the next app | When a general rule changes |

- **Record the owner's words.** When the owner states a principle or makes a call, write it into the decisions close to how it was said, with the date. Record what was turned down and why, as well as what was approved.
- **History is never deleted.** A reordered, merged or replaced milestone keeps its old entry, marked as changed with a pointer to the decision. Closed milestones are history, kept as written.
- **The backlog is sorted by when:** waiting on the owner's decision; before public release; ideas the owner liked; after version 1; parked findings and known limits; **Closed**. Each item names where it came from. Nothing leaves without a Closed line saying what closed it.
- **User guides** are written in plain words: what the part is for, step by step how to do each thing, what to expect. They are the source for in-app help, so they must always match the build.
- **Setup guides** are added to in numbered parts, never rewritten, and say which values are secrets and where they may be typed.
- **An automated records check** fails on the drift a test can see (status words against the version, unindexed guides or walkthroughs, the newest progress entry naming the version, backlog sections). It cannot tell whether the words are true; that is what the gate's records check is for.

## 9. Handling change

When the owner brings a new idea:

1. Treat it as a concept. Do not start building.
2. Say what it affects: systems, rework, stored data, approved documents, and roughly how many sprints.
3. Recommend where it fits: now, a later milestone, or the backlog. Say plainly if it is a bad idea or will break something.
4. Once approved, update the plan and spec, log the change and reason in the decisions, then build.

When the agent wants to differ from the plan: a small difference inside the sprint's goal is done and reported. Anything that changes scope, the locked architecture or spec, the data format or milestone order: stop and ask. Before a change that would break existing data, ask whether the old data needs to survive.

## 10. Versioning, git and bugs

- **MAJOR.MINOR.PATCH.** MAJOR stays 0 until the first public release (1.0.0). MINOR equals the last approved milestone. PATCH goes up on every other push to the hosted build.
- The version lives in one place. The UI reads it at build time and shows it on an About screen with the build date and short commit id. Native builds are stamped with the same number by a script.
- Bump with every push that changes the hosted build, in the same commit as the work. Never reuse a number. Every version gets a changelog entry; every milestone version gets a git tag.
- Database migrations record the app version that introduced them.
- Commit after each working change, with a message that says what changed. Push at the end of a sprint. Every push to main rebuilds the hosted test build. The main branch always works.
- **Bugs** are issues in the repository's tracker, labeled as bugs; a new one starts only with the owner's approval. A fix references its issue in the commit. A store release is a published release tagged with the version whose notes list the issues it fixes. Never put customer names or contact details in issues, commits or release notes.
- Never put passwords, keys or other secrets in the repository. The agent never asks for or accepts a secret in chat; setup guides have the owner type them into the service's own page or their own terminal.
- A new library or paid service needs a stated reason; anything that costs money needs approval first.

## 11. Working with the owner

- Plain, common words in the UI and in reports.
- When the owner must do something, give numbered steps in exact order: what to click or run, and what they should see. Include the steps that are easy to forget (pull, clean install of dependencies, clean build after a native change).
- Every report states the version, and the hosted build is checked for it before reporting.
- Build on sample data when the real service is not ready, and mark sample data clearly wherever it appears.
- Decisions about price are made from a feature matrix with recommended tiers, not in the abstract.

## 12. Design intent and UX rules

These are defaults for every screen. A project writes its own list of global screen behaviors in its rules file as they are decided, and a new screen is not finished until it is checked against that list.

**Feel**

- Follow mobile-app and native platform conventions, adapted to the browser. On Apple devices use the system's own date and time choosers, viewers, sign-in sheets and settings pages instead of look-alikes.
- **Edits open in place,** in the area being viewed, not elsewhere on the page. Confirmations for serious actions are asked in place too.
- The core interaction must feel native, not like a web page in a wrapper.
- Platform-only features say so plainly on other platforms instead of hiding or failing.
- Brand is shown wherever it fits naturally: sign-in, loading screen, inside the app, system emails.

**Layout and navigation**

- One app frame: side menu on wide screens, bottom tabs on phones. Screens are built from a small set of shared layouts that keep clear of safe areas on all four sides.
- Title and global controls in the same place on every screen; the way back under the title.
- Going deeper slides in, going back slides away, tab to tab swaps. Back returns to exactly where the person was, including from search results and notification lists. Swipe-back works wherever there is a back link.
- Pull to refresh moves only the body of the screen; frame and control bars stay put.
- Like parts are the same everywhere (search in one place, one component). If a second screen needs what a first has, it moves into the shared components.
- Each part of the app gets its own settings page. Where sensible, people can choose and order their own tabs and home sections.
- Anything waiting on a person can be found later: a badge, a count, an entry in a notification list.

**Text, size and motion**

- The app follows the device's text size, so sizes and spaces are relative, never fixed pixels. Text boxes never go below the size that makes a phone zoom.
- Named type sizes and a small design language (what each color means: wrong or deleting, your turn, waiting on someone else). No one-off sizes or colors.
- Colors are defined once, as data, with light and dark themes and a few theme choices; contrast is tested for every combination.
- Motion respects the reduced-motion setting. A pressed button never moves.

**Keyboards and input**

- Ask whether the on-screen keyboard is up, not whether the device is touch.
- A bottom bar with a text box rises with the keyboard.
- While the on-screen keyboard is up, the action that finishes the form and a button to put the keyboard away sit on top of it. A form never depends on putting the keyboard away to reach its save, and a number pad, which has no return key, is never a dead end.
- A choice that saves itself saves when the choosing is finished, not at each step.
- Choosers stay open until the person closes them.

**Accessibility**

- Every screen has one main heading and announces itself on arrival.
- Everything done by tap or gesture can be done by keyboard with a real button or link.
- What changes by itself is announced once. Meaning carried by color or position is also in words.
- Every picture that carries meaning has alternative text; decorative ones are marked so a screen reader skips them.
- Every button and link says what it does in its own words ("Add event", not "Click here" or an icon alone without a name).
- Forms work by keyboard from first box to submit, with a visible focus and errors tied to their box.
- Text and control edges meet contrast targets, checked by test for every theme.
- Checked with a screen reader and at the largest text on real phones before release.

## 13. Wording

- All interface text lives in one place.
- American English in everything a person reads.
- Professional and neutral. No casual phrasing, nothing that sounds confrontational or that takes a side. Get wording right before release, and judge it on screen.
- Never claim more than the app knows ("marked paid", not "verified").
- Emails and notifications say what is needed and no more; private content is off lock screens until the person chooses otherwise.
- Code and database names do not have to be renamed when the on-screen word changes.

## 14. Engineering conventions

- Code is organized by feature (screens, logic and tests together), with shared pieces underneath.
- Logic that matters lives in plain functions with no UI or database in them, so it can be tested directly. **One source for each calculation:** every screen asks it and never works the answer out again.
- **The database enforces access,** not the app. Every table has access rules and an access test. New tables start with everything revoked and are granted only what is needed.
- Anything that must be atomic or must not trust the device is a server-side function with its own check of who is calling. Where a record matters, such functions are the only writers.
- Where a product's purpose calls for records that must be trusted, they are append-only, and things are closed or marked, not deleted; steps that add permanent records then have limits on size and number. This is decided per product in the spec, not assumed.
- Database changes are numbered migration files in the repository, never edits by hand, and an applied migration is never edited.
- The app keeps working against a database that has not had the newest migration yet, by asking for new things in a way that falls back.
- Stored values are read through a reader that cannot break the screen on a bad value.
- What is kept on the device is listed on purpose; every way of ending a sign-in goes through one function that clears it.
- Native code is kept to the minimum, in as few files as possible.
- A written-down content security policy; no inline scripts or scripts from other sites.
- Server functions keep their logic in a file the tests can run.
- When a convention exists because something once broke, the rules file says what broke.

**Privacy and safety defaults**

- No private content to an analytics service. For products that hold sensitive content, none goes to an outside AI service either, and AI features use on-device models; for other products an outside AI service is open to consider, disclosed in the privacy policy.
- No advertising, no sale of data. In-app account deletion and data download.
- No location tracking unless the product is about location.
- The owner does not sit in the middle of what users do with each other; the app points to the right outside help instead.
- Build for the cooperative case, with protections against misuse, accepting that not every scenario can be prevented.

## 15. Preferred stack and services

Defaults, not requirements. Each project's architecture gives its reason for each choice.

| Layer | Default |
| --- | --- |
| Development | Claude Code for all development |
| Language and UI | TypeScript, React, Vite (a plain single-page app when it will be wrapped for phones) |
| Styling | Tailwind CSS with a small in-house component set |
| Phones | Capacitor, wrapping the one web codebase for iOS and Android, plus the web version |
| Data, sign-in, files, live updates, server functions | Supabase (Postgres with row-level security, Auth, Storage, Realtime, Edge Functions); separate test and live projects |
| Local cache | TanStack Query with on-device storage |
| Tests | Vitest for logic; Playwright for smoke tests at phone and desktop sizes; access tests against a real Postgres inside the test process |
| Code and bugs | Private GitHub repository; GitHub Issues for bugs; GitHub Actions where a build cannot be made locally |
| Web hosting | Vercel where it makes sense; the agent proposes another host, with the reason, when one would be better for the project (cost, limits, fit with the stack). Whichever is chosen rebuilds on every push to main; free tier while building, paid tier at go-live |
| Email | Resend, sending from the company domain, with a per-app support address |
| Sign-in | Email with a 6-digit code (no link, so it works the same in browser and app), plus Apple and Google |
| Subscriptions | Apple and Google in-app purchase on phones, Stripe on the web, joined by RevenueCat |
| Push | Apple's service directly and Firebase Cloud Messaging for Android |
| iOS builds | Xcode on the Mac, then Xcode Cloud and TestFlight |
| Android builds | Android Studio; test builds shared through Firebase App Distribution |

**Addresses and brand**

- The app's web version, and the links in its emails, live on the app's own subdomain of the company domain. Its product page lives at the company site under the app's name.
- Each app has its own support address.
- Each app has a brand sheet before visual work goes far: palette, typeface, attributes, mark, tagline. The app's colors follow it.

**Paid plans, when an app has them**

- What each plan includes is data, not code, so features move between tiers without a rebuild, and is managed from the owner's operations console, not an admin login in each app.
- The plan is decided on the server; who has paid is written only by the billing webhook, never from what the device says.
- The tiers, prices and trial are decided per project, from that project's research and a feature matrix. A free tier, where there is one, is useful in its own right, with enough held back to give a reason to upgrade.
- Billing can be switched live or not live; while not live, everything is included.

## 16. Release

The release milestone works through a go-live checklist only after all features work:

- The owner's part, with status: legal entity, terms and privacy pages (reviewed), store accounts, support address, live database on a paid tier, custom sign-in domain.
- Store listings: name, subtitle, description, screenshots from the real app with demo data, purchase items with review notes.
- Test distribution on both platforms and a tester for any device the owner does not have.
- A full review (section 6) and a whole-app UI and UX review; phone numbers and outside links in the app checked.
- The operations side ready: support inbox, bug tracking tied to releases, sales monitoring.
- Post-launch roadmap kept in the backlog with effort and feasibility.
- **Launch market:** the United States only to start. Other countries are added later, one decision at a time, each repeating line 19 of the checklist below.

**Legal and compliance checklist**

Run for the app, its product page, the company site and the store listing: at the full review before the polish milestone, and again before go-live. The agent checks and reports; it is not a lawyer, and the report says which lines need one. A line that does not apply is marked so with the reason, never dropped.

| # | Check | What "met" looks like |
| --- | --- | --- |
| 1 | Privacy policy | Published, linked from the app, the site and the store listing; matches what the build really collects, stores and shares |
| 2 | Terms | Published and linked; accepted before use where the product needs agreement; store-required terms included |
| 3 | Cookie policy | States every cookie and on-device store used and why; if only essential ones are used, says so |
| 4 | Cookie consent | Nothing non-essential is set before consent; declining is as easy as accepting. If nothing non-essential exists, no banner is needed and the policy says why |
| 5 | Refund policy | States how refunds work for each place people can pay (each store, the web checkout), and matches what the stores and payment provider do |
| 6 | Form consent | Every form that collects personal details says what it is for and links the privacy policy; marketing email is opt-in and separate, never pre-ticked |
| 7 | Only necessary data | Each field and each stored item has a use; anything without one is removed. Uploaded photos are stripped of hidden data such as location |
| 8 | Analytics and tracking | None by default. If added: disclosed, consented where required, and carrying no private content |
| 9 | Third-party embeds | Every outside script, font, map, video or widget is listed with what it receives; prefer self-hosted; anything that tracks waits for consent |
| 10 | Accessibility | Meets the accessibility rules in section 12, checked on real devices |
| 11 | Alt text | Every meaningful picture has it, on the site as well as the app |
| 12 | Color contrast | Tested for every theme |
| 13 | Keyboard-friendly forms | Every form completed by keyboard alone |
| 14 | Clear button labels | Every button and link named for what it does |
| 15 | No fake reviews | No invented testimonials, ratings, user counts or logos anywhere. Only real ones, with permission |
| 16 | No unsupported claims | Every claim in marketing, the store listing and the app can be backed up; nothing promises what the product does not do ("verified", "secure", "court-approved", "best") without a basis |
| 17 | Business details | The legal entity's name and a way to contact it are on the site, in the terms and privacy policy, and in the store listing; a mailing address where the law asks for one |
| 18 | Image and asset rights | Every image, icon, font, sound and screenshot is owned, licensed or made for the project, with the license noted; no real people's data in screenshots |
| 19 | Applicable local laws | For each country and region the product is offered in: the privacy, consumer, subscription and auto-renewal, children's and accessibility rules that apply, listed and checked. Adding a market repeats this line |
| 20 | Other legal risks | Anything specific to the product: trademarks and the name, user content and takedowns, records and legal requests, regulated topics, AI disclosures, export of user data and deletion |

Every "not met" becomes a backlog item under "before public release". Lines 1, 2, 5, 19 and 20 are the ones most likely to need a lawyer's review.

## 17. Environment lessons worth keeping

- The build environment and the owner's machine differ. Say which commands run where, and keep the lock file from being rewritten on the owner's machine (clean install, not install).
- After adding a native part, the owner's steps include a clean build. After a launch-screen change, delete the app and restart the device.
- File names that differ only by capitals break on a Mac and pass elsewhere; test for it.
- Run smoke tests through the script that builds first; running the test tool alone tests the last build.
- Tags or other actions the build environment cannot do are handed to the owner as exact commands.

## 18. What a new project's rules file starts with

Copy sections 2, 4, 5, 6, 9 and 10 and the records table into the project's rules file with the project's own file paths, add the stack and commands, then let the project grow its own sections for product rules that must never be broken, how every screen behaves, and conventions.

## 19. Glossary

- **Sprint:** a small piece of work that leaves the build working and testable, ending in a stop.
- **Milestone:** a group of sprints ending in something the owner can do, approved at a gate.
- **Gate:** records check, full tests, independent review, walkthrough, questions, stop.
- **Records:** the documents in section 8.
- **Hosted test build:** the web build that updates on every push and that the owner tests on.

## 20. What differs for games

Everything above applies to a game unless this section says otherwise. The planning milestone, sprints that stop, gates, records, versioning, independent review and testing rules are the same.

| Area | Apps | Games |
| --- | --- | --- |
| What is researched | Competitors, pricing, what reviewers say is missing | Comparable games: the core loop, session length, how they keep players, how they earn, what players complain about |
| The founding documents | Architecture and spec | The same, plus a **game brief** approved first: the fantasy, the core loop, what a session is, how the player progresses, win, lose or end conditions, and what is deliberately left out |
| What a milestone promises | "At the end the owner can do …" | "At the end the owner can play …": each milestone ends in something playable, however small |
| What is built first | The riskiest interaction that must feel right, as a trial | The core loop as a bare prototype with placeholder art, to find out whether it is fun before anything is built around it |
| The gate's walkthrough | A 10 to 15 minute path with realistic data | A **playtest**: a play session of stated length from a prepared save or seed, what to look for, then questions about fun, clarity, pace and difficulty, not only whether it works |
| Who can judge it | The owner, on whether it does the job | The owner, on whether it is fun. Tests show the rules work; they cannot show that |
| Rules as data | Content and settings likely to change | All tuning: prices, rates, costs, timings, level and item definitions, difficulty. Balance changes without touching code, and each balance change is logged with the reason |
| Logic tests | Calculations, access, state changes | The simulation and rules as pure functions, run from a fixed random seed so a result can be repeated; long simulated runs to catch runaway numbers, dead ends and exploits |
| Performance check | The slowest realistic data case | Frame rate and load time on the weakest target device, and a late-game save with everything unlocked |
| Stored data | Migrations; old data survives or the owner is asked | Save files carry a version; a new build loads old saves or says plainly that it cannot. Ask before breaking saves |
| Independent review adds | Security, safety, accessibility, legal | A balance and exploit review; a first-time-player review (is it clear what to do with no explanation); a pacing review |
| Records add | User guides | The game brief, a balance log, a content list (items, levels, events) with status, and playtest notes per milestone. "How to play" takes the place of user guides |
| Design rules | Native platform conventions | Section 12 holds for menus and settings. Play itself follows the game's own design language: readable at a glance, responsive to every input, playable on phone and desktop where both are targets |
| Accessibility | Screen reader, keyboard, text size, contrast | The same for menus; in play: remappable or simple controls, no reliance on color alone, adjustable text, options for motion, flashing and sound, and pause where the design allows |
| Stack | Section 15 | Decided per game: a web stack (TypeScript, React or a canvas library, Vite) for games that are mostly interface and simulation; a game engine when the game needs real-time graphics or physics. A server only if the game needs accounts, sync or leaderboards |
| Accounts and data | Usually accounts from the start | Play without an account where possible; progress kept on the device first |
| Earning | Plans as data, subscriptions | Decided per game (paid once, free with purchases, ads or none). Nothing that sells an advantage or uses pressure tactics without the owner's explicit decision |
| Legal checklist adds | The 20 lines in section 16 | Age rating and content questionnaire for each store; rules on purchases in games and on players who are children; rights to music, sound and art |
| Assets | Brand folder | An asset list with the source and license of every image, sound and font; placeholder art is marked as placeholder until replaced |

## 21. Open questions

Things seen on a project that may or may not be general. Each is asked of the owner, then moved into the framework or dropped.

None open.

**Settled** (17 Dec 2026):

- Web host: varies by project; Vercel preferred where it makes sense, alternates proposed when better (section 15).
- Launch market: United States only to start is the default (section 16).
- Pricing tiers: vary by project (section 15).
- No outside AI for user content: for products with sensitive content (section 14).
- Uneditable records and verified exports: specific to the first product; not a framework rule.
- Fully usable by one person in a multi-person product: specific to the first product; not a framework rule.
- Games: section 20 added.

## Change log

- **Draft 1, 16 Dec 2026.** First draft, from the first project's rules file, records and decisions, and the owner's stated preferences.
- **17 Dec 2026.** Added the 20-line legal and compliance checklist to Release (section 16), run by the legal and privacy review (section 6); the architecture lists the personal data collected and who receives it (section 3); alt text, button labels, keyboard forms and contrast added to the accessibility rules (section 12). From a checklist the owner supplied.
- **18 Dec 2026.** Keyboards and input (section 12): the finishing action and a way to put the keyboard away stay on top of the keyboard, for every form. From the owner's feedback on a number pad that hid the form's Done.
- **17 Dec 2026.** The owner answered the seven open questions: hosting, launch market, pricing, outside AI and trusted records updated; "what differs for games" added as section 20; open questions moved to section 21.
