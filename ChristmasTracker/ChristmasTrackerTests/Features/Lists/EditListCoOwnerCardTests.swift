//
//  EditListCoOwnerCardTests.swift
//  ChristmasTrackerTests
//
//  FRM1-4 (spec 04 sections 4.1, 4.2, 4.3; FRM-6, FRM-7, FRM-8, FRM-9, FRM-10, FRM-11, FRM-25): which rows the
//  CO-OWNER card draws, the shipped remove confirmation wording (unchanged), and where each failure goes.
//
//  Assumed interface (Gate 1 leaves the names open):
//    EditListCoOwnerCard(list: ListDetail)
//      .isShown: Bool                    canSetCoOwner or a co-owner exists
//      .coOwnerName: String?             display name only
//      .showsChange, .showsRemove: Bool  need canSetCoOwner and a co-owner
//      .showsAddRow: Bool                canSetCoOwner and no co-owner
//    EditListFailure.placement(for: ListError) -> EditListFailure.Placement
//      .coOwnerEmailField(message: String)   MEMBER_EMAIL_NOT_FOUND: on the email field, nothing saved
//      .closeSheet                           the list is gone (404): the sheet closes (ListScreenExit)
//      .banner                               everything else: banner with Retry and Dismiss
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("EditListCoOwnerCard and failures")
struct EditListCoOwnerCardTests {

    private let robin = ListPerson(id: "user-1", displayName: "Robin Recipient")
    private let cody = ListPerson(id: "user-9", displayName: "Cody Coowner")

