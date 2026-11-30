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
        /// NEW: a marker on the root container of the lists (dashboard) screen.
        static let root = "dashboard.root"
        /// Existing in DashboardView.
        static let segmentPicker = "dashboard.segmentPicker"
        /// UT2: the prefix of every list row identifier. DashboardView sets
        /// `AccessibilityID.make("dashboard.listRow", id: list.id)` (`dashboard.listRow.<id>`) on each row.
        static let listRowPrefix = "dashboard.listRow"
        /// Existing in DashboardView.
        static let newListButton = "dashboard.newListButton"

        /// UT2: the identifier of the row of one list: `dashboard.listRow.<id>` (NEW in production).
        static func listRow(id: String) -> String { "\(listRowPrefix).\(id)" }

        // MARK: DSH1-S3: the redesigned dashboard (spec 01 section 10). Set by the views in S4/S5.

        static let header = "dashboard.header"
        /// The countdown pill. Label: the full phrase ("5 days to Christmas"). Accessibility VALUE:
        /// "soon" when the pill is gold (7 days or fewer, and Christmas Day), otherwise empty.
        static let pill = "dashboard.pill"
        static let pillSoonValue = "soon"
        static let newButton = "dashboard.new"
        /// One element: headline, supporting line and tone chip in its label.
        static let sentence = "dashboard.sentence"
        static let statBought = "dashboard.statBought"
        static let statSpent = "dashboard.statSpent"
        static let statBudget = "dashboard.statBudget"
        static let bannerStale = "dashboard.bannerStale"
        static let bannerRetry = "dashboard.bannerRetry"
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

    enum CreateList {
        /// Existing in CreateListView.
        static let nameField = "createList.nameField"
        /// Existing in CreateListView.
        static let createButton = "createList.createButton"
    }

    enum ListDetail {
        /// NEW (UT2): a marker on the root container of the list detail screen (the ScrollView in
        /// ListDetailView.detailContent), present once the detail has loaded.
        static let root = "listDetail.root"
        /// UT2: the status marker of an item. ItemRow combines its children into one accessibility
        /// element and sets this identifier on that element only while the marker is shown. Must NOT
        /// exist for a viewer (canSeeGiftActivity false); ItemStatusIdentifierUITests proves it surfaces
        /// when gift activity is visible, so the absence assertion is not vacuous.
        static let itemStatus = "listDetail.itemStatus"
        /// NEW (UT2): the Progress card with the item and purchased counts (ListDetailView.statsCard).
        /// Must NOT exist for a viewer.
        static let purchaseCount = "listDetail.purchaseCount"
    }
}
