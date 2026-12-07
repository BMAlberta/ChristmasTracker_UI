//
//  ListErrorTests.swift
//  ChristmasTrackerTests
//
//  Story I3a-L2: ListError.userMessage (pure) and errorDescription.
//
//  Contract: plain messages; documented server message text appears ONLY for `validation`;
//  no ids or names ever; every case has a non-empty message.
//
//  Will not compile until ListError has the new cases and `userMessage`.
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("ListError messages")
struct ListErrorTests {

    static let serverText = "Name must be between 1 and 200 characters"

    /// Every case once. `validation` and `rateLimited` use sample associated values.
    nonisolated static let allCases: [ListError] = [
        .forbidden,
        .notFound,
        .recipientNotFound,
        .duplicateRecipientYear(existingListId: nil),
        .archivedReadOnly,
        .validation(message: serverText),
        .rateLimited(retryAfter: 30),
        .unauthorized,
        .sessionEnded,
        .network,
        .invalidResponse,
        .server,
        .memberEmailNotFound,
        .alreadyMember,
        .membershipNotFound
    ]

    /// Cases whose message is fixed text with no server data.
    nonisolated static let fixedCases: [ListError] = [
        .forbidden, .notFound, .recipientNotFound, .duplicateRecipientYear(existingListId: nil), .archivedReadOnly,
        .unauthorized, .sessionEnded, .network, .invalidResponse, .server,
        .memberEmailNotFound, .alreadyMember, .membershipNotFound
    ]

    @Test("every case has a non-empty user message", arguments: ListErrorTests.allCases)
    func messageIsNotEmpty(error: ListError) {
        #expect(!error.userMessage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    @Test("errorDescription returns the user message", arguments: ListErrorTests.allCases)
    func errorDescriptionMatchesUserMessage(error: ListError) {
        #expect(error.errorDescription == error.userMessage)
        #expect(error.localizedDescription == error.userMessage)
    }

    @Test("validation shows the server message text")
    func validationShowsServerText() {
        let error = ListError.validation(message: Self.serverText)
        #expect(error.userMessage.contains(Self.serverText))
    }

    @Test("validation shows whatever text the server sent, not a fixed string")
    func validationFollowsTheMessage() {
        let first = ListError.validation(message: "Theme must be at most 500 characters")
        let second = ListError.validation(message: "Year must be between 2000 and 2100")
        #expect(first.userMessage.contains("Theme must be at most 500 characters"))
        #expect(second.userMessage.contains("Year must be between 2000 and 2100"))
        #expect(first.userMessage != second.userMessage)
    }

    @Test("no other case shows the server text", arguments: ListErrorTests.fixedCases)
    func otherCasesDoNotEchoServerText(error: ListError) {
        #expect(!error.userMessage.contains(Self.serverText))
    }

    @Test("messages contain no list id, list name, recipient name or email", arguments: ListErrorTests.allCases)
    func messagesContainNoIdentifiers(error: ListError) {
        for forbidden in ["list-1", "Fake Family List", "Robin", "user-1", "@test.invalid", "@example.invalid"] {
            #expect(!error.userMessage.contains(forbidden))
        }
    }

    @Test("duplicateRecipientYear never shows the existing list id in any text")
    func duplicateYearHidesExistingId() {
        let withId = ListError.duplicateRecipientYear(existingListId: "list-123-secret")
        let without = ListError.duplicateRecipientYear(existingListId: nil)
        #expect(withId.userMessage == without.userMessage)
        #expect(!withId.userMessage.contains("list-123-secret"))
        #expect(!(withId.errorDescription ?? "").contains("list-123-secret"))
        #expect(!withId.localizedDescription.contains("list-123-secret"))
    }

    @Test("the fixed cases have distinct messages so the user can tell them apart")
    func fixedMessagesAreDistinct() {
        let distinct: [ListError] = [
            .forbidden, .notFound, .recipientNotFound, .duplicateRecipientYear(existingListId: nil),
            .archivedReadOnly, .network, .invalidResponse, .server,
            .memberEmailNotFound, .alreadyMember, .membershipNotFound
        ]
        let messages = Set(distinct.map(\.userMessage))
        #expect(messages.count == distinct.count)
    }

    @Test("Story I3b-M1: the member cases have their exact plain text")
    func memberCaseTexts() {
        #expect(ListError.memberEmailNotFound.userMessage == "No account was found for that email address.")
        #expect(ListError.alreadyMember.userMessage == "That person is already a member of this list.")
        #expect(ListError.membershipNotFound.userMessage == "That person is no longer a member of this list.")
    }

    @Test("Story I3b-M1: the member cases keep errorDescription equal to the user message")
    func memberCaseDescriptions() {
        for error in [ListError.memberEmailNotFound, .alreadyMember, .membershipNotFound] {
            #expect(error.errorDescription == error.userMessage)
        }
    }

    // ADDED (I3c-A): the archived message is the plain text of the 422, with the contraction.
    @Test("Story I3c-A: archivedReadOnly has its exact plain text and keeps errorDescription equal to it")
    func archivedReadOnlyText() {
        #expect(ListError.archivedReadOnly.userMessage == "This list is archived and can't be edited.")
        #expect(ListError.archivedReadOnly.errorDescription == ListError.archivedReadOnly.userMessage)
    }

    @Test("rateLimited has a message for any wait, including zero")
    func rateLimitedMessageForAnyWait() {
        for wait in [0.0, 1.0, 30.0, 600.0] {
            #expect(!ListError.rateLimited(retryAfter: wait).userMessage.isEmpty)
        }
    }

    @Test("ListError is Equatable on its associated values")
    func equatable() {
        #expect(ListError.validation(message: "a") == ListError.validation(message: "a"))
        #expect(ListError.validation(message: "a") != ListError.validation(message: "b"))
        #expect(ListError.rateLimited(retryAfter: 5) == ListError.rateLimited(retryAfter: 5))
        #expect(ListError.rateLimited(retryAfter: 5) != ListError.rateLimited(retryAfter: 6))
        #expect(ListError.notFound != ListError.recipientNotFound)
    }
}