    private func makeSUT(coOwner: ListPerson?, canSetCoOwner: Bool) -> EditListCoOwnerCard {
        EditListCoOwnerCard(list: ListDetail(
            id: "list-1", name: "Fake Family List", theme: nil, year: 2026, visibility: .private, status: .active,
            recipient: robin, owner: robin, coOwner: coOwner, myRole: .owner,
            capabilities: ListCapabilities(
                isRecipient: false, canSeeGiftActivity: true, canPurchase: false, canAddOffList: false,
                canSeeOffList: false, canCreateItem: true, canSeeMembers: true, canEditList: true,
                canDeleteList: true, canManageMembers: true, canSetCoOwner: canSetCoOwner, canLeaveList: false
            ),
            memberCount: 1, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000), updatedAt: Date(timeIntervalSince1970: 1_767_686_400),
            members: nil
        ))
    }

    // MARK: The matrix (FRM-7, FRM-8, FRM-9, FRM-25)

    @Test("A co-owner exists and canSetCoOwner: the row with Change and Remove, no Add row (FRM-7)")
    func coOwnerAndFlag() {
        let sut = makeSUT(coOwner: cody, canSetCoOwner: true)
        #expect(sut.isShown)
        #expect(sut.coOwnerName == "Cody Coowner")
        #expect(sut.showsChange)
        #expect(sut.showsRemove)
        #expect(!sut.showsAddRow)
    }

    @Test("No co-owner and canSetCoOwner: the Add a co-owner row only (FRM-8)")
    func noCoOwnerAndFlag() {
        let sut = makeSUT(coOwner: nil, canSetCoOwner: true)
        #expect(sut.isShown)
        #expect(sut.coOwnerName == nil)
        #expect(sut.showsAddRow)
        #expect(!sut.showsChange)
        #expect(!sut.showsRemove)
    }

    @Test("A co-owner exists and not canSetCoOwner: the row without buttons, no Add row (FRM-9)")
    func coOwnerWithoutFlag() {
        let sut = makeSUT(coOwner: cody, canSetCoOwner: false)
        #expect(sut.isShown)
        #expect(sut.coOwnerName == "Cody Coowner")
        #expect(!sut.showsChange)
        #expect(!sut.showsRemove)
        #expect(!sut.showsAddRow)
    }

    @Test("Neither: no card at all (FRM-25)")
    func neither() {
        let sut = makeSUT(coOwner: nil, canSetCoOwner: false)
        #expect(!sut.isShown)
        #expect(!sut.showsAddRow)
        #expect(!sut.showsChange)
        #expect(!sut.showsRemove)
        #expect(sut.coOwnerName == nil)
    }

    @Test("The card follows the shipped CoOwnerSectionState for Change and Remove")
    func agreesWithShippedSectionState() {
        for coOwner in [nil, cody] {
            for flag in [true, false] {
                let list = ListDetail(
                    id: "l", name: "n", theme: nil, year: 2026, visibility: .private, status: .active,
                    recipient: robin, owner: robin, coOwner: coOwner, myRole: .owner,
                    capabilities: ListCapabilities(
                        isRecipient: false, canSeeGiftActivity: true, canPurchase: false, canAddOffList: false,
                        canSeeOffList: false, canCreateItem: true, canSeeMembers: true, canEditList: true,
                        canDeleteList: true, canManageMembers: true, canSetCoOwner: flag, canLeaveList: false
                    ),
                    memberCount: 1, itemCount: nil, purchasedCount: nil,
                    createdAt: Date(timeIntervalSince1970: 0), updatedAt: Date(timeIntervalSince1970: 0), members: nil
                )
                let shipped = CoOwnerSectionState(detail: list)
                let sut = EditListCoOwnerCard(list: list)
                #expect(sut.showsRemove == shipped.showsRemove)
                #expect(sut.coOwnerName == shipped.currentCoOwnerName)
            }
        }
    }

    // MARK: Remove confirmation (FRM-10), the shipped wording unchanged

    @Test("The confirmation wording is exactly the shipped wording")
    func confirmationWording() {
        #expect(CoOwnerRemoveConfirmation.title(displayName: "Cody Coowner") == "Remove Cody Coowner as co-owner?")
        #expect(
            CoOwnerRemoveConfirmation.message(displayName: "Cody Coowner")
                == "Cody Coowner will no longer be a co-owner of this list."
        )
        #expect(CoOwnerRemoveConfirmation.confirmButtonTitle == "Remove")
    }

    @Test("A failed removal retries the removal, not the save; a failed save retries the save")
    func retryTargetsTheFailedAction() {
        #expect(EditRetry.action(after: .removeCoOwner) == .removeCoOwner)
        #expect(EditRetry.action(after: .save) == .save)
        #expect(EditRetry.action(after: nil) == nil)
    }

    @Test("Remove is not offered while a save or another mutation is in flight")
    func removeBlockedWhileBusy() {
        #expect(CoOwnerRemoval.canRemove(isMutating: false, isSaving: false))
        #expect(!CoOwnerRemoval.canRemove(isMutating: true, isSaving: false))
        #expect(!CoOwnerRemoval.canRemove(isMutating: false, isSaving: true))
    }

    // MARK: Where a failure goes (FRM-6, FRM-11)

    @Test("Co-owner not found (404 MEMBER_EMAIL_NOT_FOUND) goes on the email field with the shipped message")
    func memberEmailNotFound() {
        #expect(
            EditListFailure.placement(for: .memberEmailNotFound)
                == .coOwnerEmailField(message: "No account was found for that email address.")
        )
        #expect(ListError.memberEmailNotFound.userMessage == "No account was found for that email address.")
    }

    @Test("The list is gone (404) closes the sheet, the same answer as ListScreenExit")
    func listGoneClosesTheSheet() {
        #expect(EditListFailure.placement(for: .notFound) == .closeSheet)
        #expect(ListScreenExit.shouldDismissEdit(for: .notFound))
    }

    @Test("Other save failures stay in the banner with Retry and Dismiss", arguments: [
        ListError.network, .server, .invalidResponse, .rateLimited(retryAfter: 12), .forbidden,
        .validation(message: "Not allowed.")
    ])
    func otherFailuresUseTheBanner(error: ListError) {
        #expect(EditListFailure.placement(for: error) == .banner)
    }
}
