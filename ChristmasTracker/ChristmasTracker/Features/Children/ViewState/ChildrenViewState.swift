//
//  ChildrenViewState.swift
//  ChristmasTracker
//
//  Pure view states and form rules for the Children screen and the recipient picker of the
//  create-list form. Children's names are personal data: nothing here logs them.
//

import Foundation

// MARK: - Load phase

nonisolated enum ChildrenLoadPhase: Equatable, Sendable {
    case idle
    case loading
    case loaded
    case failed(ChildError)
}

// MARK: - Children screen

nonisolated struct ChildRowState: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let relationshipTitle: String
    /// Where this child's deletion is: checking lists, or removing. The confirming row has none.
    var status: ChildRowDeletionStatus = .none

    var showsProgress: Bool {
        switch status {
        case .none: false
        case .checking, .removing: true
        }
    }

    var accessibilityLabel: String {
        switch status {
        case .none: "\(title), \(relationshipTitle)"
        case .checking: "\(title), \(relationshipTitle), checking lists"
        case .removing: "\(title), \(relationshipTitle), removing"
        }
    }
}

nonisolated enum ChildRowDeletionStatus: Equatable, Sendable {
    case none
    case checking
    case removing
}

/// The banner for a finished deletion that did not remove the child.
nonisolated struct ChildDeletionBanner: Equatable, Sendable {
    let state: InlineErrorBannerState
}

nonisolated struct ChildDeleteConfirmation: Equatable, Sendable {
    let title: String
    let message: String
    let confirmButtonTitle: String
}

nonisolated struct ChildrenState: Equatable, Sendable {
    let rows: [ChildRowState]
    let showsLoading: Bool
    let showsEmptyState: Bool

    var emptyText: String {
        "No children added yet."
    }

    init(children: [Child], phase: ChildrenLoadPhase, deletion: ChildDeletionPresentation = .idle) {
        rows = children.map { child in
            var status = ChildRowDeletionStatus.none
            switch deletion.phase {
            case .planning(let id) where id == child.id: status = .checking
            case .executing(let id) where id == child.id: status = .removing
            default: break
            }
            return ChildRowState(
                id: child.id,
                title: child.shownName,
                relationshipTitle: child.relationship.title,
                status: status
            )
        }
        switch phase {
        case .idle:
            showsLoading = false
            showsEmptyState = false
        case .loading:
            showsLoading = true
            showsEmptyState = false
        case .loaded:
            showsLoading = false
            showsEmptyState = children.isEmpty
        case .failed:
            showsLoading = false
            showsEmptyState = false
        }
    }

    static let blockedMessage =
        "An active list of this child can't be archived by you. The person who owns it must archive it first."

    /// The confirmation for a plan; nil for a blocked plan (the banner explains instead).
    static func deleteConfirmation(for child: Child, plan: ChildDeletionPlan) -> ChildDeleteConfirmation? {
        switch plan {
        case .blocked:
            return nil
        case .deleteNow:
            return ChildDeleteConfirmation(
                title: "Delete this child?",
                message: "\(child.shownName) will be removed.",
                confirmButtonTitle: "Delete"
            )
        case .archiveThenDelete(let listIds):
            let count = listIds.count
            return ChildDeleteConfirmation(
                title: count == 1
                    ? "Archive 1 list and delete this child?"
                    : "Archive \(count) lists and delete this child?",
                message: "\(child.shownName)'s active lists will move to Archived and can't be edited afterwards. Archived lists stay available there. This can't be undone.",
                confirmButtonTitle: "Archive and Delete"
            )
        }
    }

    /// The banner for a result that did not remove the child; nil for success.
    static func banner(for result: ChildDeletionResult) -> ChildDeletionBanner? {
        switch result {
        case .deleted, .archivedThenDeleted:
            return nil
        case .partialFailure(let archived, let total, let error):
            return ChildDeletionBanner(state: InlineErrorBannerState(
                message: "Archived \(archived) of \(total) lists. The child was not removed.",
                canRetry: ChildErrorPresentation(error).isRetryable,
                isDismissible: true
            ))
        case .failed(let error):
            return ChildDeletionBanner(state: InlineErrorBannerState(
                message: error.userMessage,
                canRetry: ChildErrorPresentation(error).isRetryable,
                isDismissible: true
            ))
        case .blocked:
            return ChildDeletionBanner(state: InlineErrorBannerState(
                message: blockedMessage,
                canRetry: false,
                isDismissible: true
            ))
        }
    }

    static func progressAnnouncement(for plan: ChildDeletionPlan) -> String {
        switch plan {
        case .archiveThenDelete: "Archiving lists"
        case .deleteNow, .blocked: "Deleting child"
        }
    }

    static let planningAnnouncement = "Checking lists"

    /// Try Again announces from the recomputed plan; nil for a blocked plan (the banner explains).
    static func retryAnnouncement(for plan: ChildDeletionPlan) -> String? {
        switch plan {
        case .blocked: nil
        case .archiveThenDelete, .deleteNow: progressAnnouncement(for: plan)
        }
    }

    /// nil for results whose banner announces itself.
    static func resultAnnouncement(for result: ChildDeletionResult) -> String? {
        switch result {
        case .deleted:
            return "Child removed"
        case .archivedThenDeleted(let count):
            return count == 1
                ? "Archived 1 list and removed the child"
                : "Archived \(count) lists and removed the child"
        case .partialFailure, .failed, .blocked:
            return nil
        }
    }

    /// False while the child service is mutating or a deletion is planning, confirming or executing.
    static func deleteControlsEnabled(isMutating: Bool, deletion: ChildDeletionPresentation) -> Bool {
        !isMutating && deletion.isIdle
    }
}

