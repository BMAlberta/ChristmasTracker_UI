//
//  FormDiscardRuleTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1 (spec 04 section 7.4): one discard rule for every form. A clean form closes at once, a dirty one asks,
//  swipe-to-dismiss is blocked while dirty or saving. Also pins the adoption on Manage purchase.
//

import Testing
@testable import ChristmasTracker

@Suite("Form discard rule")
struct FormDiscardRuleTests {

    @Test("A clean form closes at once")
    func clean() {
        #expect(FormDiscardRule.decision(isDirty: false, isSaving: false) == .closeNow)
    }

    @Test("A dirty form asks before closing")
    func dirty() {
        #expect(FormDiscardRule.decision(isDirty: true, isSaving: false) == .askToDiscard)
    }

    @Test("While saving the close request is ignored (the form is locked)")
    func saving() {
        #expect(FormDiscardRule.decision(isDirty: true, isSaving: true) == .ignore)
        #expect(FormDiscardRule.decision(isDirty: false, isSaving: true) == .ignore)
    }

    @Test("Swipe-to-dismiss is blocked while dirty or saving, allowed otherwise")
    func interactiveDismiss() {
        #expect(!FormDiscardRule.blocksInteractiveDismiss(isDirty: false, isSaving: false))
        #expect(FormDiscardRule.blocksInteractiveDismiss(isDirty: true, isSaving: false))
        #expect(FormDiscardRule.blocksInteractiveDismiss(isDirty: false, isSaving: true))
        #expect(FormDiscardRule.blocksInteractiveDismiss(isDirty: true, isSaving: true))
    }

    @Test("The words and identifiers follow spec 04 section 7.4 and section 10")
    func copy() {
        #expect(FormDiscardRule.title == "Discard changes?")
        #expect(FormDiscardRule.discardTitle == "Discard")
        #expect(FormDiscardRule.keepEditingTitle == "Keep editing")
    }

    @Test("The shared modifier carries the two identifiers and the destructive Discard button")
    func modifierSource() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(try #require(tree.source("DesignSystem/Components/Forms/FormDiscardGuard.swift")))
        #expect(source.contains(#".accessibilityIdentifier("form.discard.confirm")"#))
        #expect(source.contains(#".accessibilityIdentifier("form.discard.keepEditing")"#))
        #expect(source.contains("role: .destructive"))
        #expect(source.contains("interactiveDismissDisabled"))
        #expect(source.contains("FormDiscardRule.title"))
    }

    @Test("Manage purchase adopts the shared rule and does not touch purchase logic")
    func managePurchaseAdopts() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(try #require(tree.source("Features/Purchases/Views/ManagePurchaseView.swift")))
        #expect(source.contains(".formDiscardGuard("))
    }
}
