# Research: platform and technical risks

17 Dec 2026. Status: **approved by Seth, 17 Dec 2026**, with its recommendations (Milestone 0, step 1). As the brief asks, this looks at whether the plan will work on the platform, not at competitors or pricing.

## Bottom line

The plan is sound and can be built as a native iPhone app with no server. Nothing found rules out a goal. Six things in the brief should change or be settled first; the money rules in part 1 matter most, because every number in the app rests on them.

How sure each point is: **Confirmed** = in Apple's, Google's, Microsoft's or the Federal Reserve's own pages, or worked out by calculation. **Reported** = developers say so. **Judgment** = my reasoning or general knowledge, not looked up; to be proved by a trial.

## 1. Gaps in the money rules

The brief says to ask if anything in the core model is unclear. These are.

| # | What the brief says | The problem | Recommendation |
| --- | --- | --- | --- |
| R1 | After the Mar 13 check-in, $80 is spread over Mar 14 to 19 (6 days), and he is $60 over "the 7-day pace of $140" | The two use different day counts. Six days left of 14 means 8 are used, a pace of $160 and $40 over. Also, if a check-in always uses up its day, the Mar 6 check-in leaves 13 days, so $21.54 a day, not $20 | A check-in counts as end of day, except one on the first day of a pay period, which counts as the start. $80 over 6 days stays right; the pace note becomes "$40 over the 8-day pace of $160" |
| R2 | Safe to spend is the lowest balance *before* the next paycheck, less the floor | It can say money is free that a bill just after payday needs. Example: balance $900, floor $300, $2,100 pay on the 20th, a $2,400 bill on the 21st. It says $600 is safe. Spend it and the balance on the 21st is $0, $300 under the floor | Keep the number, but lower it when a dip in the following pay period would go under the floor, and say which bill is the cause |
| R3 | Overdue items are assumed to come out tomorrow "so the forecast stays cautious" | For a late paycheck or incoming transfer, that is the hopeful guess, not the cautious one | Late money out: assume tomorrow. Late money in: leave it out until confirmed, and say so |
| R4 | A range uses the high end "for safety" | For income the safe end is the low one | High end for money out, low end for money in |
| R5 | Unscheduled spending = expected less actual | It can be negative (a refund, a deposit, or an autopay item pre-marked posted that had not posted) | Never store negative spending silently. Show "$45 more than expected" and ask: refund or deposit, or is one of these not posted yet? |
| R6 | Items can be confirmed at any time with their real date | Confirming on the 14th that a bill posted on the 12th changes what the check-in on the 13th meant | Each check-in records which items its balance already included. A later correction recalculates that check-in's spending and leaves the bank balance alone |
| R7 | Enter the *available* balance; a statement's closing balance can also be the starting point | They are different kinds of balance: available takes off pending items, a statement does not | A statement corrects history. It becomes the starting point only if there is no later check-in, and says pending items may be missing |
| R8 | Pay periods follow paychecks | If a holiday moves payday to Thursday, does the period move? And the truck account may have a paycheck split but no everyday spending | Periods keep their normal 14-day dates; only the deposit moves. An account's allowance can be $0 |

### Dates checked by calculation

