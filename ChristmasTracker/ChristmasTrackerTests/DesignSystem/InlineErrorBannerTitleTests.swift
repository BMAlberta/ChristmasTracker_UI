//
//  InlineErrorBannerTitleTests.swift
//  ChristmasTrackerTests
//
//  FRM1-3 (spec 04 section 3.4): the banner state supports a title line above the message and a custom action
//  ("Open the existing list"). Existing banners are unchanged.
//
//  Assumed interface:
//    InlineErrorBannerState(title: String?, message: String, actions: [InlineErrorBannerAction]); `title` is nil
//    for every existing initializer. `InlineErrorBannerAction.openExistingList` (title "Open the existing list").
//

import Testing
@testable import ChristmasTracker

@Suite("InlineErrorBanner title and custom action")
struct InlineErrorBannerTitleTests {

    @Test("Existing initializers have no title")
    func noTitleByDefault() {
        #expect(InlineErrorBannerState(message: "m", canRetry: true, isDismissible: true).title == nil)
        #expect(InlineErrorBannerState(message: "m", actions: [.retry]).title == nil)
    }

    @Test("A title is kept, trimmed of nothing, and the message stays")
    func titleKept() {
        let state = InlineErrorBannerState(title: "Couldn't create the list", message: "Try again.", actions: [.retry, .dismiss])
        #expect(state.title == "Couldn't create the list")
        #expect(state.message == "Try again.")
        #expect(state.actions == [.retry, .dismiss])
    }

    @Test("A blank title is dropped (nil)", arguments: ["", " ", "\n"])
    func blankTitleDropped(title: String) {
        #expect(InlineErrorBannerState(title: title, message: "m", actions: []).title == nil)
    }

    @Test("The custom action keeps its place and its words")
    func customAction() {
        let state = InlineErrorBannerState(title: "T", message: "m", actions: [.openExistingList, .dismiss])
        #expect(state.actions.map(\.title) == ["Open the existing list", "Dismiss"])
    }

    @Test("The title takes part in equality")
    func equality() {
        let one = InlineErrorBannerState(title: "A", message: "m", actions: [])
        #expect(one == InlineErrorBannerState(title: "A", message: "m", actions: []))
        #expect(one != InlineErrorBannerState(title: "B", message: "m", actions: []))
        #expect(one != InlineErrorBannerState(message: "m", actions: []))
    }

    @Test("The accessibility label reads Error, then the title, then the message")
    func accessibilityIncludesTitle() {
        let state = InlineErrorBannerState(title: "Couldn't create the list", message: "Try again.", actions: [])
        #expect(state.accessibilityLabel.contains("Couldn't create the list"))
        #expect(state.accessibilityLabel.contains("Try again."))
        #expect(state.accessibilityLabel.hasPrefix("Error."))
        #expect(state.announcement == state.accessibilityLabel)
    }
}
