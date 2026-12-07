//
//  AddItemFormUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-5 (mock lane, runs in Full; run with `scripts/ui-test.sh Full --only AddItemFormUITests`): spec 04 scenarios
//  FRM-12, FRM-13, FRM-14, FRM-15, FRM-16, FRM-18, FRM-19, FRM-20 and FRM-23 on the Add item sheet opened from the plus
//  button of List detail.
//
//  Harness gaps (listed in the report):
//    FRM-17 (Add item fails; Retry; nothing sent twice): the implementer added the `itemFormErrors` fixture (the first
//      create throws), so the test below runs on the Mock lane. The "same request" half is pinned by the state tests.
//    FRM-18 "abc": the price field has a decimal pad, which has no letters; XCUITest cannot type "abc" there. The
//      not-a-number message is pinned in AddItemFormStateTests. "12.345" and "1000000" run here.
//    FRM-20 "Looking": the mock link preview answers at once, so the Looking state is too short to wait for. The row's
//      Found and typed states run here; Looking is pinned by ItemImageStatusRowStateTests.
//

import XCTest

final class AddItemFormUITests: ItemFormUITestCase {

    private let ownerList = "mock-list-child"
    private let ownList = "mock-list-self"
    private let memberList = "mock-list-member"
    private let toastWords = "Item added. Record the purchase from the item any time."

    // MARK: FRM-12

    @MainActor
    func testFRM12_ownerNotRecipient_noPurchaseCard_sentenceOne_buttonNamesWhatIsMissing() throws {
        let (_, form) = openAddForm(list: ownerList)

        XCTAssertTrue(form.sentence.waitForExistence(timeout: 10), "the header sentence is missing")
        XCTAssertTrue(form.sentence.label.contains("What would you like to add?"), "headline: \(form.sentence.label)")
        XCTAssertTrue(
            form.sentence.label.contains("Name and description are all it needs."), "supporting line: \(form.sentence.label)"
        )
        XCTAssertFalse(form.sentence.label.contains("Surprise"), "a chip shows on a list for someone else: \(form.sentence.label)")
        XCTAssertFalse(form.purchaseToggle.exists, "the purchase card is shown")
        XCTAssertFalse(form.purchaseSummary.exists, "the purchase summary is shown")

        XCTAssertEqual(form.actionButton.label, "Add a name")
        form.type("Fake Gift", into: form.nameField)
        XCTAssertEqual(form.actionButton.label, "Add a description")
        form.type("A fake description", into: form.descriptionField)
        XCTAssertEqual(form.actionButton.label, "Add item")
    }

    // MARK: FRM-13

    @MainActor
    func testFRM13_ownList_noWordAboutHiddenItemsAndNoPurchaseCard() throws {
        let (_, form) = openAddForm(list: ownList)

        XCTAssertTrue(form.sentence.waitForExistence(timeout: 10), "the header sentence is missing")
        XCTAssertTrue(form.sentence.label.contains("What would you like to add?"), "headline: \(form.sentence.label)")
        XCTAssertFalse(form.purchaseToggle.exists, "the purchase card is shown on the caller's own list")
        XCTAssertFalse(form.purchaseSummary.exists)
        form.fillRequired(name: "Fake Gift", description: "A fake description")
        XCTAssertEqual(form.actionButton.label, "Add item")
        // Nowhere on the screen, in any element's words, is there talk of a hidden item.
        for word in ["surprise", "hidden", "won't see", "can't see"] {
            let hits = form.app.descendants(matching: .any)
                .matching(NSPredicate(format: "label CONTAINS[c] %@ OR value CONTAINS[c] %@", word, word))
                .allElementsBoundByIndex
                .filter { $0.exists && $0.identifier != UITestIdentifiers.ItemAdd.nameField }
                .map { "\($0.identifier):\($0.label)" }
            XCTAssertTrue(hits.isEmpty, "the recipient's form mentions \"\(word)\": \(hits)")
        }
    }

    // MARK: FRM-14

