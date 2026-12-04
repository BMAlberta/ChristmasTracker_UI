//
//  LoginScreen.swift
//  ChristmasTrackerUITests
//
//  UT1b: page helper for the sign-in screen. Elements are found only by accessibility identifier.
//

import XCTest

@MainActor
struct LoginScreen {
    let app: XCUIApplication

    var emailField: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Login.emailField] }
    var passwordField: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Login.passwordField] }
    var signInButton: XCUIElement { app.descendants(matching: .any)[UITestIdentifiers.Login.signInButton] }

    @discardableResult
    func waitUntilVisible(timeout: TimeInterval = 10) -> Bool {
        emailField.waitForExistence(timeout: timeout)
    }

    /// Waits until the login fields no longer exist (event-based, no sleeps).
    @discardableResult
    func waitUntilGone(timeout: TimeInterval = 15) -> Bool {
        let gone = NSPredicate(format: "exists == false")
        let expectations = [emailField, passwordField, signInButton].map {
            XCTNSPredicateExpectation(predicate: gone, object: $0)
        }
        return XCTWaiter().wait(for: expectations, timeout: timeout) == .completed
    }

    /// Signs in through the real form. A successful sign-in makes iOS show its "Save Password?" sheet
    /// (UIT-SP-1: measured on every sign-in, 2.7 s to 4.6 s after the tap, later than the dashboard), which swallows
    /// taps; so by default this waits for it, dismisses it and returns only when it is gone. Pass
    /// `expectsSavePasswordSheet: false` for a sign-in that is expected to fail (no sheet).
    func signIn(email: String, password: String, expectsSavePasswordSheet: Bool = true) {
        emailField.tap()
        emailField.typeText(email)
        passwordField.tap()
        passwordField.typeText(password)
        signInButton.tap()
        if expectsSavePasswordSheet { dismissSavePasswordSheet() }
    }

    /// Event-based (no sleeps, no interruption monitor, no blind tap): waits up to `timeout` for the sheet's
    /// "Not Now" button (a system button, found by its label), taps it, then waits until it no longer exists.
    /// If the sheet never appears the sign-in simply continues: a real sign-in without the sheet is not a failure.
    private func dismissSavePasswordSheet(timeout: TimeInterval = 20) {
        let notNow = app.buttons["Not Now"]
        guard notNow.waitForExistence(timeout: timeout) else { return }
        notNow.tap()
        let gone = XCTNSPredicateExpectation(predicate: NSPredicate(format: "exists == false"), object: notNow)
        _ = XCTWaiter().wait(for: [gone], timeout: timeout)
    }
}
