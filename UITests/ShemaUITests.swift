import XCTest

final class ShemaUITests: XCTestCase {
    private var app = XCUIApplication()

    override func setUp() { continueAfterFailure = false }

    private func launch(guide: Bool = false, night: String = "3") {
        app.launchEnvironment = ["UITEST_RESET": "1", "UITEST_NIGHT": night]
        app.launchArguments = guide ? [] : ["-seenGuide", "YES"]
        app.launch()
    }

    private func shot(_ name: String) {
        Thread.sleep(forTimeInterval: 1) // let sheets and page turns finish
        let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        a.name = name
        a.lifetime = .keepAlways
        add(a)
    }

    private func audit(_ name: String) {
        shot(name)
        do {
            try app.performAccessibilityAudit { issue in
                print("AUDIT \(name): \(issue.compactDescription) | \(issue.element?.label.prefix(40) ?? "-")")
                return true // report only
            }
        } catch { print("AUDIT \(name): failed to run \(error)") }
    }

    private func tap(_ label: String) {
        let button = app.buttons[label].firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 15), "missing button \(label)")
        for _ in 0..<6 where !button.isHittable { app.swipeUp() }
        button.tap()
    }

    private func scroll(to element: XCUIElement, max: Int = 90) {
        // far away: fast; close: slow; passed it: back up
        let height = app.frame.height
        for _ in 0..<max where !(element.exists && element.isHittable) {
            let y = element.exists ? element.frame.midY : height * 10
            if y < height * 0.2 { app.swipeDown(velocity: .slow) }
            else { app.swipeUp(velocity: y > height * 3 ? .fast : .slow) }
        }
        XCTAssertTrue(element.exists && element.isHittable, "not reached: \(element)")
    }

    func testFirstRunGuide() {
        launch(guide: true)
        XCTAssertTrue(app.buttons["דלג"].waitForExistence(timeout: 15))
        shot("0-guide-1")
        tap("הלאה")
        tap("הלאה")
        shot("0-guide-3")
        tap("נוסח ספרד")
        tap("לקריאה")
        XCTAssertTrue(app.buttons["נוסח ספרד"].waitForExistence(timeout: 10))
        audit("1-home-sefard")
        tap("מדריך")
        tap("דלג")
        XCTAssertTrue(app.buttons["מדריך"].waitForExistence(timeout: 10))
    }

    func testReadToTheEndAndCount() {
        launch()
        XCTAssertTrue(app.buttons["נוסח אשכנז"].waitForExistence(timeout: 15))
        audit("2-home")
        let counter = app.buttons["count-20"]
        scroll(to: counter)
        for _ in 0..<3 { counter.tap() }
        XCTAssertEqual((counter.value as? String)?.contains("3 מתוך 3"), true, "\(String(describing: counter.value))")
        audit("3-counted")
        counter.tap()
        XCTAssertEqual((counter.value as? String)?.contains("0 מתוך 3"), true)
        scroll(to: app.buttons["להתחיל מההתחלה"])
        app.swipeUp() // to the very bottom
        XCTAssertTrue(app.staticTexts["לילה טוב"].exists)
        shot("4-good-night")
        let sky = app.descendants(matching: .any)["sky"].firstMatch
        XCTAssertEqual((sky.value as? String)?.contains("100"), true, "\(String(describing: sky.value))")
        app.buttons["להתחיל מההתחלה"].tap()
        XCTAssertTrue(app.staticTexts["קריאת שמע שעל המיטה"].firstMatch.waitForExistence(timeout: 10))
    }

    func testEdotVidduiAndTonight() {
        launch()
        tap("נוסח אשכנז")
        shot("5-nusach-sheet")
        tap("נוסח עדות המזרח")
        XCTAssertTrue(app.buttons["נוסח עדות המזרח"].waitForExistence(timeout: 10))
        shot("6-edot")
        let open = app.buttons["לפתוח את הוידוי"]
        scroll(to: open)
        audit("7-viddui-folded")
        open.tap()
        XCTAssertTrue(app.buttons["לסגור את הוידוי"].waitForExistence(timeout: 10))
        let tonight = app.buttons["count-23"]
        scroll(to: tonight)
        shot("8-tonight")
        XCTAssertFalse(app.buttons["count-22"].exists)
    }

    func testSettingsAndNotificationsDeclined() {
        launch()
        tap("הגדרות")
        audit("9-settings")
        let toggle = app.switches["להזכיר לי כל לילה"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: 10))
        let knob = toggle.switches.firstMatch
        (knob.exists ? knob : toggle).tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let deny = springboard.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Don'")).firstMatch
        XCTAssertTrue(deny.waitForExistence(timeout: 15), "no permission prompt")
        deny.tap()
        XCTAssertTrue(app.buttons["לפתוח את הגדרות הטלפון"].waitForExistence(timeout: 10))
        shot("10-denied")
        for _ in 0..<4 { app.swipeUp() }
        shot("11-settings-bottom")
        tap("סגור")
        XCTAssertTrue(app.buttons["נוסח אשכנז"].waitForExistence(timeout: 10))
    }
}
