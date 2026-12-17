# Walkthrough: Milestone 1, the check-in trial (v0.1.0)

About 15 minutes after installing. Every figure is made up.

## First

Follow [Putting PayStream on your iPhone or iPad](setup/install-on-iphone.md). Open **Settings > About**: version 0.1.0. Note the **First opened** time.

## The path

1. **Read Today.** It is Friday, March 13 in the trial. Cover the rest of the screen and ask: how much can I spend before payday? ($493.41)
2. **Check in.** Tap **$2,437.60**. Type `2237.60`. Before saving, read the grey panel: $200 spent, $80 left for the pay period, safe to spend will be $293.41.
3. **Play with it before saving.** Tick **Summit Mobile** and watch the spending change. Change Prairie Power to 170. Put both back.
4. **Save**, then tap **Undo**, then do it again and keep it.
5. **Make it ask.** Check in the **Truck account** with `150`. It knows of no reason for an extra $30, so it won't save until you give one.
6. **Pay a bill.** Under Needs you, tap **Paid** beside the home payment. It leaves the list, and stays in the forecast until it leaves the account.
7. **Let days pass.** Settings > Check-in trial > **Go to the next day**, seven times, to Friday, March 20. Safe to spend holds at $293.41 all week, because the home payment is still out. On payday, check in to Everyday with `2600`. The home payment and the paycheck have both gone through, so tick them. It says you spent $93.41 since March 13 and are $13.41 over for the period.
8. **Themes.** Settings > Appearance. Try all three, then Match iPhone.
9. **Install again.** In Xcode press Run. About should still show the same First opened time.

## Pay attention to

- Is a check-in quick enough to do standing in line at a store?
- Do you believe "spent" and "safe to spend" without checking them by hand?
- Is anything in the panel more than you want to read?

## Known issues

- No app icon yet.
- Timeline, Bills and Inbox only say when they arrive.
- With the keyboard up, Save is hidden behind it: tap **Done** first.
- A paycheck or bill that arrives before its date can't be ticked yet. That is a question for you (below).
- On an iPad the word "Today" does not line up with the cards.
- About shows the build date in the builder's time zone, so it can be a day off.

## Tests and review

- **Engine:** 69 tests passed. **Themes:** 3 passed. **Rules check:** passed, and catches each rule broken on purpose.
- **iPhone simulator** (16 Pro Max): 7 of 7 passed, including the accessibility audit in all three themes and the largest text. **iPad simulator** (13-inch): the main check-in path passed. GitHub run 50173580792, commit `fb29e88`.
- **Independent review:** three must-fix findings, all fixed. One should-fix is yours to decide (question 1). Full list in [reviews/M1.md](reviews/M1.md).
- **Not tested:** a real iPhone or iPad. That covers installing, signing, data kept after installing again, the light taps, VoiceOver by ear, Match iPhone switching, and how it feels.

## Questions

1. Your paycheck or a bill sometimes lands a day or two early. Should a check-in also list the next three days, unticked, so you can tick it?
2. Is a check-in quick enough to do every few days? If not, which part slows you down?
3. Did you believe safe to spend, or want to check it by hand?
4. With the keyboard up, Save is out of sight until you tap Done. Is that fine, or should Save sit on the bar above the keyboard?
5. What would you change, add or take away?