// MARK: - Add child form

nonisolated struct ChildFormValidity: Equatable, Sendable {
    let firstNameInvalid: Bool
    let lastNameInvalid: Bool
    let displayNameInvalid: Bool

    var isValid: Bool {
        !firstNameInvalid && !lastNameInvalid && !displayNameInvalid
    }
}

nonisolated enum ChildFormValidation {
    static let nameLimit = 100
    static let displayNameLimit = 200

    static func validate(firstName: String, lastName: String, displayName: String) -> ChildFormValidity {
        let display = trimmed(displayName)
        return ChildFormValidity(
            firstNameInvalid: !(1...nameLimit).contains(trimmed(firstName).count),
            lastNameInvalid: !(1...nameLimit).contains(trimmed(lastName).count),
            displayNameInvalid: !display.isEmpty && display.count > displayNameLimit
        )
    }

    /// Valid input and no mutation in flight: a form cannot be submitted twice.
    static func canSubmit(firstName: String, lastName: String, displayName: String, isMutating: Bool) -> Bool {
        !isMutating && validate(firstName: firstName, lastName: lastName, displayName: displayName).isValid
    }

    static func makeInput(
        firstName: String,
        lastName: String,
        displayName: String,
        relationship: ChildRelationship
    ) -> CreateChildInput {
        let display = trimmed(displayName)
        return CreateChildInput(
            firstName: trimmed(firstName),
            lastName: trimmed(lastName),
            displayName: display.isEmpty ? nil : display,
            relationship: relationship
        )
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Recipient picker

nonisolated struct RecipientOption: Identifiable, Equatable, Sendable {
    let id: String
    let title: String
    let isSelf: Bool
    /// FRM1-3: the line under the title ("Your own list", "Your child").
    var subtitle: String = ""
    /// FRM1-3: the first name as the app stores it, for the name prefill. Nil for yourself ("My 2026 ...").
    var firstName: String?
}

/// The recipient picker of the create-list form. "You" is always offered, so a slow or failed
/// child fetch never blocks creating a list for yourself. Children are offered only once loaded.
nonisolated struct CreateListRecipientOptions: Equatable, Sendable {
    let options: [RecipientOption]
    let showsLoading: Bool
    let showsEmptyHint: Bool

    private let currentUserId: String

    var defaultSelectionId: String {
        currentUserId
    }

    init(currentUserId: String, children: [Child], phase: ChildrenLoadPhase) {
        self.currentUserId = currentUserId
        var offered = [RecipientOption(
            id: currentUserId, title: "You", isSelf: true, subtitle: "Your own list", firstName: nil
        )]
        switch phase {
        case .idle:
            showsLoading = false
            showsEmptyHint = false
        case .loading:
            showsLoading = true
            showsEmptyHint = false
        case .loaded:
            offered += children.map {
                RecipientOption(
                    id: $0.id, title: $0.shownName, isSelf: false, subtitle: "Your child", firstName: $0.firstName
                )
            }
            showsLoading = false
            showsEmptyHint = children.isEmpty
        case .failed:
            showsLoading = false
            showsEmptyHint = false
        }
        options = offered
    }

    /// The visible selection kept valid: `current` when it is an offered option, otherwise the
    /// default (so a child that is no longer offered resets the picker to "You").
    func resolvedSelection(current: String?) -> String {
        guard let current, options.contains(where: { $0.id == current }) else { return defaultSelectionId }
        return current
    }

    /// The recipient id for a picker selection: an offered option's id, otherwise the current
    /// user. Never an arbitrary id.
    func recipientId(forSelection selection: String?) -> String {
        guard let selection, options.contains(where: { $0.id == selection }) else { return currentUserId }
        return selection
    }
}
