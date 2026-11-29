//
//  E2EUser.swift
//  ChristmasTrackerUITests
//
//  UT2: a throwaway registered user for the write lane. Unique email per call at a reserved example
//  domain. The fixed password is a test value; none of these values is ever printed or attached.
//

import Foundation

struct E2EUser: Sendable {
    let email: String
    let password: String
    let firstName: String
    let lastName: String
    let session: E2ESession

    private static let testPassword = "Test123!@#"

    /// Registers a new user on the instance and returns the credentials plus the session.
    static func register(api: E2EAPI, registrationCode: String) async throws -> E2EUser {
        let suffix = String(UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(8)).lowercased()
        let email = "ut-\(suffix)@example.test"
        let firstName = "UT"
        let lastName = "Tester"
        let session = try await api.register(
            email: email, password: testPassword, firstName: firstName,
            lastName: lastName, registrationCode: registrationCode
        )
        return E2EUser(
            email: email, password: testPassword, firstName: firstName, lastName: lastName, session: session
        )
    }
}