    @MainActor
    func testFRM14_member_surpriseChip_switchOnByDefault_summary_andTheButtonNamesThePurchase() throws {
        let (_, form) = openAddForm(list: memberList)

        XCTAssertTrue(form.sentence.waitForExistence(timeout: 10), "the header sentence is missing")
        let words = form.plain(form.sentence.label)
        XCTAssertTrue(words.contains("Surprise"), "the chip: \(words)")
        XCTAssertTrue(words.contains("Jordan"), "the chip names the recipient: \(words)")
        XCTAssertTrue(words.contains("see this"), "the chip: \(words)")
        XCTAssertTrue(words.contains("Add a surprise gift"), "headline: \(words)")
        XCTAssertTrue(words.contains("Other family members can see it."), "supporting line: \(words)")

        form.reveal(form.purchaseToggle)
        XCTAssertTrue(form.purchaseToggle.exists, "the purchase switch is missing")
        XCTAssertTrue(form.switchIsOn, "the switch is not on by default")
        XCTAssertEqual(form.plain(form.purchaseSummary.label), "Enter the price to record the purchase.")
        XCTAssertTrue(
            form.plain(form.priceField.label).localizedCaseInsensitiveContains("price paid"), "price label: \(form.priceField.label)"
        )

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        XCTAssertEqual(form.actionButton.label, "Enter the price you paid")

        form.reveal(form.quantityIncrement)
        form.quantityIncrement.tap()
        form.type("24.99", into: form.priceField)
        XCTAssertEqual(form.plain(form.purchaseSummary.label), "Records 2 × $24.99, $49.98 in total.")
        XCTAssertEqual(form.actionButton.label, "Add and record purchase")

        form.reveal(form.purchaseToggle)
        form.purchaseToggle.tap()
        XCTAssertFalse(form.switchIsOn, "the switch did not turn off")
        XCTAssertEqual(form.actionButton.label, "Add surprise gift")
        XCTAssertFalse(form.purchaseSummary.exists, "the summary stays after the switch is off")
    }

    // MARK: FRM-15

    @MainActor
    func testFRM15_overBudgetPrice_addSucceedsAndRecordPurchaseOpensPrefilled() throws {
        let (detail, form) = openAddForm(list: memberList)

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        form.reveal(form.quantityIncrement)
        form.quantityIncrement.tap()
        form.type("40", into: form.priceField)   // 2 x 40 = 80, over the mock budget rule of 50 in total
        XCTAssertEqual(form.actionButton.label, "Add and record purchase")
        form.actionButton.tap()

        let sheet = AddItemPurchaseSheetScreen(app: detail.app)
        XCTAssertTrue(sheet.waitUntilVisible(), "the Record purchase sheet did not open after the item was added")
        XCTAssertEqual(sheet.totalCostText, "80.00", "the total is prefilled")
        XCTAssertTrue(sheet.quantityLabel(2).waitForExistence(timeout: 10), "the quantity is prefilled with 2")
        sheet.cancel.tap()
        XCTAssertTrue(sheet.waitUntilGone(), "Cancel did not close the Record purchase sheet")
    }

    // MARK: FRM-16

    @MainActor
    func testFRM16_recordPurchaseCancelled_itemStaysUnpurchasedAndAToastSaysSo() throws {
        let (detail, form) = openAddForm(list: memberList)

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        form.type("20", into: form.priceField)
        form.actionButton.tap()

        let sheet = AddItemPurchaseSheetScreen(app: detail.app)
        XCTAssertTrue(sheet.waitUntilVisible(), "the Record purchase sheet did not open")
        sheet.cancel.tap()

        // The toast lasts about two seconds, so it is read first; waiting for the form to go can take longer than that
        // under load (the toast shows as soon as the form has gone).
        let toast = detail.app.descendants(matching: .any)[UITestIdentifiers.Buy.toast]
        XCTAssertTrue(toast.waitForExistence(timeout: 10), "no toast after the sheet was cancelled")
        XCTAssertEqual(form.plain(toast.label), toastWords)
        XCTAssertTrue(form.waitUntilGone(), "the form is still open after the sheet was cancelled")

        let row = detail.row(id: "mock-item-new-1")
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the new item is not on the list")
        XCTAssertTrue(row.label.contains("Fake Gift"), "the new row: \(row.label)")
        XCTAssertFalse(row.label.localizedCaseInsensitiveContains("bought"), "the new item reads as bought: \(row.label)")
    }

