//
//  TagStateTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the pure view state of the tag: words plus icon, tone mapping, and the dashboard copy.
//

import CoreGraphics
import Foundation
import Testing
@testable import ChristmasTracker

@Suite("TagState Tests")
struct TagStateTests {

    private let locale = Locale(identifier: "en_US")

    @Test("Quiet tags: Viewer, Co-owner, Not shared yet")
    func quietTags() {
        #expect(TagState.viewer.text == "Viewer")
        #expect(TagState.viewer.tone == .quiet)
        #expect(TagState.viewer.resolvedIcon == AppIcons.viewer)
        #expect(TagState.coOwner.text == "Co-owner")
        #expect(TagState.coOwner.tone == .quiet)
        #expect(TagState.coOwner.resolvedIcon == AppIcons.coOwner)
        #expect(TagState.coOwner.accessibilityLabel == "Co-owner")
        #expect(TagState.notSharedYet.text == "Not shared yet")
        #expect(TagState.notSharedYet.tone == .quiet)
    }

    @Test("Shared with N uses the count")
    func sharedWith() {
        #expect(TagState.sharedWith(count: 1).text == "Shared with 1")
        #expect(TagState.sharedWith(count: 4).text == "Shared with 4")
        #expect(TagState.sharedWith(count: 4).tone == .quiet)
    }

    @Test("Near limit is the warn tone with the warning icon")
    func nearLimit() {
        let tag = TagState.nearLimit
        #expect(tag.text == "Near limit")
        #expect(tag.tone == .warn)
        #expect(tag.resolvedIcon == AppIcons.warning)
    }

    @Test("Over by $X is the alert tone with the alert icon and a Decimal amount")
    func overBy() {
        let tag = TagState.overBy(Decimal(string: "30") ?? 0, currencyCode: "USD", locale: locale)
        #expect(tag.text == "Over by $30.00")
        #expect(tag.tone == .alert)
        #expect(tag.resolvedIcon == AppIcons.alert)
    }

    @Test("Over by keeps cents without float error")
    func overByCents() {
        let tag = TagState.overBy(Decimal(string: "15.05") ?? 0, currencyCode: "USD", locale: locale)
        #expect(tag.text == "Over by $15.05")
    }

    @Test("The accessibility label is the words; the icon is decorative")
    func accessibility() {
        #expect(TagState.nearLimit.accessibilityLabel == "Near limit")
        #expect(TagState.viewer.accessibilityLabel == "Viewer")
    }

    @Test("Every warn and alert tag has an icon, so colour is never the only signal")
    func noColourOnly() {
        let tags = [TagState.nearLimit, .overBy(1, currencyCode: "USD", locale: locale)]
        for tag in tags {
            #expect(tag.resolvedIcon != nil)
            #expect(!tag.text.isEmpty)
        }
    }

    @Test("An explicit icon overrides the tone default")
    func explicitIcon() {
        let tag = TagState(text: "Hello", tone: .quiet, icon: AppIcons.gift)
        #expect(tag.resolvedIcon == AppIcons.gift)
    }

    @Test("The tag is 24pt tall with a 10pt radius (design language: pills 8, tags 10)")
    func geometry() {
        #expect(AppSize.tagHeight == 24)
        #expect(Tag.cornerRadius == 10)
    }
}
