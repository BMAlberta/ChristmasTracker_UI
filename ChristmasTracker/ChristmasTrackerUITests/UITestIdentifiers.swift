//
//  UITestIdentifiers.swift
//  ChristmasTrackerUITests
//
//  UT1b: the single declaration of every accessibility identifier the UI tests rely on. Convention:
//  `<screen>.<element>`, literal, never built from display text. Every identifier here is set by
//  the production views.
//

import Foundation

enum UITestIdentifiers {

    enum Login {
        /// NEW: the email text field on the sign-in screen.
        static let emailField = "login.emailField"
        /// NEW: the password secure field on the sign-in screen.
        static let passwordField = "login.passwordField"
        /// NEW: the sign-in button.
        static let signInButton = "login.signInButton"
    }

    enum Dashboard {
        /// A marker on the root container of the lists (dashboard) screen.
        static let root = "dashboard.root"

        /// The identifiers of the OLD dashboard (before DSH1-S4). They no longer exist in the app: the
        /// only use left is the assertion that they are ABSENT (DSH-3). Never use them to find an element.
        enum Retired {
            static let segmentPicker = "dashboard.segmentPicker"
            static let listRowPrefix = "dashboard.listRow"
            static let newListButton = "dashboard.newListButton"
        }

        // MARK: DSH1-S3/S4: the redesigned dashboard (spec 01 section 10). Set by the views in S4/S5.

        static let header = "dashboard.header"
        /// The countdown pill. Label: the full phrase ("5 days to Christmas"). Two identifiers, no
        /// accessibility value: the normal pill is `dashboard.pill`; the emphasized (gold) pill, used at
        /// 7 days or fewer and on Christmas Day, is `dashboard.pillSoon`.
        static let pill = "dashboard.pill"
        static let pillSoon = "dashboard.pillSoon"
        static let newButton = "dashboard.new"
        /// One element: headline, supporting line and tone chip in its label.
        static let sentence = "dashboard.sentence"
        static let statBought = "dashboard.statBought"
        static let statSpent = "dashboard.statSpent"
        static let statBudget = "dashboard.statBudget"
        static let bannerStale = "dashboard.bannerStale"
        static let bannerRetry = "dashboard.bannerRetry"
        /// ERR1-E2: the container of the full-error state (FullErrorStateView) when the first load failed.
        static let error = "dashboard.error"
        /// The three view switches: icon-only buttons that carry the selected trait when chosen.
        static let viewSwitchDetailed = "dashboard.viewSwitchDetailed"
        static let viewSwitchCompact = "dashboard.viewSwitchCompact"
        static let viewSwitchRows = "dashboard.viewSwitchRows"
        /// Section markers (header or container of the section).
        static let sectionShopping = "dashboard.sectionShopping"
        static let sectionDone = "dashboard.sectionDone"
        static let sectionOwn = "dashboard.sectionOwn"
        static let sectionFollowing = "dashboard.sectionFollowing"
        /// The "Archived lists (n)" link row.
        static let archived = "dashboard.archived"
        /// The loading skeleton container.
        static let loading = "dashboard.loading"
        /// The "Create a list" button of the empty state.
        static let emptyCreate = "dashboard.emptyCreate"

        /// Bases of the per-list identifiers (built in the app only through `AccessibilityID.make`).
        static let cardPrefix = "dashboard.card"
        static let rowPrefix = "dashboard.row"
        static let tagPrefix = "dashboard.tag"

        static func card(id: String) -> String { "\(cardPrefix).\(id)" }
        static func row(id: String) -> String { "\(rowPrefix).\(id)" }
        static func tag(id: String) -> String { "\(tagPrefix).\(id)" }
    }

    /// DSH1-S5: the archived lists screen (Rows style). The rows are built in the app only through
    /// `AccessibilityID.make("archived.row", id:)`.
    enum Archived {
        static let root = "archived.root"
        static let rowPrefix = "archived.row"
        static func row(id: String) -> String { "\(rowPrefix).\(id)" }
    }

    enum CreateList {
        /// Existing in CreateListView.
        static let nameField = "createList.nameField"
        /// Existing in CreateListView.
        static let createButton = "createList.createButton"
        /// FRM1-3: kept, now the field of the DETAILS card.
        static let themeField = "createList.themeField"
        /// FRM1-3: kept, now the close circle of the header.
        static let cancelButton = "createList.cancelButton"
        /// FRM1-3: the two circle buttons that replace the stepper; the year is in their label.
        static let yearPrevious = "createList.year.previous"
        static let yearNext = "createList.year.next"
        /// FRM1-3: one radio row per recipient, `AccessibilityID.make("createList.recipient", id:)`.
        static let recipientPrefix = "createList.recipient"
        static func recipient(id: String) -> String { "\(recipientPrefix).\(id)" }
        /// FRM1-3: the radio group of the visibility card and its two rows.
        static let visibilityPicker = "createList.visibilityPicker"
        static let visibilityPrivate = "createList.visibility.private"
        static let visibilityPublic = "createList.visibility.public"
        /// FRM1-3: the failure banner (its message element) and its Retry button.
        static let banner = "createList.banner"
        static let bannerRetry = "createList.bannerRetry"
        /// FRM1-3: the 409 banner action has no identifier of its own; it is found by its words.
        static let openExistingTitle = "Open the existing list"
    }

