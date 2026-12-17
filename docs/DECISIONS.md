# Decisions

Newest first.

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
