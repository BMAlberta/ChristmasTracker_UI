//
//  UITestLaunch.swift
//  ChristmasTrackerUITests
//
//  UT1b: builds the launch arguments and the app for UI tests in mock mode (no server).
//

import XCTest

/// ui-test-speed-b S2c: which modes the screenshot packs run. Light only by default; `CT_SCREENSHOT_MATRIX=full` adds
/// dark, accessibility5 and accessibility5-dark (a category design review sets it). `scripts/ui-test.sh` forwards the
/// variable to the test runner as `TEST_RUNNER_CT_SCREENSHOT_MATRIX`, which the runner sees as `CT_SCREENSHOT_MATRIX`.
enum ScreenshotMatrix {
    static let isFull: Bool = ProcessInfo.processInfo.environment["CT_SCREENSHOT_MATRIX"] == "full"
}

enum UITestLaunch {

    /// The base arguments every UI test uses: mock API mode, animations off, a clean launch state.
    static let baseArguments = ["-apiModeOverride", "mock", "-uiTestAnimationsOff", "-uiTestResetState"]

    /// The launch arguments, with optional fixture, dynamic type size and appearance.
    /// DSH1-S3 (additive): `now` pins the app clock (`-uiTestNow <yyyy-MM-dd>`); `resetState: false`
    /// omits `-uiTestResetState` for a relaunch that must keep the previous launch's device state.
    /// ui-test-speed-b S2b: `dashboardDensity` (`detailed`, `compact` or `rows`) sets the dashboard's saved view mode
    /// at launch (`-uiTestDashboardDensity`), so a test needs no tap on the view switch.
    static func arguments(
        fixture: String? = nil, dynamicType: String? = nil, appearance: String? = nil,
        now: String? = nil, resetState: Bool = true, systemContentSize: String? = nil, signedIn: Bool = false,
        dashboardDensity: String? = nil
    ) -> [String] {
        var arguments = resetState ? baseArguments : baseArguments.filter { $0 != "-uiTestResetState" }
        // LST1-9: the SYSTEM way (UIKit reads it for every window, so presented sheets scale too), e.g.
        // `UICTContentSizeCategoryAccessibilityXXXL`. `-uiTestDynamicType` is a SwiftUI environment override on the root.
        if let systemContentSize { arguments += ["-UIPreferredContentSizeCategoryName", systemContentSize] }
        if let fixture { arguments += ["-mockFixture", fixture] }
        if let dynamicType { arguments += ["-uiTestDynamicType", dynamicType] }
        if let appearance { arguments += ["-uiTestAppearance", appearance] }
        if let now { arguments += ["-uiTestNow", now] }
        // UIT-SP-1: sign in as the mock user without the login form (no "Save Password?" sheet).
        if signedIn { arguments.append("-uiTestSignedIn") }
        if let dashboardDensity { arguments += ["-uiTestDashboardDensity", dashboardDensity] }
        return arguments
    }

    /// UT2: the launch arguments of the E2E lane: the real API at `baseURL` instead of the mock.
    static func e2e(baseURL: URL) -> [String] {
        ["-apiModeOverride", "real", "-uiTestAnimationsOff", "-uiTestResetState",
         "-uiTestBaseURL", baseURL.absoluteString]
    }

    /// UT2: a launched app in the E2E lane (real API at `baseURL`).
    @MainActor
    static func launchE2EApp(baseURL: URL) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = e2e(baseURL: baseURL)
        app.launch()
        return app
    }

    /// A launched app in mock mode.
    @MainActor
    static func launchApp(
        fixture: String? = nil, dynamicType: String? = nil, appearance: String? = nil,
        now: String? = nil, resetState: Bool = true, systemContentSize: String? = nil, signedIn: Bool = false,
        dashboardDensity: String? = nil
    ) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments(
            fixture: fixture, dynamicType: dynamicType, appearance: appearance, now: now, resetState: resetState,
            systemContentSize: systemContentSize, signedIn: signedIn, dashboardDensity: dashboardDensity
        )
        app.launch()
        return app
    }

    /// DSH1-S3: a launch WITHOUT `-uiTestResetState`, so device state of the previous launch (the saved
    /// view mode) is kept. Pass the same fixture and clock as the first launch.
    @MainActor
    static func relaunchKeepingState(fixture: String? = nil, now: String? = nil) -> XCUIApplication {
        launchApp(fixture: fixture, now: now, resetState: false, signedIn: true)
    }
}
