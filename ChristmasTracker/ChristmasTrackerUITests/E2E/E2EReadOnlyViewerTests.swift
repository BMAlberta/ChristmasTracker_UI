//
//  E2EReadOnlyViewerTests.swift
//  ChristmasTrackerUITests
//
//  UT2 (E2E lane, read only): Vera is a VIEWER of Dana's seeded list. She can open it and see the
//  items, but sees no gift activity (no status, no purchased-by, no counts). Nothing is written.
//  Skips, never fails, when the E2E instance is down.
//

import XCTest

final class E2EReadOnlyViewerTests: XCTestCase {

    private static let viewerEmail = "vera.viewer@example.com"
    private static let seededPassword = "Test123!@#"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testViewerSeesListWithoutGiftActivity() async throws {
        let baseURL = try await E2EEnvironment.skipUnlessReachable()

        // Find the list id through the API (the year comes from the calendar, never a literal).
        let year = Calendar.current.component(.year, from: Date())
        let listName = "Dana's \(year) Wishlist (viewer case)"
        let api = E2EAPI(baseURL: baseURL)
        let session = try await api.login(email: Self.viewerEmail, password: Self.seededPassword)
        let lists = try await api.lists(session: session)
        let seeded = try XCTUnwrap(
            lists.first(where: { $0.name == listName }),
            "The seeded viewer list was not returned to the viewer: \(listName)"
        )

        let app = UITestLaunch.launchE2EApp(baseURL: baseURL)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: Self.viewerEmail, password: Self.seededPassword)

        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.root.waitForExistence(timeout: 15), "The lists screen did not appear after signing in")
        let card = home.card(id: seeded.id)
        XCTAssertTrue(card.waitForExistence(timeout: 25), "The viewer list card (dashboard.card.<id>) is not shown")
        card.tap()

        let detail = ListDetailScreen(app: app)
        XCTAssertTrue(detail.waitUntilVisible(), "The list detail screen did not appear")

        // Copy: the item names are visible.
        let kettle = detail.element(labelContaining: "Viewer case Kettle")
        let backpack = detail.element(labelContaining: "Viewer case Backpack")
        XCTAssertTrue(kettle.waitForExistence(timeout: 20), "Item 'Viewer case Kettle' is not shown")
        XCTAssertTrue(backpack.waitForExistence(timeout: 20), "Item 'Viewer case Backpack' is not shown")

        // Copy: no status wording in the item rows (the Backpack is PURCHASED on the server).
        for label in [kettle.label, backpack.label] {
            // The new row labels (LST1-6c) say "Bought by you", "Already bought" and "Surprise" for a sighted view.
            for word in ["Purchased", "Available", "Partial", "Shipped", "Wrapped", "Gifted", "bought", "Bought", "Surprise"] {
                XCTAssertFalse(label.contains(word), "An item row shows gift activity wording: \(word)")
            }
        }

        // Identifiers (LST1-6c): no stat cell, no Buy button and no old status marker or count card anywhere.
        XCTAssertEqual(detail.statCells.count, 0, "Stat cells are shown to a viewer")
        XCTAssertEqual(detail.buyButtons.count, 0, "Buy buttons are shown to a viewer")
        XCTAssertEqual(detail.retiredElements.count, 0, "An identifier of the old screen is shown to a viewer")
    }
}