    /// FRM1-4 (spec 04 section 10): the Edit list form. Ids marked ASSUMED are not in the spec's list.
    enum EditList {
        static let nameField = "editList.nameField"
        static let themeField = "editList.themeField"
        static let coOwnerEmailField = "editList.coOwnerEmailField"
        static let removeCoOwnerButton = "editList.removeCoOwnerButton"
        static let saveButton = "editList.saveButton"
        /// The close circle.
        static let cancelButton = "editList.cancelButton"
        static let visibilityPicker = "editList.visibilityPicker"
        static let visibilityPrivate = "editList.visibility.private"
        static let visibilityPublic = "editList.visibility.public"
        static let coOwnerChange = "editList.coOwner.change"
        static let coOwnerAdd = "editList.coOwner.add"
        /// ASSUMED: the Cancel row under the opened email field.
        static let coOwnerCancel = "editList.coOwner.cancel"
        /// ASSUMED: the co-owner's own row (name, "Co-owner").
        static let coOwnerRow = "editList.coOwner.row"
        /// ASSUMED: the two read-only rows of the FIXED AFTER CREATION card.
        static let fixedRecipient = "editList.fixed.recipient"
        static let fixedYear = "editList.fixed.year"
        /// ASSUMED: the stored Invite only or Friends only row, `editList.visibility.<inviteOnly|friendsOnly>`.
        static let visibilityPrefix = "editList.visibility"
        /// ASSUMED: banner message, Retry and Dismiss of a failed save or removal.
        static let banner = "editList.banner"
        static let bannerRetry = "editList.bannerRetry"
        static let bannerDismiss = "editList.bannerDismiss"
        /// FRM1-1 shared discard prompt.
        static let discardConfirm = "form.discard.confirm"
        static let discardKeepEditing = "form.discard.keepEditing"
    }

    /// FRM1-5 (spec 04 section 10): the Add item form. The spec keeps "item.add.*" and "item.edit.*" but no such
    /// identifier exists in the app yet; every id below is ASSUMED (names mirror the list forms).
    enum ItemAdd {
        static let nameField = "item.add.nameField"
        static let descriptionField = "item.add.descriptionField"
        static let urlField = "item.add.urlField"
        static let imageUrlField = "item.add.imageUrlField"
        static let priceField = "item.add.priceField"
        /// SwiftUI splits a stepper's identifier: the buttons are `item.add.quantity-Increment` and `-Decrement`.
        static let quantity = "item.add.quantity"
        /// The action bar button (its label is the state words).
        static let addButton = "item.add.addButton"
        /// The close circle.
        static let cancelButton = "item.add.cancelButton"
        /// The header sentence, ONE element: the chip words (when shown), the headline and the supporting line.
        static let sentence = "item.add.sentence"
        static let banner = "item.add.banner"
        static let bannerRetry = "item.add.bannerRetry"
        static let bannerDismiss = "item.add.bannerDismiss"
    }

    /// FRM1-5: the Edit item form (same ASSUMED naming as `ItemAdd`).
    enum ItemEdit {
        static let nameField = "item.edit.nameField"
        static let descriptionField = "item.edit.descriptionField"
        static let urlField = "item.edit.urlField"
        static let imageUrlField = "item.edit.imageUrlField"
        static let priceField = "item.edit.priceField"
        static let quantity = "item.edit.quantity"
        static let saveButton = "item.edit.saveButton"
        static let cancelButton = "item.edit.cancelButton"
        static let sentence = "item.edit.sentence"
        static let banner = "item.edit.banner"
        static let bannerRetry = "item.edit.bannerRetry"
        static let bannerDismiss = "item.edit.bannerDismiss"
    }

    /// FRM1-5: identifiers shared by both item forms (named in spec 04 section 10).
    enum ItemForm {
        /// The three-way High, Medium, Low control; its segments are buttons labelled with the words.
        static let prioritySegmented = "item.priority.segmented"
        /// The line under it; its label is the word with the number ("Medium (4)").
        static let priorityValue = "item.priority.value"
        /// The image status row (a live region; label is title and detail).
        static let imageStatus = "item.imageStatus"
        /// The disclosure "Use a different image link" / "Hide image link".
        static let imageLinkToggle = "item.imageLinkToggle"
        /// The "I already bought this" switch (Add only) and the summary line under the card.
        static let purchaseToggle = "item.purchaseToggle"
        static let purchaseSummary = "item.purchaseSummary"
        /// The Edit action "Find a picture" (FRM1-5; appears for an item with a link and no picture).
        static let findPicture = "item.findPicture"
    }

    enum ListDetail {
        /// NEW (UT2): a marker on the root container of the list detail screen (the ScrollView in
        /// ListDetailView.detailContent), present once the detail has loaded.
        static let root = "listDetail.root"