    // MARK: FRM-17

    @MainActor
    func testFRM17_createFails_bannerWithRetryAndDismiss_fieldsKept_retryAddsTheItemOnce() throws {
        let (detail, form) = openAddForm(list: ownerList, fixture: "itemFormErrors")

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        form.actionButton.tap()

        XCTAssertTrue(form.banner.waitForExistence(timeout: 15), "no banner after the failed create")
        XCTAssertTrue(form.bannerRetry.exists, "the banner has no Retry")
        XCTAssertTrue(form.bannerDismiss.exists, "the banner has no Dismiss")
        XCTAssertEqual(form.bannerRetry.label, "Retry")
        XCTAssertTrue(form.text(of: form.nameField).contains("Fake Gift"), "the name was lost")
        XCTAssertTrue(form.text(of: form.descriptionField).contains("A fake description"), "the description was lost")
        XCTAssertEqual(form.actionButton.label, "Add item")

        form.bannerRetry.tap()
        XCTAssertTrue(form.waitUntilGone(), "Retry did not add the item")
        XCTAssertTrue(detail.row(id: "mock-item-new-1").waitForExistence(timeout: 10), "the item is not on the list")
        XCTAssertFalse(detail.row(id: "mock-item-new-2").exists, "the item was created twice")
    }

    @MainActor
    func testFRM17_dismissClosesTheBannerAndKeepsTheForm() throws {
        let (_, form) = openAddForm(list: ownerList, fixture: "itemFormErrors")

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        form.actionButton.tap()
        XCTAssertTrue(form.banner.waitForExistence(timeout: 15), "no banner after the failed create")
        form.bannerDismiss.tap()
        XCTAssertTrue(form.waitUntilGone(form.banner, timeout: 10), "Dismiss did not close the banner")
        XCTAssertTrue(form.text(of: form.nameField).contains("Fake Gift"), "the name was lost")
    }

    // MARK: FRM-18

    @MainActor
    func testFRM18_priceErrors_afterBlur_neverWhileTyping_andDoneClosesTheKeyboard() throws {
        let (_, form) = openAddForm(list: ownerList)
        let shipped = "Enter a price from 0 to 999,999.99 with at most two decimals."

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        form.type("12.345", into: form.priceField)
        XCTAssertFalse(form.text(of: form.priceField).contains(shipped), "the error shows while typing")
        XCTAssertEqual(form.actionButton.label, "Fix the price")
        XCTAssertTrue(form.keyboardDone.waitForExistence(timeout: 10), "the Done button above the keyboard is missing")
        form.keyboardDone.tap()
        XCTAssertTrue(form.text(of: form.priceField).contains(shipped), "no error after the field lost focus: \(form.text(of: form.priceField))")

        form.clear(form.priceField)
        form.type("1000000", into: form.priceField)
        XCTAssertEqual(form.actionButton.label, "Fix the price")
        form.focusAtEnd(form.descriptionField)   // moving to another field blurs the price
        XCTAssertTrue(form.text(of: form.priceField).contains(shipped), "no error for 1000000: \(form.text(of: form.priceField))")

        form.clear(form.priceField)
        form.type("24.99", into: form.priceField)
        form.focusAtEnd(form.descriptionField)
        XCTAssertFalse(form.text(of: form.priceField).contains(shipped), "a valid price still shows the error")
        XCTAssertEqual(form.actionButton.label, "Add item")
    }

    // MARK: FRM-19