- Every-other-Friday pay gives 26 paychecks in most years and **27 in some**. Counting from Fri 2 Jan 2026, 2027 has 27, with three in January, July and December. The brief's "26 checks a year" test should include a 27 year.
- **Months must be counted by the adjusted date.** On that same pattern the paycheck due Fri 1 Jan 2027, a holiday, can land on Thu 31 Dec 2026: the extra paycheck moves to December, and to the year before.
- The next two Friday bank holidays are 25 Dec 2026 and 1 Jan 2027, so this will be tested for real almost at once.
- Reserve Banks **stay open on the Friday** when a holiday falls on a Saturday, and close on the Monday when it falls on a Sunday ([Federal Reserve](https://www.federalreserve.gov/aboutthefed/k8.htm)). A general "federal holidays" list gets the Saturday case wrong (for example Fri 18 Jun 2027). Confirmed.
- The 9th falls on a weekend on 9 Jan (Sat), 9 May (Sun) and 9 Oct 2027 (Sat).

## 2. Apple's on-device model

- **The limit is 4,096 tokens, on iOS 27 too.** The brief says iOS 27 reports more. Apple's panel at WWDC26 said it is the same as before, shared between what goes in and what comes out ([panel](https://developer.apple.com/videos/play/wwdc2026/8121/), [Apple's guide](https://developer.apple.com/documentation/foundationmodels/managing-the-context-window)). The design already allows for it; read `contextSize` at run time instead of assuming. Confirmed.
- **It can refuse ordinary text.** Developers report false safety refusals, and that the looser safety setting does not apply to typed output, which is the kind we need ([report](https://developer.apple.com/forums/thread/835777)). So a refused line goes to manual review and never blocks an import. Reported.
- **It changes with iOS.** Apple says to retest prompts after iOS 27 because the model is different ([updates](https://developer.apple.com/documentation/updates/foundationmodels)). Keep a set of fake lines to re-run on the phone after each iOS update. Confirmed.
- **In the background** it works, but the system may hold it back when busy (same panel). Known billers should never need it. Confirmed.

## 3. Statement PDFs

- Apple's Vision has had a **table reader** since iOS 26 that returns rows and cells ([Apple](https://developer.apple.com/documentation/vision/recognize-tables-within-a-document)). It suits scanned pages better than plain text recognition, where rows must be pieced together. Confirmed that it exists; not tried on a statement.
- The real risk is the bank's own layout. Text pulled from a PDF can lose its columns, so the parser should use where words sit on the page. Judgment.
- The totals check is the safety net and should stay absolute: opening balance plus every line must equal the closing balance.
- **What I will need at Milestone 2:** one statement page, redacted on Seth's own Mac, or only a description of its columns. It stays out of the repository.

## 4. Keeping data private and alerts working

**These two pull against each other.** A file with "complete" protection can be read only while the phone is unlocked ([Apple](https://developer.apple.com/documentation/uikit/encrypting-your-app-s-files)). If everything is stored that way, background email checks fail on a locked phone and so do lock screen widgets.

Recommendation: two stores.

| Store | Holds | Protection |
| --- | --- | --- |
| Statements | Statement lines and detail | Complete: unreadable while locked |
| Forecast | Accounts, bills, check-ins, balances | iOS's default: encrypted, readable after the first unlock following a restart |

Apple's engineers describe setting this per folder for SwiftData ([thread](https://developer.apple.com/forums/thread/773180)). The two stores would link by id, not by a database relationship. Notification buttons can ask for an unlock first ([Apple](https://developer.apple.com/documentation/usernotifications/unnotificationactionoptions)).

**Backup gap.** The brief keeps data out of iCloud backup and leaves export until Milestone 4. Until then, deleting the app or losing the phone loses everything. Recommendation: move encrypted export and import into Milestone 1.

## 5. Installing it

- **TestFlight builds last 90 days** ([Apple](https://developer.apple.com/help/app-store-connect/test-a-beta-version/testflight-overview)), so a build relied on daily would stop unless replaced. Confirmed.
- Since around November 2026 many developers report builds expiring early and new ones failing to install. No fix appeared in what I could read, whose newest dated post was 20 Nov ([thread](https://developer.apple.com/forums/thread/813703?page=7)). Reported; may be fixed by now.
- Recommendation: install from Xcode as the normal route, with TestFlight as a convenience. This differs from the brief.
- To prove on the phone in the first sprint: data survives an Xcode reinstall, and moving between an Xcode and a TestFlight build.

## 6. Bill email inbox

- **Gmail with an app password still works.** It needs 2-Step Verification, Google announces no end date but does not recommend it ([Google](https://support.google.com/mail/answer/185833)), and changing the account's password cancels it. The app must say "sign-in stopped working" plainly. Confirmed.
- **swift-nio-imap is not a mail client.** It reads and writes the mail protocol ([Swift.org](https://swift.org/blog/swift-nio-imap/)); connecting, security, signing in and decoding emails are still ours, and it brings several other packages. It is also before 1.0 (0.4.0). PayStream needs about six commands against one server. Recommendation: a small client on Apple's own Network framework and no outside package, decided by a short trial.
- **iCloud Mail can forward by rule**, one address per rule ([Apple](https://support.apple.com/guide/icloud-iphone/automatically-forward-email-mm6b1a3960/icloud)). What the forwarded sender looks like is not documented there, so test it with a real forward.
- **Message-ID is not enough to stop duplicates.** The same bill forwarded by a rule and again by hand will probably have two ids. Also compare biller, amount and due date. Judgment.
- **Forwarded mail can land in Spam,** so check that folder too. Judgment.
- **The Microsoft 365 route is harder:** it needs an app registration and an administrator's consent ([Microsoft](https://learn.microsoft.com/en-us/exchange/client-developer/legacy-protocols/how-to-authenticate-an-imap-pop-smtp-application-by-using-oauth)). I did not establish whether GoDaddy's setup allows that. Not worth pursuing for version 1.

## 7. Where the brief and the framework disagree

The brief says to ask.

| # | Brief | Framework | Recommendation |
| --- | --- | --- | --- |
| F1 | Destructive actions have Undo, never a confirmation | Serious actions are confirmed in place (section 12) | Undo for everyday actions. Confirm in place for the few that cannot be undone: erase all data, delete statement detail, replace everything from an import |
| F2 | Alerts show payees, amounts and balances | Private content stays off lock screens until the person chooses (section 13) | Show amounts, and follow the iPhone's own "Show Previews" setting, with a switch in Settings to hide them |
| F3 | Milestone 1 holds the engine, four screens, settings and alerts | The riskiest interaction is tried first; milestones end in something usable (section 3) | Build the check-in trial first, then split the rest of Milestone 1 in two. Detail comes with the milestone plan |

## 8. How it gets built

This planning workspace has no Swift or Xcode, and cannot download Swift. Planning can be finished here. **From the first line of code, the work should run in Claude Code on Seth's Mac,** where it can build the app, run the tests and use the simulator. The on-device model, notifications, background checks and feel still need the real iPhone.

## Riskiest things, in order

1. The check-in does not feel quick or its number is not believed. Answer: trial on the phone first.
2. The money rules are subtly wrong. Answer: settle part 1 now; tests before screens.
3. The bank's statement layout defeats the parser. Answer: totals check, manual review, a redacted page.
4. Data is lost before export exists. Answer: export in Milestone 1.
5. The inbox quietly stops. Answer: "last checked" and a plain warning.

## Not checked

Nothing was run on an iPhone. SwiftData's behavior with two stores, background refresh frequency, and whether keeping data out of backup also keeps it out of a phone-to-phone transfer are not looked up.
