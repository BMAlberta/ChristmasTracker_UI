//
//  UITestLaunchOptionsTests.swift
//  ChristmasTrackerTests
//
//  UT1b (criterion A): the UI test launch argument parser. Non-production only: a production
//  environment always yields `.none`, whatever the arguments.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("UI test launch options Tests")
struct UITestLaunchOptionsTests {

    private func parse(_ arguments: [String], production: Bool = false) -> UITestLaunchOptions {
        UITestLaunchOptions.parse(arguments: arguments, isProductionEnvironment: production)
    }

    // MARK: Defaults

    @Test("none is all off with the standard fixture")
    func noneValue() {
        let none = UITestLaunchOptions.none
        #expect(none.animationsDisabled == false)
        #expect(none.reduceMotion == false)
        #expect(none.dynamicTypeSize == nil)
        #expect(none.appearance == nil)
        #expect(none.fixture == .standard)
        #expect(none.resetState == false)
        #expect(none.rejectedArguments.isEmpty)
        #expect(none.isValid)
    }

    @Test("no arguments yields none")
    func emptyArguments() {
        #expect(parse([]) == .none)
    }

    @Test("an argv with only unrelated arguments yields none")
    func unrelatedArguments() {
        #expect(parse(["/path/App", "-apiModeOverride", "mock", "-somethingElse"]) == .none)
    }

    // MARK: Each flag

    @Test("-uiTestAnimationsOff sets animationsDisabled and reduceMotion")
    func animationsOff() {
        let options = parse(["-uiTestAnimationsOff"])
        #expect(options.animationsDisabled)
        #expect(options.reduceMotion)
        #expect(options.dynamicTypeSize == nil)
        #expect(options.appearance == nil)
        #expect(options.fixture == .standard)
        #expect(options.resetState == false)
    }

    @Test("-uiTestResetState sets resetState only")
    func resetState() {
        let options = parse(["-uiTestResetState"])
        #expect(options.resetState)
        #expect(options.animationsDisabled == false)
        #expect(options.reduceMotion == false)
    }

    @Test("-uiTestDynamicType maps every size name",
          arguments: [
            "xSmall", "small", "medium", "large", "xLarge", "xxLarge", "xxxLarge",
            "accessibility1", "accessibility2", "accessibility3", "accessibility4", "accessibility5"
          ])
    func dynamicType(name: String) throws {
        let expected = try #require(UITestLaunchOptions.DynamicTypeSizeOption(rawValue: name))
        #expect(parse(["-uiTestDynamicType", name]).dynamicTypeSize == expected)
    }

    @Test("the dynamic type option has exactly the twelve documented cases")
    func dynamicTypeCases() {
        let names = [
            "xSmall", "small", "medium", "large", "xLarge", "xxLarge", "xxxLarge",
            "accessibility1", "accessibility2", "accessibility3", "accessibility4", "accessibility5"
        ]
        for name in names {
            #expect(UITestLaunchOptions.DynamicTypeSizeOption(rawValue: name)?.rawValue == name)
        }
    }

    @Test("-uiTestAppearance maps light and dark")
    func appearance() {
        #expect(parse(["-uiTestAppearance", "light"]).appearance == .light)
        #expect(parse(["-uiTestAppearance", "dark"]).appearance == .dark)
        #expect(UITestLaunchOptions.AppearanceOption.light.rawValue == "light")
        #expect(UITestLaunchOptions.AppearanceOption.dark.rawValue == "dark")
    }

    @Test("-mockFixture maps every fixture name", arguments: MockFixture.allCases)
    func fixtureNames(fixture: MockFixture) {
        #expect(parse(["-mockFixture", fixture.rawValue]).fixture == fixture)
    }

    // MARK: Unknown and missing values

    @Test("an unknown dynamic type name is ignored")
    func unknownDynamicType() {
        #expect(parse(["-uiTestDynamicType", "gigantic"]).dynamicTypeSize == nil)
    }

    @Test("an unknown appearance is ignored")
    func unknownAppearance() {
        #expect(parse(["-uiTestAppearance", "sepia"]).appearance == nil)
    }

    @Test("an unknown fixture falls back to standard")
    func unknownFixture() {
        #expect(parse(["-mockFixture", "doesNotExist"]).fixture == .standard)
    }

