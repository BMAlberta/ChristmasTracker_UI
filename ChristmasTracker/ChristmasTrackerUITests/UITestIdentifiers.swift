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
