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
//  -uiTestAppearance <light|dark>, -mockFixture <fixture>, -uiTestBaseURL <http(s)://host[:port]>,
//  -uiTestNow <yyyy-MM-dd | ISO 8601 date-time> (fixes the app clock), -uiTestComponentGallery,
//  -uiTestListDetailBody <scenario> (LST1-6b), -uiTestSignedIn (valueless; UIT-SP-1: sign in as the mock
//  user without the login form), -uiTestDashboardDensity <detailed|compact|rows> (ui-test-speed-b S2b: the
//  dashboard's saved list view mode, applied at launch without tapping the view switch).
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
    /// -uiTestBaseURL override (host only, http/https, no path, query, fragment or user info).
    /// Applies to the real-mode generated client only; nil when absent, rejected, or in production.
    var baseURL: URL?
    /// -uiTestNow override: the fixed "now" of the app clock. nil when absent, rejected, or in production.
    var nowOverride: Date?
    /// -uiTestComponentGallery (LST1-5d): show the list detail component gallery instead of the app. Never in production.
    var showsComponentGallery = false
    /// -uiTestSignedIn (UIT-SP-1): sign in as the mock user without the login form. Never in production.
    var signedIn = false
    /// -uiTestListDetailBody <scenario> (LST1-6b): show the list detail body of a fixture scenario instead of the app.
    /// nil when absent, rejected, or in production.
    var listDetailBodyScenario: ListDetailBodyScenario?
    /// -uiTestDashboardDensity <detailed|compact|rows> (ui-test-speed-b S2b): the dashboard's saved view mode for this
    /// launch (written to the same store the view switch writes). nil when absent, rejected, or in production.
    var dashboardDensity: DashboardViewMode?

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
                // The base URL may carry credentials (user info), so it is never echoed.
                rejected.append((index, flag == "-uiTestBaseURL" ? "\(flag)=<invalid>" : "\(flag)=\(raw)"))
                return nil
            }
            return parsed
        }

        if arguments.contains("-uiTestAnimationsOff") {
            options.animationsDisabled = true
            options.reduceMotion = true
        }
        if arguments.contains("-uiTestResetState") { options.resetState = true }
        if arguments.contains("-uiTestComponentGallery") { options.showsComponentGallery = true }
        if arguments.contains("-uiTestSignedIn") { options.signedIn = true }
        options.listDetailBodyScenario = value(after: "-uiTestListDetailBody") { ListDetailBodyScenario(rawValue: $0) }
        options.dashboardDensity = value(after: "-uiTestDashboardDensity") { DashboardViewMode(rawValue: $0) }
        options.dynamicTypeSize = value(after: "-uiTestDynamicType") { DynamicTypeSizeOption(rawValue: $0) }
        options.appearance = value(after: "-uiTestAppearance") { AppearanceOption(rawValue: $0) }
        if let fixture = value(after: "-mockFixture", accept: { MockFixture(rawValue: $0) }) {
            options.fixture = fixture
        }
        options.baseURL = value(after: "-uiTestBaseURL") { Self.normalizedBaseURL($0) }
        options.nowOverride = value(after: "-uiTestNow") { Self.parsedNow($0) }
        options.rejectedArguments = rejected.sorted { $0.index < $1.index }.map(\.text)
        return options
    }

    /// `yyyy-MM-dd` (12:00 in the current calendar and time zone) or an ISO 8601 date-time with a
    /// zone designator (`Z` or an offset). Anything else, including impossible dates, is nil.
    private static func parsedNow(_ raw: String) -> Date? {
        let dateOnly = raw.split(separator: "-", omittingEmptySubsequences: false)
        if raw.count == 10, dateOnly.count == 3,
           dateOnly[0].count == 4, dateOnly[1].count == 2, dateOnly[2].count == 2,
           let year = Int(dateOnly[0]), let month = Int(dateOnly[1]), let day = Int(dateOnly[2]) {
            let calendar = Calendar.current
            let parts = DateComponents(year: year, month: month, day: day, hour: 12, minute: 0, second: 0)
            guard let date = calendar.date(from: parts) else { return nil }
            // Reject rolled-over dates such as 2031-13-45.
            let back = calendar.dateComponents([.year, .month, .day], from: date)
            return back.year == year && back.month == month && back.day == day ? date : nil
        }
        let plain = ISO8601DateFormatter()
        plain.formatOptions = [.withInternetDateTime]
        let fractional = ISO8601DateFormatter()
        fractional.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return plain.date(from: raw) ?? fractional.date(from: raw)
    }

    /// The app clock for this launch: a fixed provider at the override (in the live calendar), otherwise `live`.
    func dateProvider(live: any DateProviding) -> any DateProviding {
        guard let nowOverride else { return live }
        return FixedDateProvider(now: nowOverride, calendar: live.calendar)
    }

    /// Accepts only `http(s)://host[:port]` with an optional trailing slash; returns it without the slash.
    private static func normalizedBaseURL(_ raw: String) -> URL? {
        guard let components = URLComponents(string: raw),
              let scheme = components.scheme?.lowercased(), scheme == "http" || scheme == "https",
              let host = components.host, !host.isEmpty,
              components.user == nil, components.password == nil,
              components.query == nil, components.fragment == nil,
              components.path.isEmpty || components.path == "/"
        else { return nil }
        var clean = URLComponents()
        clean.scheme = scheme
        clean.host = host
        clean.port = components.port
        return clean.url
    }

    /// The override when present, otherwise the configured URL. Contract rule C10: host only.
    func effectiveBaseURL(configured: URL) -> URL { baseURL ?? configured }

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