    @MainActor
    func testFRM19_ftpLinkAndHttpImageLink_showTheTwoShippedMessagesAfterBlur() throws {
        let (_, form) = openAddForm(list: ownerList)
        let linkMessage = "Enter a web address that starts with http:// or https://."
        let imageMessage = "The image address must start with https://."

        form.type("ftp://x", into: form.urlField)
        XCTAssertFalse(form.text(of: form.urlField).contains(linkMessage), "the error shows while typing")
        form.focusAtEnd(form.descriptionField)
        XCTAssertTrue(form.text(of: form.urlField).contains(linkMessage), "link error: \(form.text(of: form.urlField))")

        form.openImageLink()
        XCTAssertTrue(form.imageUrlField.waitForExistence(timeout: 10), "the image link field did not open")
        form.type("http://x", into: form.imageUrlField)
        XCTAssertFalse(form.text(of: form.imageUrlField).contains(imageMessage), "the error shows while typing")
        form.focusAtEnd(form.descriptionField)
        XCTAssertTrue(form.text(of: form.imageUrlField).contains(imageMessage), "image error: \(form.text(of: form.imageUrlField))")

        form.fillRequired(name: "Fake Gift", description: "A fake description")
        XCTAssertEqual(form.actionButton.label, "Fix the link")
    }

    // MARK: FRM-20

    @MainActor
    func testFRM20_linkEntered_focusLeaves_lookupFillsTheRowAndNamesTheHostOnly() throws {
        let (_, form) = openAddForm(list: ownerList)

        XCTAssertTrue(form.imageStatus.waitForExistence(timeout: 10), "the image status row is missing")
        XCTAssertTrue(form.imageStatus.label.contains("No picture"), "before a link: \(form.imageStatus.label)")

        form.type("https://shop.example.test/p/1?token=secret", into: form.urlField)
        // Never per keystroke: with focus still in the field nothing was looked up.
        XCTAssertTrue(form.imageStatus.label.contains("No picture"), "a lookup ran while typing: \(form.imageStatus.label)")
        form.focusAtEnd(form.descriptionField)

        XCTAssertTrue(form.waitForLabel(form.imageStatus, containing: "Found a picture"), "no picture: \(form.imageStatus.label)")
        XCTAssertTrue(form.imageStatus.label.contains("From shop.example.test."), "the host only: \(form.imageStatus.label)")
        XCTAssertFalse(form.imageStatus.label.contains("token"), "the link leaks into the row: \(form.imageStatus.label)")
    }

    @MainActor
    func testFRM20_aTypedImageLinkIsNeverOverwrittenByTheLookup() throws {
        let (_, form) = openAddForm(list: ownerList)
        let typed = "https://images.example.test/mine.jpg"

        form.openImageLink()
        XCTAssertTrue(form.imageUrlField.waitForExistence(timeout: 10), "the image link field did not open")
        form.type(typed, into: form.imageUrlField)
        form.type("https://shop.example.test/p/1", into: form.urlField)
        form.focusAtEnd(form.descriptionField)

        XCTAssertTrue(form.waitForLabel(form.imageStatus, containing: "Using your image link."), "row: \(form.imageStatus.label)")
        XCTAssertEqual(form.text(of: form.imageUrlField), typed, "the typed image link was overwritten")
    }

    // MARK: FRM-23

    @MainActor
    func testFRM23_discardGuard_pristineClosesAtOnce_dirtyAsksKeepEditingReturns_discardCloses() throws {
        let (detail, form) = openAddForm(list: ownerList)

        // Nothing typed: the close circle closes at once.
        form.closeButton.tap()
        XCTAssertTrue(form.waitUntilGone(), "a clean form did not close at once")
        XCTAssertFalse(form.discardConfirm.exists, "a clean form asked to discard")

        let again = openAddForm(from: detail)
        again.type("Fake Gift", into: again.nameField)
        again.closeButton.tap()
        XCTAssertTrue(again.discardKeepEditing.waitForExistence(timeout: 10), "Discard changes? did not appear")
        XCTAssertTrue(again.discardConfirm.exists)
        again.discardKeepEditing.tap()
        XCTAssertTrue(again.nameField.waitForExistence(timeout: 10), "Keep editing did not return to the form")
        XCTAssertTrue(again.text(of: again.nameField).contains("Fake Gift"), "the typed name was lost")

        again.closeButton.tap()
        XCTAssertTrue(again.discardConfirm.waitForExistence(timeout: 10), "Discard changes? did not appear a second time")
        again.discardConfirm.tap()
        XCTAssertTrue(again.waitUntilGone(), "Discard did not close the form")
    }
}
