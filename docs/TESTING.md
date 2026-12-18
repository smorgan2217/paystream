# Testing

## How to run things

| What | Command | Where |
| --- | --- | --- |
| Product rules | `scripts/check-rules.sh` (and `--self-test`, which breaks each rule on purpose) | Anywhere |
| The money math | `swift test --package-path Packages/ForecastEngine` | Mac, or Linux with Swift 6 |
| Theme contrast | `swift test --package-path Packages/Palette` | Same |
| The app, in a simulator | `xcodebuild test -project PayStream.xcodeproj -scheme PayStream -destination 'platform=iOS Simulator,name=<a simulator>'` | Mac |

Every push runs the engine, theme and store tests on a Linux builder. The app is built and its simulator tests run on a GitHub Mac (`.github/workflows/app.yml`) only when started by hand: Actions > App > Run workflow. That is done once at the end of each sprint; to recheck a fix, the `only` box runs just the named iPhone tests. Pictures of the screens are kept for 14 days. Mac minutes cost about ten times Linux ones (Seth, 17 Dec 2026).

## What each kind proves

- **Engine tests** prove the figures, on made-up accounts. They do not prove that the rules are the right ones.
- **Simulator tests** prove the screens show those figures, save, undo, and stay readable in each theme. They do not prove how it feels.
- **Only a real phone** shows feel, taps you can sense, VoiceOver as it is really used, and data kept after installing again.

## Every milestone, on a real phone

1. Install from Xcode. Settings > About shows the version in the report.
2. Note "First opened" on that page. Install again from Xcode. The time must not change.
3. Do the walkthrough.
4. Turn on VoiceOver (triple-click the side button if set up) and do one check-in by ear.
5. Set the text to the largest size (Settings > Accessibility > Display & Text Size > Larger Text) and do one check-in.
6. Try each theme, and Match iPhone while switching the phone between light and dark.
7. Timeline: choose 1 year and scroll to the end; it should stay smooth. Swipe right on something due and left on something ahead, then Undo each (0.1.8).
8. In every editor (a bill's amount, an account, a paycheck, a Timeline row), tap an amount box: Done or Posted and the keyboard button sit on top of the number pad (0.1.7).

## Known flaky tests

- `testLargestText`: a screenshot timed out once on a GitHub Mac (0.1.1) and passed on the rerun.
- `testEveryThemeIsAccessible`: Apple's audit once failed to finish in time (0.1.5), finding nothing; it passed in the runs before.
