//
//  ListDetailUITestCase.swift
//  ChristmasTrackerUITests
//
//  LST1-9: shared base of the new list detail UI test classes (no tests of its own). Opens a list from the
//  Dashboard with a fixture, opens the actions and members sheets, and reads plain words (the labels can carry
//  non-breaking spaces between a number and its unit).
//

import XCTest

class ListDetailUITestCase: DashboardUITestCase {

    /// Launches `fixture`, signs in and opens the list `id` from its Dashboard entry.
    @MainActor
    func openList(
        _ id: String, fixture: String = "standard", dynamicType: String? = nil, appearance: String? = nil
    ) -> (home: DashboardHomeScreen, detail: ListDetailScreen) {
        let home = launchWithSystemSize(fixture: fixture, dynamicType: dynamicType, appearance: appearance)
        return (home, openList(id, from: home))
    }

    /// The LST1-9 classes ask for large text the SYSTEM way: the `-uiTestDynamicType` root override did not reach
    /// presented sheets (measured: List actions title 29pt tall at "accessibility5"). Other sizes keep the override.
    @MainActor
    func launchWithSystemSize(fixture: String, dynamicType: String?, appearance: String?) -> DashboardHomeScreen {
        let system = dynamicType == "accessibility5" ? "UICTContentSizeCategoryAccessibilityXXXL" : nil
        return launchDashboard(
            fixture: fixture, dynamicType: system == nil ? dynamicType : nil, appearance: appearance,
            systemContentSize: system
        )
    }

    @MainActor
    func openList(_ id: String, from home: DashboardHomeScreen) -> ListDetailScreen {
        openListDetail(tapping: scrollIntoView(id, on: home), app: home.app)
    }

    /// Scrolls the Dashboard until the entry of `id` is on screen AND the scrolling has stopped: a tap on a
    /// scroll view that is still decelerating only stops it (with 13 lists the last swipe leaves the entry moving,
    /// which made the first versions of the LST1-9 tests miss the card). The wait reads the frame until it repeats.
    @MainActor
    func scrollIntoView(_ id: String, on home: DashboardHomeScreen) -> XCUIElement {
        let entry = home.entry(id: id)
        XCTAssertTrue(home.reveal(entry, maxSwipes: 14), "the entry of \(id) is not on the dashboard")
        var swipes = 0
        while entry.frame.maxY > home.screenFrame.height - 140, swipes < 10 {
            home.app.swipeUp()
            swipes += 1
        }
        waitUntilStill(entry)
        return entry
    }

    /// Reads the frame of `element` until two reads in a row agree (the scrolling has settled) or `timeout` passes.
    @MainActor
    func waitUntilStill(_ element: XCUIElement, timeout: TimeInterval = 5) {
        let deadline = Date().addingTimeInterval(timeout)
        var last = element.frame
        var repeats = 0
        while repeats < 2, Date() < deadline {
            let current = element.frame
            if current == last {
                repeats += 1
            } else {
                repeats = 0
                last = current
            }
        }
    }

    @MainActor
    func openActions(_ detail: ListDetailScreen) {
        XCTAssertTrue(detail.menuButton.waitForExistence(timeout: 15), "list.menu is missing")
        detail.menuButton.tap()
        XCTAssertTrue(
            detail.app.staticTexts["List actions"].waitForExistence(timeout: 10), "the List actions sheet did not open"
        )
    }

    @MainActor
    func openMembers(_ detail: ListDetailScreen) {
        openActions(detail)
        detail.app.buttons[UITestIdentifiers.ListBody.menuMembers].tap()
        XCTAssertTrue(
            detail.app.buttons[UITestIdentifiers.Sheets.membersClose].waitForExistence(timeout: 10),
            "the members sheet did not open"
        )
    }

    /// Opens the Buy sheet of `id` and waits for it.
    @MainActor
    func openBuySheet(_ detail: ListDetailScreen, item id: String) -> BuySheetScreen {
        XCTAssertTrue(detail.buy(id: id).waitForExistence(timeout: 10), "\(id) has no Buy button")
        detail.buy(id: id).tap()
        let sheet = BuySheetScreen(app: detail.app)
        XCTAssertTrue(sheet.waitUntilVisible(), "Buy did not open the record purchase sheet")
        return sheet
    }

    /// The words of an element with every non-breaking space turned into an ordinary one.
    func plain(_ text: String) -> String {
        text.replacingOccurrences(of: "\u{00A0}", with: " ").replacingOccurrences(of: "\u{202F}", with: " ")
    }

    /// Waits (event, no sleep) until `predicate` holds for `element`.
    @MainActor
    @discardableResult
    func wait(_ element: XCUIElement, until format: String, _ argument: String, timeout: TimeInterval = 15) -> Bool {
        let predicate = NSPredicate(format: format, argument)
        return XCTWaiter().wait(
            for: [XCTNSPredicateExpectation(predicate: predicate, object: element)], timeout: timeout
        ) == .completed
    }

    /// Swipes up (bounded) until `element` is hittable.
    @MainActor
    @discardableResult
    func scrollUntilHittable(_ element: XCUIElement, in app: XCUIApplication, maxSwipes: Int = 12) -> Bool {
        var swipes = 0
        while !element.isHittable, swipes < maxSwipes {
            app.swipeUp()
            swipes += 1
        }
        return element.isHittable
    }
}
