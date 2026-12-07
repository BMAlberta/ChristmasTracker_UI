//
//  CreateListViewScanTests.swift
//  ChristmasTrackerTests
//
//  FRM1-3 (spec 04 section 10): the Create list view is built on the shared form anatomy, keeps its identifiers,
//  has no co-owner field, and no toolbar confirm button.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("CreateListView scan")
struct CreateListViewScanTests {

    private func source() throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let raw = try #require(tree.source("Features/Lists/Views/CreateListView.swift"), "CreateListView.swift is missing")
        return ItemSourceScan.codeOnly(raw)
    }

    @Test("The kept and new identifiers are written as plain literals")
    func identifiers() throws {
        let code = try source()
        for id in [
            "createList.nameField", "createList.themeField", "createList.createButton", "createList.cancelButton",
            "createList.visibilityPicker", "createList.visibility.private", "createList.visibility.public",
            "createList.year.previous", "createList.year.next"
        ] {
            #expect(code.contains("\"\(id)\""), "\(id) is missing")
        }
        // The recipient rows are createList.recipient.<id>, built with AccessibilityID.make from a plain base.
        #expect(code.contains(#"AccessibilityID.make("createList.recipient""#))
    }

    @Test("The retired identifiers and controls are gone: no stepper, no menu picker, no toolbar confirm button")
    func retired() throws {
        let code = try source()
        #expect(!code.contains("createList.yearStepper"))
        #expect(!code.contains("createList.recipientPicker"))
        #expect(!code.contains("Stepper("))
        #expect(!code.contains(".pickerStyle(.menu)"))
        #expect(!code.contains(".confirmationAction"))
        #expect(!code.contains(".cancellationAction"))
    }

    @Test("It uses the shared anatomy: action bar, close circle, discard guard, keyboard Done, form error timing")
    func sharedAnatomy() throws {
        let code = try source()
        for token in ["FormScreen", "FormActionBar", "FormCloseCircle", "formDiscardGuard", "keyboardDoneToolbar",
                      "FormErrorTiming", "CreateListNamePrefill", "CreateListFormState"] {
            #expect(code.contains(token), "\(token) is not used")
        }
    }

    @Test("There is no co-owner on Create: no co-owner field, card or request value")
    func noCoOwner() throws {
        let code = try source().lowercased()
        #expect(!code.contains("coowner"))
        #expect(!code.contains("co-owner"))
    }

    @Test("The recipient not found error refreshes the children, and the 409 opens the existing list")
    func wiresBannerOutcomes() throws {
        let code = try source()
        #expect(code.contains("CreateListBanner"))
        #expect(code.contains("refreshesChildren"))
        #expect(code.contains("existingListId"))
    }
}
