//
//  UITestSigningInView.swift
//  ChristmasTracker
//
//  UIT-SP-1: the root shown INSTEAD of the login form when the UI tests launch with -uiTestSignedIn
//  (non-production only: `UITestLaunchOptions.parse` returns `.none` in production). It signs in once as
//  the mock user through the existing AuthenticationService, without the credential form, so iOS never
//  offers its "Save Password?" sheet.
//
//  Session restore: AuthenticationService starts with isAuthenticated == false and keeps its tokens in
//  memory only (init restores nothing), so a relaunch without -uiTestResetState always starts signed out
//  and reaches this view; there is no kept session to race with. The guard on isAuthenticated still
//  makes the task a no-op if the user is already signed in when it runs.
//
//  The credentials are the mock-lane fixture user (the same the tests type into the form, so fixtures
//  see user id "mock-test"). They are never logged.
//

import SwiftUI

struct UITestSigningInView: View {
    static let accessibilityIdentifier = "uiTest.signingIn"

    @Environment(\.authenticationService) private var authService

    var body: some View {
        Color.backgroundPrimaryColor
            .ignoresSafeArea()
            .overlay { ProgressView() }
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier(Self.accessibilityIdentifier)
            .task {
                guard !authService.isAuthenticated else { return }
                await authService.login(email: "test@example.com", password: "Password123!")
            }
    }
}
