//
//  UITestLaunchOptions.swift
//  ChristmasTracker
//
//  UT1b: launch arguments read by the UI tests. Non-production only: `parse` returns `.none` when the
//  environment is production, whatever the arguments (mirrors MockVersionState.parse).
//
//  -uiTestAnimationsOff disables animations; Reduce Motion is recorded in `reduceMotion` only (no
//  consumer reads it). Unknown or missing values land in `rejectedArguments`; the app stops at launch.
//
//  Flags: -uiTestAnimationsOff, -uiTestResetState, -uiTestDynamicType <size>,
//  -uiTestAppearance <light|dark>, -mockFixture <fixture>.
//

import Foundation

nonisolated struct UITestLaunchOptions: Equatable, Sendable {

    enum DynamicTypeSizeOption: String, Equatable, Sendable, CaseIterable {
        case xSmall, small, medium, large, xLarge, xxLarge, xxxLarge
        case accessibility1, accessibility2, accessibility3, accessibility4, accessibility5
    }

    enum AppearanceOption: String, Equatable, Sendable, CaseIterable {
        case light, dark
    }

    var animationsDisabled: Bool
    var reduceMotion: Bool
    var dynamicTypeSize: DynamicTypeSizeOption?
    var appearance: AppearanceOption?
    var fixture: MockFixture
    var resetState: Bool
    /// Value flags with an unknown or missing value, as "<flag>=<value>" or "<flag>=<missing>", in
    /// argument order. Flags and fixture names only, never secrets.
    var rejectedArguments: [String] = []

    static let none = UITestLaunchOptions(
        animationsDisabled: false, reduceMotion: false, dynamicTypeSize: nil,
        appearance: nil, fixture: .standard, resetState: false, rejectedArguments: []
    )

    /// Parses the process arguments. Returns `.none` in production.
    static func parse(arguments: [String], isProductionEnvironment: Bool) -> UITestLaunchOptions {
        if isProductionEnvironment { return .none }
        var options = UITestLaunchOptions.none
        var rejected: [(index: Int, text: String)] = []

        /// Returns the value following `flag`, recording a rejection when it is missing or `accept` fails.
        func value<T>(after flag: String, accept: (String) -> T?) -> T? {
            guard let index = arguments.firstIndex(of: flag) else { return nil }
            let raw: String? = index + 1 < arguments.count && !arguments[index + 1].hasPrefix("-")
                ? arguments[index + 1] : nil
            guard let raw else {
                rejected.append((index, "\(flag)=<missing>"))
                return nil
            }
            guard let parsed = accept(raw) else {
                rejected.append((index, "\(flag)=\(raw)"))
                return nil
            }
            return parsed
        }

        if arguments.contains("-uiTestAnimationsOff") {
            options.animationsDisabled = true
            options.reduceMotion = true
        }
        if arguments.contains("-uiTestResetState") { options.resetState = true }
        options.dynamicTypeSize = value(after: "-uiTestDynamicType") { DynamicTypeSizeOption(rawValue: $0) }
        options.appearance = value(after: "-uiTestAppearance") { AppearanceOption(rawValue: $0) }
        if let fixture = value(after: "-mockFixture", accept: { MockFixture(rawValue: $0) }) {
            options.fixture = fixture
        }
        options.rejectedArguments = rejected.sorted { $0.index < $1.index }.map(\.text)
        return options
    }

    /// True when every recognized flag carried a usable value.
    var isValid: Bool { rejectedArguments.isEmpty }

    /// Reads the real process arguments and environment.
    @MainActor
    static func current() -> UITestLaunchOptions {
        let environment = AppConfiguration.appEnvironment
            .trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return parse(arguments: ProcessInfo.processInfo.arguments, isProductionEnvironment: environment == "production")
    }

    /// Runs the reset exactly once when requested. Never in production (`parse` already returns `.none`).
    func resetIfRequested(using resetter: any LaunchStateResetting) async {
        guard resetState else { return }
        await resetter.resetAll()
    }
}
