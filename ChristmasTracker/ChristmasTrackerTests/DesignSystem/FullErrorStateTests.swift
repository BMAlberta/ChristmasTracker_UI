//
//  FullErrorStateTests.swift
//  ChristmasTrackerTests
//
//  ERR1-E1: the pure state behind FullErrorStateView (title, message, reassurance, action,
//  accessibility texts).
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("FullErrorState Tests")
struct FullErrorStateTests {

    static let nouns = [
        "your lists", "this list", "this item", "your children",
        "your stats", "your purchases", "your budget"
    ]

    private func makeSUT(
        what: String = "your lists",
        message: String = "Couldn't reach the server."
    ) -> FullErrorState {
        FullErrorState(what: what, message: message)
    }

    // MARK: - Title

    @Test("Title is exactly Couldn't load plus the noun", arguments: FullErrorStateTests.nouns)
    func title(noun: String) {
        #expect(makeSUT(what: noun).title == "Couldn't load \(noun)")
    }

    // MARK: - Message

    @Test("The message is passed through unchanged")
    func messagePassthrough() {
        #expect(makeSUT(message: "Too many requests.").message == "Too many requests.")
    }

    @Test("A blank or whitespace message becomes the shared fallback", arguments: ["", " ", "   ", "\n", "\t \n "])
    func blankFallback(message: String) {
        #expect(makeSUT(message: message).message == InlineErrorBannerState.fallbackMessage)
    }

    // MARK: - Fixed texts

    @Test("Reassurance is exactly Nothing was lost")
    func reassurance() {
        #expect(makeSUT().reassurance == "Nothing was lost")
    }

    @Test("Action title is exactly Retry, never Try Again")
    func actionTitle() {
        #expect(makeSUT().actionTitle == "Retry")
        #expect(makeSUT().actionTitle != "Try Again")
    }

    // MARK: - Accessibility

    @Test("accessibilityLabel has title, message and reassurance once each, in that order")
    func labelOrder() throws {
        let sut = makeSUT(what: "this list", message: "The server had a problem.")
        let label = sut.accessibilityLabel
        for part in [sut.title, sut.message, sut.reassurance] {
            #expect(label.components(separatedBy: part).count - 1 == 1, "\(part) must appear exactly once")
        }
        let titleRange = try #require(label.range(of: sut.title))
        let messageRange = try #require(label.range(of: sut.message))
        let reassuranceRange = try #require(label.range(of: sut.reassurance))
        #expect(titleRange.upperBound <= messageRange.lowerBound)
        #expect(messageRange.upperBound <= reassuranceRange.lowerBound)
    }

    @Test("accessibilityLabel has no icon words and does not repeat the Retry button")
    func labelHasNoIconWords() {
        let label = makeSUT().accessibilityLabel.lowercased()
        for word in ["icon", "exclamation", "image", "symbol", "warning", "triangle", "circle", "retry"] {
            #expect(!label.contains(word), "label must not contain \(word)")
        }
    }

    @Test("The blank-message fallback flows into the label")
    func fallbackInLabel() {
        #expect(makeSUT(message: "  ").accessibilityLabel.contains(InlineErrorBannerState.fallbackMessage))
    }

    @Test("announcement equals the accessibility label")
    func announcement() {
        let sut = makeSUT(message: "Too many requests.")
        #expect(sut.announcement == sut.accessibilityLabel)
        #expect(!sut.announcement.isEmpty)
    }

    // MARK: - LoadBanner convenience

    @Test("init(what:banner:) uses the banner message")
    func fromBanner() {
        let banner = LoadBanner(message: "Check your connection.", retryTargets: [.lists])
        let sut = FullErrorState(what: "your lists", banner: banner)
        #expect(sut.message == "Check your connection.")
        #expect(sut == FullErrorState(what: "your lists", message: "Check your connection."))
    }

    @Test("init(what:banner:) with a blank banner message falls back")
    func fromBlankBanner() {
        let banner = LoadBanner(message: " ", retryTargets: [])
        #expect(FullErrorState(what: "this item", banner: banner).message == InlineErrorBannerState.fallbackMessage)
    }

    // MARK: - Equatable

    @Test("Equal inputs give equal states")
    func equatable() {
        #expect(makeSUT() == makeSUT())
        #expect(makeSUT(what: "this list") != makeSUT(what: "this item"))
        #expect(makeSUT(message: "A") != makeSUT(message: "B"))
    }
}
