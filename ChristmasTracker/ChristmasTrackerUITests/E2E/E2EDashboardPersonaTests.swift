//
//  E2EDashboardPersonaTests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3/S4 (E2E lane A, read only, red until S4/S5): the redesigned dashboard against seeded personas
//  (API_rewrite/Docs/seed-people.md). Logs in, reads, asserts; nothing is written. Skips, never fails,
//  when the instance is down. Years come from `Calendar`, names from "Names the tests look up".
//
//  Seed assumptions (to verify on the instance, DSH-1-0 report 1.13): GET /lists may also return the
//  PUBLIC list E to every user as a following entry. That never changes rule 2 or 3 for an owner of a
//  list. DSH-7 on E2E is NOT written: no persona has a viewer, an own list and an archived list together
//  (John lacks viewer and archived, Gina lacks child and viewer), so DSH-7 stays in the mock lane.
//

import XCTest

final class E2EDashboardPersonaTests: XCTestCase {

    private static let seededPassword = "Test123!@#"

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    private var year: Int { Calendar.current.component(.year, from: Date()) }

    /// The seeded list names carry the year of the seed run. When the database was seeded in another
    /// year the lists are not found: that is an environment problem, not a product bug, so the test skips.
    private static let wrongYearSkipMessage = "E2E database appears seeded in another year; run e2e:seed -- --force"

    /// Logs the persona in through the API (to find list ids), then through the app, and waits for the dashboard.
    /// `expecting` names the seeded lists of the current year the test needs; when any is missing the
    /// test is skipped BEFORE the app is launched. Any other mismatch still fails in the test body.
    @MainActor
    private func openDashboard(
        email: String, baseURL: URL, expecting names: [String]
    ) async throws -> (home: DashboardHomeScreen, lists: [(id: String, name: String)]) {
        let api = E2EAPI(baseURL: baseURL)
        let session = try await api.login(email: email, password: Self.seededPassword)
        let lists = try await api.lists(session: session)
        let missing = names.filter { name in !lists.contains { $0.name == name } }
        if !missing.isEmpty { throw XCTSkip(Self.wrongYearSkipMessage) }

        let app = UITestLaunch.launchE2EApp(baseURL: baseURL)
        let login = LoginScreen(app: app)
        XCTAssertTrue(login.waitUntilVisible(), "The sign-in screen did not appear")
        login.signIn(email: email, password: Self.seededPassword)
        let home = DashboardHomeScreen(app: app)
        XCTAssertTrue(home.waitUntilLoaded(timeout: 40), "The dashboard did not load after signing in")
        return (home, lists)
    }

    // MARK: DSH-8 solo (real)

    @MainActor
    func testDSH8_solo_paulaOwnsAnUnsharedListAndSeesRule2() async throws {
        let baseURL = try await E2EEnvironment.skipUnlessReachable()
        let ownName = "Paula's \(year) Public Wishlist"
        let (home, lists) = try await openDashboard(
            email: "paula.public@example.com", baseURL: baseURL, expecting: [ownName]
        )

        XCTAssertTrue(home.sentence.label.contains("Invite family to your list"), "sentence: \(home.sentence.label)")
        let own = try XCTUnwrap(lists.first { $0.name == ownName }, "list E was not returned to Paula")
        let entry = home.entry(id: own.id)
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "Paula's own list is not shown")
        XCTAssertEqual(DashboardHomeScreen.value(of: entry), "", "an own list shows a value")
        XCTAssertEqual(home.tag(id: own.id).label, "Not shared yet")
        XCTAssertFalse(home.sectionShopping.exists, "Paula has nothing she can buy on")
    }

    @MainActor
    func testDSH8_solo_danaOwnsAListSharedWithTwoAndSeesRule3() async throws {
        let baseURL = try await E2EEnvironment.skipUnlessReachable()
        let ownName = "Dana's \(year) Wishlist (viewer case)"
        let (home, lists) = try await openDashboard(
            email: "dana.owner@example.com", baseURL: baseURL, expecting: [ownName]
        )

        XCTAssertTrue(home.sentence.label.contains("Your list is ready"), "sentence: \(home.sentence.label)")
        let own = try XCTUnwrap(lists.first { $0.name == ownName }, "list D was not returned to Dana")
        let entry = home.entry(id: own.id)
        XCTAssertTrue(entry.waitForExistence(timeout: 20), "Dana's own list is not shown")
        XCTAssertEqual(DashboardHomeScreen.value(of: entry), "", "an own list shows a value")
        XCTAssertEqual(home.tag(id: own.id).label, "Shared with 2")
        XCTAssertFalse(home.sectionShopping.exists, "Dana has nothing she can buy on")
    }

    // MARK: DSH-4 over (real)

    @MainActor
    func testDSH4_over_hankSeesIvanOverHisCurrentYearLimitAndNoTagOnLastYearsList() async throws {
        let baseURL = try await E2EEnvironment.skipUnlessReachable()
        let currentName = "Ivan's \(year) Wishlist (quantity case)"
        let previousName = "Ivan's \(year - 1) Wishlist (history case)"
        let (home, lists) = try await openDashboard(
            email: "hank.history@example.com", baseURL: baseURL, expecting: [currentName, previousName]
        )

        // Hank's budget for the current year: Ivan 45.00 spent of a 30.00 limit.
        let sentence = home.sentence.label
        XCTAssertTrue(sentence.contains("over budget for"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Ivan"), "rule 4 names the wrong person: \(sentence)")
        XCTAssertTrue(sentence.contains("$15.00"), "sentence: \(sentence)")
        XCTAssertTrue(sentence.contains("Over budget"), "the alert chip words are missing")

        let current = try XCTUnwrap(lists.first { $0.name == currentName }, "Ivan's current-year list is missing")
        let previous = try XCTUnwrap(lists.first { $0.name == previousName }, "Ivan's previous-year list is missing")

        // The entries can be below the fold: scroll to each before asserting on it (`reveal` is bounded).
        let currentEntry = home.entry(id: current.id)
        XCTAssertTrue(currentEntry.waitForExistence(timeout: 20), "Ivan's current-year list is not shown")
        let tag = home.tag(id: current.id)
        XCTAssertTrue(home.reveal(tag), "Ivan's current-year list has no tag")
        XCTAssertEqual(tag.label, "Over by $15.00")
        let previousEntry = home.entry(id: previous.id)
        XCTAssertTrue(home.reveal(previousEntry), "Ivan's previous-year list is not shown")
        // The absence check is only meaningful once the entry itself has been scrolled into the tree.
        XCTAssertFalse(home.tag(id: previous.id).exists, "year rule: the previous-year list must show no tag")
    }
}
