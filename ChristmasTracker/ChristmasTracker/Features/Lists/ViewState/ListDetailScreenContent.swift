//
//  ListDetailScreenContent.swift
//  ChristmasTracker
//
//  LST1-6a / spec 02: the pure composition of everything the list detail screen shows. The budget is
//  passed in, never computed here. Blind kinds never get state words, counts, "Surprise" or purchase hints.
//

import Foundation

nonisolated struct ListDetailScreenContent: Equatable, Sendable {
    let viewKind: ListDetailViewKind
    let actions: ListDetailActions
    let title: String
    let avatarInitial: String
    let avatarIsOwnList: Bool
    let metaLine: ListDetailMetaLine
    let themeLine: String?
    let sentence: ListDetailSentence
    let statCells: [ListDetailStatCell]
    let groups: [ListDetailGroup]
    let rowDescriptions: [String: ListDetailRowDescription]
    let empty: ListDetailEmptyState?
    /// The stale banner stays a view concern.
    let showsStaleBannerSpace: Bool

    init(
        detail: ListDetail, items: [ListItem], budget: ListDetailBudget?, currentUserID: String?,
        currentYear: Int, currencyCode: String, locale: Locale
    ) {
        let gift = detail.asGiftList()
        let actions = ListDetailActions(capabilities: detail.capabilities, status: detail.status)
        let listItems = ListDetailItems(items: items, capabilities: detail.capabilities, status: detail.status)

        self.viewKind = actions.viewKind
        self.actions = actions
        self.title = detail.name
        self.avatarInitial = Self.initial(of: detail.recipient.displayName)
        self.avatarIsOwnList = actions.viewKind == .recipient
        self.metaLine = ListDetailMetaLine.make(list: gift, viewKind: actions.viewKind, currentUserID: currentUserID)
        self.themeLine = detail.theme.flatMap { $0.isEmpty ? nil : $0 }
        self.sentence = ListDetailSentence.make(
            list: gift, actions: actions, items: listItems, budget: budget,
            currentYear: currentYear, currencyCode: currencyCode, locale: locale
        )
        self.statCells = ListDetailStatCells.make(
            list: gift, actions: actions, items: listItems, budget: budget,
            currentYear: currentYear, currencyCode: currencyCode, locale: locale
        )
        self.groups = listItems.groups
        self.rowDescriptions = ListDetailRowDescription.descriptions(
            groups: listItems.groups, viewKind: actions.viewKind, currencyCode: currencyCode, locale: locale
        )
        self.empty = listItems.isEmpty
            ? ListDetailEmptyState.make(recipientName: detail.recipient.displayName, actions: actions)
            : nil
        self.showsStaleBannerSpace = false
    }

    private static func initial(of name: String) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = trimmed.first else { return "?" }
        return String(first).uppercased()
    }
}

// MARK: - Meta line

nonisolated struct ListDetailMetaLine: Equatable, Sendable {
    /// Ordinary spaces: VoiceOver and the text contract.
    let plain: String
    /// The same words with non-breaking spaces between a number and its unit.
    let display: String

    static func make(list: GiftList, viewKind: ListDetailViewKind, currentUserID: String?) -> ListDetailMetaLine {
        let nb = NonBreakingText.space
        let name = list.recipient.displayName

        if viewKind == .recipient {
            let tail = list.memberCount > 0 ? "Shared with\(nb)\(list.memberCount)" : "Not shared yet"
            return line(["Your list", tail])
        }
        var parts = ["For \(name)", String(list.year)]
        if let currentUserID, ListDetailMeta.isCoOwner(list: list, currentUserID: currentUserID) {
            parts.append("Owned by \(list.owner.displayName)")
        } else {
            let unit = list.memberCount == 1 ? "member" : "members"
            parts.append(visibilityWord(list.visibility))
            parts.append("\(list.memberCount)\(nb)\(unit)")
        }
        return line(parts)
    }

    /// The separator keeps with the part before it (non-breaking space before the dot), so a wrapped line never
    /// starts with "·"; `plain` turns the non-breaking spaces back.
    private static func line(_ parts: [String]) -> ListDetailMetaLine {
        let display = NonBreakingText.joinedWithDots(parts)
        return ListDetailMetaLine(plain: NonBreakingText.spoken(display), display: display)
    }

    private static func visibilityWord(_ visibility: ListVisibility) -> String {
        switch visibility {
        case .private: return "Private"
        case .inviteOnly: return "Invite only"
        case .friendsOnly: return "Friends only"
        case .public: return "Public"
        }
    }
}
