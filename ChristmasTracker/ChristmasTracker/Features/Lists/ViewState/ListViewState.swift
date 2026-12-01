//
//  ListViewState.swift
//  ChristmasTracker
//
//  Pure view states for the list screens. They are built from domain models and answer every
//  "should this show" question through ListPermissions (server flags), never through the
//  viewer's role. When counts are hidden the fields are simply nil or false: nothing here
//  (no note, zero or label) hints that hidden items exist.
//

import Foundation

// MARK: - Detail

/// What the list detail screen shows and offers.
nonisolated struct ListDetailState: Equatable, Sendable {
    let title: String
    let subtitle: String
    let year: Int
    let theme: String?
    let visibilityTitle: String
    let visibilityIcon: String
    let badgeTitle: String
    let badgeTone: ListRoleBadge.Tone
    let showsEditAction: Bool
    let showsDeleteAction: Bool
    let memberCountText: String
    let showsMembersSection: Bool
    let showsStatsCard: Bool
    let itemCountText: String?
    let purchasedCountText: String?
    let showsProgress: Bool
    let progress: Double?
    let showsAddItemAction: Bool
    let isArchived: Bool
    let showsArchivedBadge: Bool

    init(detail: ListDetail) {
        let permissions = ListPermissions(detail.capabilities)
        let badge = ListRoleBadge(detail: detail)
        let countsVisible = permissions.showsCounts(itemCount: detail.itemCount, purchasedCount: detail.purchasedCount)
        let progressVisible = permissions.showsProgress(
            itemCount: detail.itemCount,
            purchasedCount: detail.purchasedCount
        )

        title = detail.name
        subtitle = "For \(detail.recipientName)"
        year = detail.year
        theme = detail.theme
        visibilityTitle = detail.visibility.title
        visibilityIcon = detail.visibility.icon
        badgeTitle = badge.title
        badgeTone = badge.tone
        showsEditAction = permissions.canEditList
        showsDeleteAction = permissions.canDeleteList
        memberCountText = ListCountText.members(detail.memberCount)
        showsMembersSection = permissions.showsMembersSection && detail.members != nil
        showsStatsCard = countsVisible
        itemCountText = countsVisible ? detail.itemCount.map(ListCountText.items) : nil
        purchasedCountText = countsVisible ? detail.purchasedCount.map(ListCountText.purchased) : nil
        showsProgress = progressVisible
        progress = progressVisible ? detail.progress : nil
        showsAddItemAction = detail.capabilities.canCreateItem
        isArchived = detail.status == .archived
        showsArchivedBadge = detail.status == .archived
    }
}

// MARK: - Count texts

private nonisolated enum ListCountText {
    static func items(_ count: Int) -> String {
        count == 1 ? "1 item" : "\(count) items"
    }

    static func purchased(_ count: Int) -> String {
        "\(count) purchased"
    }

    static func members(_ count: Int) -> String {
        count == 1 ? "1 member" : "\(count) members"
    }
}

// MARK: - Visibility

nonisolated extension ListVisibility {
    /// The user-facing name.
    var title: String {
        switch self {
        case .private: return "Private"
        case .inviteOnly: return "Invite Only"
        case .friendsOnly: return "Friends Only"
        case .public: return "Public"
        }
    }

    /// SF Symbol name for the visibility.
    var icon: String {
        switch self {
        case .private: return "lock.fill"
        case .inviteOnly: return "person.2.fill"
        case .friendsOnly: return "person.crop.circle.badge.checkmark"
        case .public: return "globe"
        }
    }
}

// MARK: - Forms

nonisolated struct CreateFormValidity: Equatable, Sendable {
    let nameEmptyOrTooLong: Bool
    let themeTooLong: Bool
    let yearOutOfRange: Bool

    var isValid: Bool {
        !nameEmptyOrTooLong && !themeTooLong && !yearOutOfRange
    }
}

nonisolated struct EditFormValidity: Equatable, Sendable {
    let nameEmptyOrTooLong: Bool
    let themeTooLong: Bool

    var isValid: Bool {
        !nameEmptyOrTooLong && !themeTooLong
    }
}