        /// Retired in LST1-6c with the old list detail screen. They no longer exist in the app: the only use
        /// left is the assertion that they are ABSENT. Mapping: `itemStatus` -> the state words in the
        /// `list.item.<id>` label (the pill is not queryable, spec 10); `purchaseCount` -> `list.stat.*`;
        /// `editButton`, `archiveButton`, `addMemberButton`, `leaveButton` -> `menu.*` and the members sheet;
        /// `addItemButton` -> `list.add` and `list.empty.add`.
        enum Retired {
            static let itemStatus = "listDetail.itemStatus"
            static let purchaseCount = "listDetail.purchaseCount"
            static let editButton = "listDetail.editButton"
            static let archiveButton = "listDetail.archiveButton"
            static let addItemButton = "listDetail.addItemButton"
            static let itemsUnavailable = "listDetail.itemsUnavailable"
            /// Retired in LST1-7 with `MembersSectionView`: Leave left the members sheet for the List actions sheet.
            static let leaveButton = "listDetail.leaveButton"
            static let addMemberButton = "listDetail.addMemberButton"
            static let removeMemberButton = "listDetail.removeMemberButton"
        }
    }

    /// LST1-7: the List actions sheet's confirmations and the Members sheet.
    enum Sheets {
        static let archiveTitle = "menu.archive.title"
        static let archiveMessage = "menu.archive.message"
        static let archiveConfirm = "menu.archive.confirm"
        static let archiveCancel = "menu.archive.cancel"
        static let leaveTitle = "menu.leave.title"
        static let leaveMessage = "menu.leave.message"
        static let leaveConfirm = "menu.leave.confirm"
        static let leaveCancel = "menu.leave.cancel"
        static let membersRowPrefix = "members.row"
        static let membersRemove = "members.remove"
        static let membersName = "members.name"
        static let membersAvatar = "members.avatar"
        static let membersAdd = "members.add"
        static let membersClose = "members.close"
        static let membersBanner = "members.actionBanner"
        static let membersOwnerNote = "members.ownerNote"
        static func membersRow(id: String) -> String { membersRowPrefix + "." + id }
    }

    /// LST1-8: the quick record-purchase sheet of the list screen (spec 02 sections 8 and 13) and the toast.
    enum Buy {
        static let sheet = "buy.sheet"
        static let quantity = "buy.quantity"
        static let cost = "buy.cost"
        /// POLISH4-1 (R10): the Done button of the keyboard toolbar on the cost field.
        static let keyboardDone = "buy.keyboardDone"
        /// POLISH1-5 (B3): the inline cost error under the field; exists only while an issue is revealed.
        static let costError = "buy.cost.error"
        static let more = "buy.more"
        static let submit = "buy.submit"
        static let cancel = "buy.cancel"
        static let note = "buy.note"
        static let banner = "buy.banner"
        static let warnTitle = "buy.warn.title"
        static let warnBlock = "buy.warn.block"
        static let warnConfirm = "buy.warn.confirm"
        static let warnChange = "buy.warn.change"
        static let store = "buy.store"
        static let confirmation = "buy.confirmation"
        static let tracking = "buy.tracking"
        static let notes = "buy.notes"
        static let toast = "toast"
    }

    /// LST1-6b: the list detail body (spec 02 section 13), shown by the scenario host.
    enum ListBody {
        static let sentence = "list.sentence"
        static let statBought = "list.stat.bought"
        static let statByYou = "list.stat.byYou"
        static let statSpent = "list.stat.spent"
        static let add = "list.add"
        /// LST1-6c: the wired screen.
        static let header = "list.header"
        static let headerAvatar = "list.header.avatar"
        static let back = "list.back"
        static let menu = "list.menu"
        static let bannerStale = "list.banner.stale"
        static let bannerRetry = "list.banner.retry"
        static let itemViewDetailed = "list.itemView.detailed"
        static let itemViewCompact = "list.itemView.compact"
        static let itemViewGallery = "list.itemView.gallery"
        static let groupPrefix = "list.group"
        static let menuEdit = "menu.edit"
        static let menuMembers = "menu.members"
        static let menuArchive = "menu.archive"
        static let menuLeave = "menu.leave"
        /// LST1-9: the rest of spec 02 section 13 that the new tests read.
        static let title = "list.title"
        static let meta = "list.meta"
        static let loading = "list.loading"
        static let empty = "list.empty"
        static let emptyAdd = "list.empty.add"
        static let itemsUnavailable = "list.itemsUnavailable"
        static let groupOpen = "list.group.open"
        static let groupBought = "list.group.bought"
        static let groupSurprises = "list.group.surprises"
        static let groupItems = "list.group.items"
        static let groupTileSuffix = ".tile"
        static let itemPrefix = "list.item"
        static let buySuffix = ".buy"
        static func item(id: String) -> String { itemPrefix + "." + id }
        static func buy(id: String) -> String { item(id: id) + buySuffix }
    }
}
