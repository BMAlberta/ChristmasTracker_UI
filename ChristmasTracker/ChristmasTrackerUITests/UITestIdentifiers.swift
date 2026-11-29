//
//  UITestIdentifiers.swift
//  ChristmasTrackerUITests
//
//  UT1b: the single declaration of every accessibility identifier the UI tests rely on. Convention:
//  `<screen>.<element>`, literal, never built from display text. The implementer adds exactly the
//  identifiers marked NEW to the production views; the others already exist.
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
        /// Existing in DashboardView: one per list row.
        static let listRow = "dashboard.listRow"
        /// Existing in DashboardView.
        static let newListButton = "dashboard.newListButton"
    }
}
