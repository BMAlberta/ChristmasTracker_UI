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

    func signIn(email: String, password: String) {
        emailField.tap()
        emailField.typeText(email)
        passwordField.tap()
        passwordField.typeText(password)
        signInButton.tap()
    }
}