    @Test("a value flag with no value (last argument) is ignored")
    func missingValueAtEnd() {
        #expect(parse(["-uiTestDynamicType"]).dynamicTypeSize == nil)
        #expect(parse(["-uiTestAppearance"]).appearance == nil)
        #expect(parse(["-mockFixture"]).fixture == .standard)
        #expect(parse(["-uiTestDynamicType"]).dynamicTypeSize == nil)
    }

    @Test("a value flag followed by another flag does not swallow it")
    func missingValueBeforeFlag() {
        let options = parse(["-uiTestAppearance", "-uiTestAnimationsOff", "-uiTestResetState"])
        #expect(options.appearance == nil)
        #expect(options.animationsDisabled)
        #expect(options.resetState)
    }

    @Test("value names are case sensitive like the raw values")
    func caseSensitive() {
        #expect(parse(["-uiTestAppearance", "Dark"]).appearance == nil)
        #expect(parse(["-mockFixture", "STANDARD"]).fixture == .standard)
    }

    // MARK: Combination and order

    private static let combined = [
        "-uiTestAnimationsOff", "-uiTestDynamicType", "accessibility3", "-uiTestAppearance", "dark",
        "-mockFixture", "budgetNearLimit", "-uiTestResetState"
    ]

    @Test("all flags together")
    func allFlags() {
        let options = parse(Self.combined)
        #expect(options.animationsDisabled)
        #expect(options.reduceMotion)
        #expect(options.dynamicTypeSize == .accessibility3)
        #expect(options.appearance == .dark)
        #expect(options.fixture == .budgetNearLimit)
        #expect(options.resetState)
    }

    @Test("flag order does not matter")
    func orderIndependent() {
        let expected = parse(Self.combined)
        let reversedPairs = [
            "-uiTestResetState", "-mockFixture", "budgetNearLimit", "-uiTestAppearance", "dark",
            "-uiTestDynamicType", "accessibility3", "-uiTestAnimationsOff"
        ]
        #expect(parse(reversedPairs) == expected)
        #expect(parse(["-apiModeOverride", "mock"] + Self.combined) == expected)
        #expect(parse(Self.combined + ["-apiModeOverride", "mock"]) == expected)
    }

    // MARK: Production

    @Test("production always returns none, whatever the arguments")
    func productionIsNone() {
        #expect(parse(Self.combined, production: true) == .none)
        #expect(parse(["-uiTestAnimationsOff"], production: true) == .none)
        #expect(parse(["-uiTestResetState"], production: true) == .none)
        #expect(parse(["-mockFixture", "emptyLists"], production: true) == .none)
        #expect(parse([], production: true) == .none)
    }

    @Test("the same arguments are honored outside production")
    func nonProductionHonors() {
        #expect(parse(["-uiTestResetState"], production: false).resetState)
    }

    // MARK: Rejected arguments (fail fast)

    @Test("valid arguments produce an empty rejected list and are valid")
    func validIsEmpty() {
        let options = parse(Self.combined)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
        #expect(parse([]).rejectedArguments.isEmpty)
        #expect(parse(["-apiModeOverride", "mock", "-somethingElse"]).isValid)
    }

    @Test("an unknown dynamic type is rejected as flag=value")
    func rejectUnknownDynamicType() {
        let options = parse(["-uiTestDynamicType", "gigantic"])
        #expect(options.rejectedArguments == ["-uiTestDynamicType=gigantic"])
        #expect(options.isValid == false)
        #expect(options.dynamicTypeSize == nil)
    }

    @Test("an unknown appearance is rejected as flag=value")
    func rejectUnknownAppearance() {
        let options = parse(["-uiTestAppearance", "sepia"])
        #expect(options.rejectedArguments == ["-uiTestAppearance=sepia"])
        #expect(options.isValid == false)
        #expect(options.appearance == nil)
    }

    @Test("an unknown fixture is rejected as flag=value and stays standard")
    func rejectUnknownFixture() {
        let options = parse(["-mockFixture", "doesNotExist"])
        #expect(options.rejectedArguments == ["-mockFixture=doesNotExist"])
        #expect(options.isValid == false)
        #expect(options.fixture == .standard)
    }

