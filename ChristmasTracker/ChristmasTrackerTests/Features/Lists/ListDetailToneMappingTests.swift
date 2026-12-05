//
//  ListDetailToneMappingTests.swift
//  ChristmasTrackerTests
//
//  LST1-5a: the pure mapper from the list detail chip and tone to the shared tag and the sentence icon.
//  Every chip text the sentence rules can produce maps to a tag with the same words.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetail tone mapping Tests")
struct ListDetailToneMappingTests {

    @Test("Each tone maps to a tag tone", arguments: [
        (ListDetailTone.none, TagTone.quiet), (.calm, .calm), (.warn, .warn), (.alert, .alert), (.neutral, .neutral)
    ])
    func tagTone(pair: (ListDetailTone, TagTone)) {
        #expect(pair.0.tagTone == pair.1)
    }

    @Test("Sentence icons: none is the gift, calm the check, warn and alert match the dashboard; neutral (archived) is the clock")
    func sentenceIcons() {
        #expect(ListDetailTone.none.iconName == AppIcons.gift)
        #expect(ListDetailTone.calm.iconName == AppIcons.calm)
        #expect(ListDetailTone.warn.iconName == AppIcons.warning)
        #expect(ListDetailTone.alert.iconName == AppIcons.alert)
        #expect(ListDetailTone.neutral.iconName == AppIcons.clock)
        #expect(ListDetailTone.neutral.iconName != AppIcons.archive)
    }

    @Test("A quiet chip (tone none) keeps its words and has no icon")
    func quietChip() {
        let tag = ListDetailChip(text: "Hello", tone: .none).tagState
        #expect(tag.tone == .quiet)
        #expect(tag.text == "Hello")
        #expect(tag.resolvedIcon == nil)
    }

    @Test("Every tone has an icon, so the sentence is never colour alone")
    func everyToneHasIcon() {
        for tone in [ListDetailTone.none, .calm, .warn, .alert, .neutral] {
            #expect(!tone.iconName.isEmpty)
        }
    }

    @Test("Archived maps to the Archived tag")
    func archived() {
        #expect(ListDetailChip(text: "Archived", tone: .neutral).tagState == TagState.archived)
    }

    @Test("All bought maps to the All bought tag")
    func allBought() {
        #expect(ListDetailChip(text: "All bought", tone: .calm).tagState == TagState.allBought)
    }

    @Test("Near limit maps to the warn tag and Over budget to the alert tag, with their words")
    func warnAndAlert() {
        let near = ListDetailChip(text: "Near limit", tone: .warn).tagState
        #expect(near == TagState.nearLimit)
        let over = ListDetailChip(text: "Over budget", tone: .alert).tagState
        #expect(over.text == "Over budget")
        #expect(over.tone == .alert)
        #expect(over.resolvedIcon == AppIcons.alert)
    }

    @Test("Every chip text keeps its words and gets an icon", arguments: [
        ListDetailChip(text: "Archived", tone: .neutral), ListDetailChip(text: "All bought", tone: .calm),
        ListDetailChip(text: "Near limit", tone: .warn), ListDetailChip(text: "Over budget", tone: .alert)
    ])
    func wordsAndIcon(chip: ListDetailChip) {
        let tag = chip.tagState
        #expect(tag.text == chip.text)
        #expect(tag.accessibilityLabel == chip.text)
        #expect(tag.resolvedIcon != nil)
    }
}
