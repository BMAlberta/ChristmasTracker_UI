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

    /// A launched app in mock mode.
    @MainActor
    static func launchApp(fixture: String? = nil, dynamicType: String? = nil, appearance: String? = nil) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = arguments(fixture: fixture, dynamicType: dynamicType, appearance: appearance)
        app.launch()
        return app
    }
}
