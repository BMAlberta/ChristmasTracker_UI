//
//  UITestLaunch.swift
//  ChristmasTrackerUITests
//
//  UT1b: builds the launch arguments and the app for UI tests in mock mode (no server).
//

import XCTest

enum UITestLaunch {

    /// The base arguments every UI test uses: mock API mode, animations off, a clean launch state.
    static let baseArguments = ["-apiModeOverride", "mock", "-uiTestAnimationsOff", "-uiTestResetState"]

    /// The launch arguments, with optional fixture, dynamic type size and appearance.
    static func arguments(fixture: String? = nil, dynamicType: String? = nil, appearance: String? = nil) -> [String] {
        var arguments = baseArguments
        if let fixture { arguments += ["-mockFixture", fixture] }
        if let dynamicType { arguments += ["-uiTestDynamicType", dynamicType] }
        if let appearance { arguments += ["-uiTestAppearance", appearance] }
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
    static func launchApp(fixture: String? = nil, dynamicType: String? = nil, appearance: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments(fixture: fixture, dynamicType: dynamicType, appearance: appearance)
        app.launch()
        return app
    }
}