/// Rules and request builders of the create and edit forms.
nonisolated enum ListFormValidation {
    static let nameLimit = 200
    static let themeLimit = 500
    static let yearRange = 2000...2100

    static let selectableVisibilities: [ListVisibility] = [.private, .inviteOnly, .friendsOnly, .public]

    static func validateCreate(name: String, theme: String, year: Int) -> CreateFormValidity {
        CreateFormValidity(
            nameEmptyOrTooLong: isNameInvalid(name),
            themeTooLong: isThemeTooLong(theme),
            yearOutOfRange: !yearRange.contains(year)
        )
    }

    static func validateEdit(name: String, theme: String) -> EditFormValidity {
        EditFormValidity(nameEmptyOrTooLong: isNameInvalid(name), themeTooLong: isThemeTooLong(theme))
    }

    static func makeCreateInput(
        recipientId: String,
        name: String,
        theme: String,
        year: Int,
        visibility: ListVisibility
    ) -> CreateListInput {
        let trimmedTheme = trimmed(theme)
        return CreateListInput(
            recipientId: recipientId,
            year: year,
            name: trimmed(name),
            theme: trimmedTheme.isEmpty ? nil : trimmedTheme,
            visibility: visibility
        )
    }

    /// Only the changed fields, or nil when nothing changed. UpdateListInput.theme nil means
    /// "leave unchanged", so clearing an existing theme sends the empty string.
    static func makeUpdateInput(
        original: ListDetail,
        name: String,
        theme: String,
        visibility: ListVisibility,
        coOwner: CoOwnerChange = .unchanged
    ) -> UpdateListInput? {
        let newName = trimmed(name)
        let newTheme = trimmed(theme)
        let oldTheme = trimmed(original.theme ?? "")

        let nameChange: String? = newName != original.name ? newName : nil
        let themeChange: String? = newTheme != oldTheme ? newTheme : nil
        let visibilityChange: ListVisibility? = visibility != original.visibility ? visibility : nil

        guard nameChange != nil || themeChange != nil || visibilityChange != nil || coOwner != .unchanged else {
            return nil
        }
        return UpdateListInput(name: nameChange, theme: themeChange, visibility: visibilityChange, coOwner: coOwner)
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func isNameInvalid(_ name: String) -> Bool {
        let count = trimmed(name).count
        return count < 1 || count > nameLimit
    }

    private static func isThemeTooLong(_ theme: String) -> Bool {
        trimmed(theme).count > themeLimit
    }
}

// MARK: - Errors

/// How a ListError is shown: the message, whether a retry makes sense, and whether the screen
/// should be left because the list is gone or read-only.
nonisolated struct ListErrorPresentation: Equatable, Sendable {
    let message: String
    let isRetryable: Bool
    let shouldLeaveScreen: Bool

    init(_ error: ListError) {
        message = error.userMessage
        switch error {
        case .network, .server, .rateLimited, .invalidResponse:
            isRetryable = true
        case .forbidden, .notFound, .recipientNotFound, .duplicateRecipientYear, .archivedReadOnly,
             .validation, .unauthorized, .sessionEnded, .memberEmailNotFound, .alreadyMember,
             .membershipNotFound:
            isRetryable = false
        }
        switch error {
        case .notFound:
            shouldLeaveScreen = true
        case .forbidden, .archivedReadOnly, .recipientNotFound, .duplicateRecipientYear, .validation, .rateLimited,
             .unauthorized, .sessionEnded, .network, .invalidResponse, .server, .memberEmailNotFound,
             .alreadyMember, .membershipNotFound:
            shouldLeaveScreen = false
        }
    }
}

/// When the detail and edit screens leave because their list is gone or read-only. True exactly
/// for the errors ListErrorPresentation marks with shouldLeaveScreen.
nonisolated enum ListScreenExit {
    static func shouldDismissDetail(for error: ListError?) -> Bool {
        shouldLeave(error)
    }

    static func shouldDismissEdit(for error: ListError?) -> Bool {
        shouldLeave(error)
    }

    /// The detail screen of `openListId` leaves when that very list was reported gone.
    static func shouldDismissDetail(goneListId: String?, openListId: String) -> Bool {
        goneListId == openListId
    }

    /// The edit sheet of `editedListId` leaves when that very list was reported gone.
    static func shouldDismissEdit(goneListId: String?, editedListId: String) -> Bool {
        goneListId == editedListId
    }

    private static func shouldLeave(_ error: ListError?) -> Bool {
        guard let error else { return false }
        return ListErrorPresentation(error).shouldLeaveScreen
    }
}

// MARK: - Items scope

/// Items render only under the list they were loaded for.
nonisolated enum ListItemsScope {
    static func itemsToShow<Item>(_ items: [Item], currentListId: String?, listId: String) -> [Item] {
        currentListId == listId ? items : []
    }
}

// MARK: - Delete confirmation

/// Deleting a list is presented as archiving it.
nonisolated enum ListArchiveConfirmation {
    static let title = "Archive this list?"
    static let message = "The list moves to Archived and can no longer be edited. "
        + "Items and purchases can still be recorded there."
    static let confirmButtonTitle = "Archive List"
    static let actionTitle = "Archive List"
}

nonisolated enum ListArchivedBadge {
    static let title = "Archived"
}

// MARK: - Segments

/// The two tabs of the lists screen.
nonisolated enum ListSegment: String, CaseIterable, Sendable {
    case active
    case archived

    var title: String {
        switch self {
        case .active: return "Active"
        case .archived: return "Archived"
        }
    }

    /// Active holds ACTIVE and DRAFT lists; Archived holds ARCHIVED ones.
    func includes(_ status: ListStatus) -> Bool {
        switch (self, status) {
        case (.active, .active), (.active, .draft), (.archived, .archived):
            return true
        case (.active, .archived), (.archived, .active), (.archived, .draft):
            return false
        }
    }
}
