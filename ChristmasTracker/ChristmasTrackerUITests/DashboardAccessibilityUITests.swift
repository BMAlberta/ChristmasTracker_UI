//
//  DashboardAccessibilityUITests.swift
//  ChristmasTrackerUITests
//
//  DSH1-S3 (mock lane, red until S4/S5): DSH-14 large text. The `dashStress` fixture (every section
//  filled, alert and warn states) at the largest Dynamic Type size, in light and dark, with the system
//  accessibility audit for dynamic type, clipped text, hit regions, element descriptions and traits.
//
//  The audit fails the test on ANY issue (no handler). If it reports a false positive that cannot be
//  judged yet (the DSH-1-0 report names the gradient header and the dynamic type audit), the implementer
//  narrows it with a documented issue handler for that one issue, never an audit-wide opt out.
//

import XCTest

final class DashboardAccessibilityUITests: DashboardUITestCase {

    private static let auditTypes: XCUIAccessibilityAuditType = [
        .dynamicType, .textClipped, .hitRegion, .sufficientElementDescription, .trait
    ]

    @MainActor
    private func auditLargestText(appearance: String) throws {
        let home = launchDashboard(fixture: "dashStress", dynamicType: "accessibility5", appearance: appearance)
        XCTAssertTrue(home.header.exists, "dashboard.header is missing at the largest text size")
        for element in [home.statBought, home.statSpent, home.statBudget, home.sectionShopping] {
            XCTAssertTrue(element.exists, "an element is missing at the largest text size")
        }
        try home.app.performAccessibilityAudit(for: Self.auditTypes)
    }

    @MainActor
    func testDSH14_largeText_accessibility5LightPassesTheAudit() throws {
        try auditLargestText(appearance: "light")
    }

    @MainActor
    func testDSH14_largeText_accessibility5DarkPassesTheAudit() throws {
        try auditLargestText(appearance: "dark")
    }
}