    @Test("a wrong-case value is rejected")
    func rejectWrongCase() {
        #expect(parse(["-uiTestAppearance", "Dark"]).rejectedArguments == ["-uiTestAppearance=Dark"])
    }

    @Test("a value flag at the end of the arguments is rejected as flag=<missing>")
    func rejectMissingAtEnd() {
        #expect(parse(["-uiTestDynamicType"]).rejectedArguments == ["-uiTestDynamicType=<missing>"])
        #expect(parse(["-uiTestAppearance"]).rejectedArguments == ["-uiTestAppearance=<missing>"])
        #expect(parse(["-mockFixture"]).rejectedArguments == ["-mockFixture=<missing>"])
        #expect(parse(["-mockFixture"]).isValid == false)
    }

    @Test("a value flag followed by another flag is rejected as missing and the next flag still applies")
    func rejectMissingBeforeFlag() {
        let options = parse(["-uiTestAppearance", "-uiTestAnimationsOff", "-uiTestResetState"])
        #expect(options.rejectedArguments == ["-uiTestAppearance=<missing>"])
        #expect(options.appearance == nil)
        #expect(options.animationsDisabled)
        #expect(options.resetState)
    }

    @Test("multiple rejections are kept in argument order")
    func rejectionsInArgumentOrder() {
        let options = parse([
            "-mockFixture", "nope", "-uiTestAnimationsOff", "-uiTestDynamicType", "huge", "-uiTestAppearance"
        ])
        #expect(options.rejectedArguments == [
            "-mockFixture=nope", "-uiTestDynamicType=huge", "-uiTestAppearance=<missing>"
        ])
        #expect(options.animationsDisabled)
    }

    @Test("a valid value alongside a rejected one is still applied")
    func partialAcceptance() {
        let options = parse(["-uiTestAppearance", "dark", "-uiTestDynamicType", "huge"])
        #expect(options.appearance == .dark)
        #expect(options.rejectedArguments == ["-uiTestDynamicType=huge"])
        #expect(options.isValid == false)
    }

    @Test("recognized flags with valid values are never rejected",
          arguments: [
            ["-uiTestAnimationsOff"], ["-uiTestResetState"],
            ["-uiTestDynamicType", "accessibility5"], ["-uiTestAppearance", "light"],
            ["-mockFixture", "standard"]
          ])
    func validFlagsNotRejected(arguments: [String]) {
        let options = parse(arguments)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("every fixture name is accepted", arguments: MockFixture.allCases)
    func fixturesNotRejected(fixture: MockFixture) {
        #expect(parse(["-mockFixture", fixture.rawValue]).rejectedArguments.isEmpty)
    }

    @Test("production returns an empty rejected list even for bad arguments")
    func productionIgnoresBadArguments() {
        let bad = ["-mockFixture", "nope", "-uiTestDynamicType", "-uiTestAppearance", "sepia"]
        let options = parse(bad, production: true)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
        #expect(options == .none)
    }

    // MARK: Base URL override (UT2)

    @Test("baseURL is nil by default and in none")
    func baseURLDefaultsNil() {
        #expect(UITestLaunchOptions.none.baseURL == nil)
        #expect(parse([]).baseURL == nil)
        #expect(parse(Self.combined).baseURL == nil)
    }

    @Test("an http or https URL with only scheme, host and port is accepted",
          arguments: ["http://localhost:3011", "https://example.test", "http://127.0.0.1:3011"])
    func baseURLAccepted(value: String) {
        let options = parse(["-uiTestBaseURL", value])
        #expect(options.baseURL?.absoluteString == value)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("a trailing slash is normalized away")
    func baseURLTrailingSlash() {
        let options = parse(["-uiTestBaseURL", "http://localhost:3011/"])
        #expect(options.baseURL?.absoluteString == "http://localhost:3011")
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("an unusable base URL is rejected as flag=<invalid> (never the raw value) and baseURL stays nil",
          arguments: [
            "localhost:3011",
            "ftp://x",
            "http://localhost:3011/tracker/v2",
            "http://localhost:3011?x=1",
            "http://localhost:3011/#frag",
            "http://user:pw@localhost:3011",
            "http://:3011",
            "not a url"
          ])
    func baseURLRejected(value: String) {
        let options = parse(["-uiTestBaseURL", value])
        #expect(options.baseURL == nil)
        #expect(options.rejectedArguments == ["-uiTestBaseURL=<invalid>"])
        #expect(options.isValid == false)
    }

    @Test("an empty base URL value is rejected")
    func baseURLEmptyString() {
        let options = parse(["-uiTestBaseURL", ""])
        #expect(options.baseURL == nil)
        #expect(options.isValid == false)
        #expect(options.rejectedArguments == ["-uiTestBaseURL=<invalid>"])
    }

    @Test("a user info base URL never leaks its credentials into any rejected entry")
    func baseURLUserInfoDoesNotLeak() {
        let options = parse(["-uiTestBaseURL", "http://user:pw@localhost:3011"])
        #expect(options.baseURL == nil)
        #expect(options.rejectedArguments.isEmpty == false)
        for entry in options.rejectedArguments {
            #expect(!entry.contains("user"))
            #expect(!entry.contains("pw"))
            #expect(!entry.contains("localhost"))
        }
    }

    @Test("a missing base URL value at the end is rejected as <missing>")
    func baseURLMissingAtEnd() {
        let options = parse(["-uiTestBaseURL"])
        #expect(options.baseURL == nil)
        #expect(options.rejectedArguments == ["-uiTestBaseURL=<missing>"])
        #expect(options.isValid == false)
    }

    @Test("a missing base URL value before another flag is rejected and the next flag still applies")
    func baseURLMissingBeforeFlag() {
        let options = parse(["-uiTestBaseURL", "-uiTestAnimationsOff", "-uiTestResetState"])
        #expect(options.baseURL == nil)
        #expect(options.rejectedArguments == ["-uiTestBaseURL=<missing>"])
        #expect(options.animationsDisabled)
        #expect(options.resetState)
    }

    @Test("base URL rejections are kept in argument order with the other flags")
    func baseURLRejectionOrder() {
        let options = parse([
            "-mockFixture", "nope", "-uiTestBaseURL", "ftp://x", "-uiTestAppearance", "sepia"
        ])
        #expect(options.rejectedArguments == [
            "-mockFixture=nope", "-uiTestBaseURL=<invalid>", "-uiTestAppearance=sepia"
        ])
        #expect(options.baseURL == nil)
    }

    @Test("a valid base URL alongside other valid flags is applied and keeps them")
    func baseURLWithOtherFlags() {
        let options = parse(["-apiModeOverride", "real", "-uiTestAnimationsOff", "-uiTestResetState",
                             "-uiTestBaseURL", "http://localhost:3011"])
        #expect(options.baseURL?.absoluteString == "http://localhost:3011")
        #expect(options.animationsDisabled)
        #expect(options.resetState)
        #expect(options.isValid)
    }

    @Test("production ignores the base URL override, valid or not")
    func baseURLProductionIgnored() {
        let good = parse(["-uiTestBaseURL", "http://localhost:3011"], production: true)
        #expect(good.baseURL == nil)
        #expect(good.rejectedArguments.isEmpty)
        #expect(good == .none)
        let bad = parse(["-uiTestBaseURL", "ftp://x"], production: true)
        #expect(bad.baseURL == nil)
        #expect(bad.rejectedArguments.isEmpty)
        #expect(bad == .none)
    }

    @Test("effectiveBaseURL returns the override when present")
    func effectiveBaseURLOverride() throws {
        let configured = try #require(URL(string: "https://api.example.com"))
        let options = parse(["-uiTestBaseURL", "http://localhost:3011"])
        #expect(options.effectiveBaseURL(configured: configured).absoluteString == "http://localhost:3011")
    }

    // MARK: Signed-in launch flag (-uiTestSignedIn)

    @Test("signedIn is false in none and when the flag is absent")
    func signedInAbsent() {
        #expect(UITestLaunchOptions.none.signedIn == false)
        #expect(parse([]).signedIn == false)
        #expect(parse(Self.combined).signedIn == false)
    }

    @Test("-uiTestSignedIn alone sets signedIn, is valid and rejects nothing")
    func signedInAlone() {
        let options = parse(["-uiTestSignedIn"])
        #expect(options.signedIn)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
        #expect(options.animationsDisabled == false)
        #expect(options.resetState == false)
        #expect(options.fixture == .standard)
    }

    @Test("-uiTestSignedIn with other flags sets signedIn and leaves the others unchanged")
    func signedInWithOthers() {
        let options = parse(Self.combined + ["-uiTestSignedIn"])
        var expected = parse(Self.combined)
        expected.signedIn = true
        #expect(options.signedIn)
        #expect(options == expected)
        #expect(options.animationsDisabled)
        #expect(options.reduceMotion)
        #expect(options.dynamicTypeSize == .accessibility3)
        #expect(options.appearance == .dark)
        #expect(options.fixture == .budgetNearLimit)
        #expect(options.resetState)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("production ignores -uiTestSignedIn")
    func signedInProductionIgnored() {
        let options = parse(["-uiTestSignedIn"], production: true)
        #expect(options == .none)
        #expect(options.signedIn == false)
        #expect(parse(Self.combined + ["-uiTestSignedIn"], production: true) == .none)
    }

    @Test("-uiTestSignedIn is not consumed as the value of a preceding value flag")
    func signedInNotSwallowed() {
        let withDate = parse(["-uiTestNow", "2031-11-15", "-uiTestSignedIn"])
        #expect(withDate.signedIn)
        #expect(withDate.nowOverride != nil)
        #expect(withDate.rejectedArguments.isEmpty)

        let missing = parse(["-uiTestAppearance", "-uiTestSignedIn"])
        #expect(missing.signedIn)
        #expect(missing.appearance == nil)
        #expect(missing.rejectedArguments == ["-uiTestAppearance=<missing>"])
    }

    // MARK: -uiTestDashboardDensity (ui-test-speed-b S2b)

    @Test("-uiTestDashboardDensity maps every density name", arguments: DashboardViewMode.allCases)
    func dashboardDensityMapsEveryName(mode: DashboardViewMode) {
        let options = parse(["-uiTestDashboardDensity", mode.rawValue])
        #expect(options.dashboardDensity == mode)
        #expect(options.rejectedArguments.isEmpty)
        #expect(options.isValid)
    }

    @Test("the density is nil in none and when the flag is absent")
    func dashboardDensityDefaultsToNil() {
        #expect(UITestLaunchOptions.none.dashboardDensity == nil)
        #expect(parse(["-uiTestAnimationsOff"]).dashboardDensity == nil)
    }

    @Test("an unknown density is rejected as flag=value and stays nil")
    func dashboardDensityUnknownRejected() {
        let options = parse(["-uiTestDashboardDensity", "huge"])
        #expect(options.dashboardDensity == nil)
        #expect(options.rejectedArguments == ["-uiTestDashboardDensity=huge"])
        #expect(!options.isValid)
        #expect(parse(["-uiTestDashboardDensity", "Compact"]).rejectedArguments == ["-uiTestDashboardDensity=Compact"])
    }

    @Test("a missing density value is rejected as <missing> and the next flag still applies")
    func dashboardDensityMissingRejected() {
        #expect(parse(["-uiTestDashboardDensity"]).rejectedArguments == ["-uiTestDashboardDensity=<missing>"])
        let options = parse(["-uiTestDashboardDensity", "-uiTestSignedIn"])
        #expect(options.dashboardDensity == nil)
        #expect(options.rejectedArguments == ["-uiTestDashboardDensity=<missing>"])
        #expect(options.signedIn)
    }

    @Test("production ignores -uiTestDashboardDensity, valid or not")
    func dashboardDensityProductionIgnored() {
        #expect(parse(["-uiTestDashboardDensity", "rows"], production: true) == .none)
        #expect(parse(["-uiTestDashboardDensity", "huge"], production: true) == .none)
        #expect(parse(["-uiTestDashboardDensity", "rows"], production: true).dashboardDensity == nil)
    }

    @Test("effectiveBaseURL returns the configured URL without an override or after a rejection")
    func effectiveBaseURLConfigured() throws {
        let configured = try #require(URL(string: "https://api.example.com"))
        #expect(UITestLaunchOptions.none.effectiveBaseURL(configured: configured) == configured)
        #expect(parse(["-uiTestBaseURL", "ftp://x"]).effectiveBaseURL(configured: configured) == configured)
        #expect(parse(["-uiTestBaseURL", "http://localhost:3011"], production: true)
            .effectiveBaseURL(configured: configured) == configured)
    }
}
