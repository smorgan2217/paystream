import XCTest

/// The main paths, in a simulator. Figures are the made-up ones from the approved design.
final class PayStreamUITests: XCTestCase {
    /// `theme` nil leaves the theme to what the app remembers. `extra` adds launch arguments such as `-failSaves`.
    @MainActor private func launch(theme: String? = "light", textSize: String? = nil, fresh: Bool = true, extra: [String] = [], waitForAccounts: Bool = true) -> XCUIApplication {
        continueAfterFailure = true
        let app = XCUIApplication()
        if let theme { app.launchArguments = ["-theme", theme, "-matchesPhone", "NO"] }
        if fresh { app.launchArguments += ["-startFresh", "-withSample"] }
        if let textSize { app.launchArguments += ["-UIPreferredContentSizeCategoryName", textSize] }
        app.launchArguments += extra
        app.launch()
        if waitForAccounts { XCTAssertTrue(app.buttons["balance-everyday"].waitForExistence(timeout: 20)) }
        return app
    }

    @MainActor private func picture(_ name: String, _ app: XCUIApplication) {
        let shot = XCTAttachment(screenshot: app.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor private func type(_ text: String, into app: XCUIApplication) {
        let box = app.textFields["balance-box"]
        XCTAssertTrue(box.waitForExistence(timeout: 5))
        // A check-in opens with the cursor already in the box.
        if (box.value(forKey: "hasKeyboardFocus") as? Bool) != true { box.tap() }
        box.typeText(text)
    }

    @MainActor private func hideKeyboard(_ app: XCUIApplication) {
        if app.buttons["hide-keyboard"].exists { app.buttons["hide-keyboard"].tap() }
    }

    @MainActor func testCheckInFromStartToUndo() {
        let app = launch()
        XCTAssertTrue(app.buttons["balance-everyday"].label.contains("2437 dollars and 60 cents"))
        XCTAssertTrue(app.otherElements["safe-everyday"].label.contains("493 dollars and 41 cents"))
        XCTAssertTrue(app.otherElements["low-everyday"].label.contains("553 dollars and 41 cents"))
        XCTAssertTrue(app.otherElements["low-truck"].label.contains("$30 under floor"))

        app.buttons["balance-everyday"].tap()
        // With the keyboard up the card's own Save can be under it; the strip's is the one in view.
        XCTAssertTrue(app.buttons["strip-save"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["strip-save"].isEnabled)
        XCTAssertTrue(app.staticTexts["Arrived early?"].exists)
        XCTAssertTrue(app.buttons["tick-home"].label.contains("Due Mar 16"))
        type("$2,237.60", into: app)
        XCTAssertEqual(app.textFields["balance-box"].value as? String, "$2,237.60")
        // The strip on the keyboard (option B) shows the result and can save without putting the keyboard away.
        XCTAssertTrue(app.buttons["strip-save"].isEnabled)
        XCTAssertTrue(app.descendants(matching: .any)["strip-result"].label.contains("293 dollars and 41 cents"))
        picture("check-in-keyboard", app)
        hideKeyboard(app)
        XCTAssertFalse(app.buttons["strip-save"].exists)
        XCTAssertTrue(app.staticTexts["Spent since Mar 6, 200 dollars"].exists)
        XCTAssertTrue(app.staticTexts["$80.00 left through Mar 20, about $11.43 a day. $60.00 ahead of pace."].exists)
        XCTAssertTrue(app.staticTexts["Safe to spend will be, 293 dollars and 41 cents"].exists)

        app.buttons["save-check-in"].tap()
        XCTAssertTrue(app.buttons["balance-everyday"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["balance-everyday"].label.contains("2237 dollars and 60 cents"))
        XCTAssertTrue(app.otherElements["safe-everyday"].label.contains("293 dollars and 41 cents"))
        picture("after-saving", app)

        app.buttons["Undo"].tap()
        XCTAssertTrue(app.buttons["balance-everyday"].label.contains("2437 dollars and 60 cents"))
    }

    @MainActor func testMoreThanExpectedAsksWhy() {
        let app = launch()
        app.buttons["balance-everyday"].tap()
        type("2500", into: app)
        hideKeyboard(app)
        XCTAssertTrue(app.staticTexts["More than expected, 62 dollars and 40 cents"].exists)
        XCTAssertFalse(app.buttons["save-check-in"].isEnabled)
        picture("more-than-expected", app)
        // Unticking the bill that had not posted answers it.
        app.buttons["tick-power"].tap()
        XCTAssertTrue(app.staticTexts["Spent since Mar 6, 100 dollars"].exists)
        XCTAssertTrue(app.buttons["save-check-in"].isEnabled)
        app.buttons["tick-power"].tap()
        app.buttons["It was a refund or deposit"].tap()
        XCTAssertTrue(app.staticTexts["Counted as money in, 62 dollars and 40 cents"].exists)
        XCTAssertTrue(app.buttons["save-check-in"].isEnabled)
    }

    @MainActor func testWhatIsSavedIsStillThereNextTime() {
        var app = launch()
        app.buttons["balance-truck"].tap()
        type("150", into: app)
        hideKeyboard(app)
        app.buttons["It was a refund or deposit"].tap()
        app.buttons["save-check-in"].tap()
        XCTAssertTrue(app.buttons["balance-truck"].waitForExistence(timeout: 5))
        app.terminate()
        app = launch(fresh: false)
        XCTAssertTrue(app.buttons["balance-truck"].label.contains("150 dollars"))
    }

    /// Paid is tapped while a check-in is open; saving the check-in must not lose it.
    @MainActor func testPaidWhileCheckingIn() {
        let app = launch()
        app.buttons["balance-everyday"].tap()
        type("2237.60", into: app)
        hideKeyboard(app)
        let paid = app.buttons["Mark Home payment paid"]
        for _ in 0..<4 where !paid.isHittable { app.swipeUp() }
        paid.tap()
        XCTAssertTrue(app.staticTexts["Home payment marked paid"].waitForExistence(timeout: 5))
        app.buttons["save-check-in"].tap()
        XCTAssertTrue(app.buttons["balance-everyday"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["balance-everyday"].label.contains("2237 dollars"))
        XCTAssertFalse(paid.exists)
        XCTAssertTrue(app.buttons["Mark Small loan paid"].exists)
        // Marked paid stays listed, and can be taken back after Undo has gone.
        let notPaid = app.buttons["Mark Home payment not paid"]
        for _ in 0..<4 where !notPaid.isHittable { app.swipeUp() }
        sleep(9)
        XCTAssertFalse(app.buttons["Undo"].exists)
        notPaid.tap()
        XCTAssertTrue(paid.waitForExistence(timeout: 5))
    }

    @MainActor func testSaveWithTheKeyboardUp() {
        let app = launch()
        app.buttons["balance-everyday"].tap()
        XCTAssertFalse(app.buttons["strip-save"].isEnabled)
        type("2237.60", into: app)
        app.buttons["strip-save"].tap()
        XCTAssertTrue(app.buttons["balance-everyday"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["balance-everyday"].label.contains("2237 dollars and 60 cents"))
        XCTAssertFalse(app.buttons["strip-save"].exists)
    }

    @MainActor func testAFailedSaveIsSaidWhereItHappened() {
        let app = launch(extra: ["-failSaves"])
        app.buttons["balance-everyday"].tap()
        type("2237.60", into: app)
        app.buttons["strip-save"].tap()
        XCTAssertTrue(app.staticTexts["save-failed"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.textFields["balance-box"].exists)
        picture("save-failed", app)
    }

    @MainActor func testADamagedFileIsLeftAlone() {
        let app = launch(extra: ["-damagedStore"], waitForAccounts: false)
        XCTAssertTrue(app.staticTexts["PayStream couldn’t read what it keeps on this phone."].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["balance-everyday"].exists)
        picture("cannot-open", app)
        app.terminate()
        // Opening again finds it still there and still unread: nothing replaced it.
        let again = launch(fresh: false, waitForAccounts: false)
        XCTAssertTrue(again.staticTexts["PayStream couldn’t read what it keeps on this phone."].waitForExistence(timeout: 20))
    }

    @MainActor func testTheThemeIsRemembered() {
        var app = launch(theme: nil)
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["Appearance"].firstMatch.tap()
        app.buttons["theme-dark"].tap()
        app.terminate()
        app = launch(theme: nil, fresh: false)
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["Appearance"].firstMatch.tap()
        XCTAssertTrue(app.buttons["theme-dark"].isSelected)
        XCTAssertTrue(app.staticTexts["showing-theme"].label.contains("Dark"))
    }

    @MainActor func testMatchIPhone() {
        XCUIDevice.shared.appearance = .light
        let app = launch(theme: nil, extra: ["-matchesPhone", "YES", "-lastDarkTheme", "classicDark"])
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["Appearance"].firstMatch.tap()
        XCTAssertTrue(app.switches.firstMatch.value as? String == "1")
        XCTAssertTrue(app.staticTexts["showing-theme"].label.contains("Light"))
        // Switching the phone itself to dark is checked on a real phone: the GitHub simulator ignored it (0.1.2).
    }

    /// A new install starts empty; an account and a paycheck can be set up in place.
    @MainActor func testSettingUpFromEmpty() {
        let app = XCUIApplication()
        app.launchArguments = ["-theme", "light", "-matchesPhone", "NO", "-startFresh"]
        app.launch()
        XCTAssertTrue(app.staticTexts["No accounts yet"].waitForExistence(timeout: 20))
        picture("empty-today", app)
        app.buttons["set-up"].tap()
        app.buttons["Add account"].tap()
        let name = app.textFields["account-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText("Main checking")
        let floor = app.textFields["account-floor"]
        floor.tap()
        floor.typeText("250")
        app.switches["account-spends"].tap()
        let allowance = app.textFields["account-allowance"]
        allowance.tap()
        allowance.typeText("300")
        picture("account-editor", app)
        app.buttons["strip-done"].tap()
        XCTAssertTrue(app.buttons["account-Main checking"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["account-Main checking"].label.contains("$300.00 a pay period"))

        app.buttons["Add a paycheck"].tap()
        let pay = app.textFields["paycheck-amount"]
        XCTAssertTrue(pay.waitForExistence(timeout: 5))
        pay.tap()
        pay.typeText("2000")
        picture("paycheck-editor", app)
        app.buttons["strip-done"].tap()
        XCTAssertTrue(app.buttons["paycheck-Paycheck"].waitForExistence(timeout: 5))
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "payday").count, 4)
        picture("accounts-and-pay", app)

        // Today now offers a first check-in for it.
        app.buttons["Today"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Check in to start Main checking"].waitForExistence(timeout: 5))
    }

    /// Coming up by pay period, a bill edited in its row, a new one added, and the calendar.
    @MainActor func testBills() {
        let app = launch()
        app.buttons["Bills"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["This pay period"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["totals-thisPeriod"].label.contains("$1,644.19 out"))
        XCTAssertTrue(app.buttons["bill-Home payment"].exists)
        picture("bills-coming-up", app)

        let water = app.buttons["bill-City water and trash"]
        water.tap()
        let name = app.textFields["bill-name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(" pickup")
        // With the number pad up, the editor's own Done is under it; the strip on the keyboard has Done in view
        // and a button to put the keyboard away (Seth, 18 Dec 2026).
        let waterAmount = app.textFields["bill-amount"]
        waterAmount.tap()
        let stripDone = app.buttons["strip-done"]
        XCTAssertTrue(stripDone.waitForExistence(timeout: 5))
        XCTAssertTrue(stripDone.isHittable)
        XCTAssertTrue(app.buttons["hide-keyboard"].isHittable)
        XCTAssertTrue(app.descendants(matching: .any)["strip-result"].label.contains("City water and trash pickup"))
        picture("bill-editor", app)
        stripDone.tap()
        XCTAssertTrue(app.buttons["bill-City water and trash pickup"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["strip-done"].exists)

        app.buttons["add-bill"].tap()
        let newName = app.textFields["bill-name"]
        XCTAssertTrue(newName.waitForExistence(timeout: 5))
        newName.tap()
        newName.typeText("Gym")
        let amount = app.textFields["bill-amount"]
        amount.tap()
        amount.typeText("40")
        app.buttons["strip-done"].tap()
        XCTAssertTrue(app.buttons["bill-Gym"].waitForExistence(timeout: 5))

        app.buttons["Calendar"].firstMatch.tap()
        let tenth = app.buttons["day-3-10"]
        XCTAssertTrue(tenth.waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["day-3-1"].exists, "The first week of the month is shown")
        tenth.tap()
        XCTAssertTrue(app.buttons["bill-Prairie Power"].waitForExistence(timeout: 5))
        picture("bills-calendar", app)
    }

    /// The Timeline: the curve with its low point, a row opened in place, Skip with Undo, and a longer stretch.
    @MainActor func testTimeline() {
        let app = launch()
        app.buttons["Timeline"].firstMatch.tap()
        let curve = app.descendants(matching: .any)["timeline-curve"]
        XCTAssertTrue(curve.waitForExistence(timeout: 10))
        XCTAssertTrue(curve.label.contains("Lowest is"))
        picture("timeline", app)

        let water = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "timeline-City water and trash")).firstMatch
        XCTAssertTrue(water.waitForExistence(timeout: 5))
        water.tap()
        XCTAssertTrue(app.buttons["timeline-posted"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["timeline-skip"].exists && app.buttons["timeline-move"].exists)
        picture("timeline-row-open", app)
        app.buttons["timeline-skip"].tap()
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        XCTAssertTrue(water.label.contains("Skipped"))
        app.buttons["Undo"].tap()
        XCTAssertFalse(water.label.contains("Skipped"))

        app.buttons["1 year"].firstMatch.tap()
        XCTAssertTrue(curve.label.contains("1 year"))
        app.swipeUp(); app.swipeUp(); app.swipeUp()
        picture("timeline-year", app)
    }

    @MainActor func testSettings() {
        let app = launch()
        app.buttons["Settings"].firstMatch.tap()
        app.buttons["About"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["First opened"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.staticTexts["0.0.0"].exists)
        XCTAssertFalse(app.staticTexts["unknown"].exists)
        picture("about", app)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Appearance"].firstMatch.tap()
        app.buttons["theme-classicDark"].tap()
        XCTAssertTrue(app.buttons["theme-classicDark"].isSelected)
        picture("appearance", app)
        app.navigationBars.buttons.firstMatch.tap()
        app.buttons["Sample figures"].firstMatch.tap()
        app.buttons["Go to the next day"].tap()
        XCTAssertTrue(app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@ OR value CONTAINS %@", "Sat, Mar 14", "Sat, Mar 14")).firstMatch.waitForExistence(timeout: 5))
        picture("trial", app)
    }

    @MainActor func testEveryThemeIsAccessible() throws {
        for theme in ["light", "dark", "classicDark"] {
            let app = launch(theme: theme)
            picture("today-\(theme)", app)
            try audit(app, "Today, \(theme)")
            app.buttons["balance-everyday"].tap()
            type("2237.60", into: app)
            hideKeyboard(app)
            picture("check-in-\(theme)", app)
            try audit(app, "Check-in, \(theme)")
        }
    }

    @MainActor func testLargestText() throws {
        let app = launch(textSize: "UICTContentSizeCategoryAccessibilityXXXL")
        picture("largest-text-today", app)
        app.buttons["balance-everyday"].tap()
        type("2237.60", into: app)
        hideKeyboard(app)
        picture("largest-text-check-in", app)
        app.swipeUp()
        picture("largest-text-check-in-lower", app)
        XCTAssertTrue(app.buttons["save-check-in"].exists)
    }

    @MainActor private func audit(_ app: XCUIApplication, _ place: String) throws {
        let bar = app.tabBars.firstMatch.frame, top = app.navigationBars.firstMatch.frame
        try app.performAccessibilityAudit(for: [.contrast, .hitRegion, .sufficientElementDescription, .textClipped, .trait]) { issue in
            let label = issue.element?.label ?? "?", frame = issue.element?.frame ?? .zero
            // What has scrolled behind the see-through tab bar or top bar, or into the faded edge just under it, is blurred by the system. The colors
            // themselves are held to 4.5 to 1 by the Palette tests.
            let behindTabBar = issue.auditType == .contrast && (frame.maxY > bar.minY - 44 || frame.minY < top.maxY + 44)
            // Amounts are spoken as words, which are longer than the figures drawn.
            let spokenAmount = issue.auditType == .textClipped && label.contains(" dollar")
            let ignored = behindTabBar || spokenAmount
            print("AUDIT \(ignored ? "ignored" : "FOUND") \(place): \(issue.compactDescription) | \(label) | \(frame)")
            return ignored
        }
    }
}
