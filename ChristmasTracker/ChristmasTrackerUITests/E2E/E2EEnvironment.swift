//
//  E2EEnvironment.swift
//  ChristmasTrackerUITests
//
//  UT2: where the E2E instance is and how to reach it. Read from the process environment:
//  E2E_BASE_URL (default http://localhost:3011) and E2E_REGISTRATION_CODE (never in the repo).
//

import Foundation
import XCTest

struct E2EEnvironment: Sendable, Equatable {

    static let baseURLVariable = "E2E_BASE_URL"
    static let registrationCodeVariable = "E2E_REGISTRATION_CODE"
    static let defaultBaseURL = "http://localhost:3011"

    let baseURL: URL
    let registrationCode: String

    /// The environment for tests that register users. Nil when the registration code is missing or empty.
    static func load(environment: [String: String]) -> E2EEnvironment? {
        guard let code = environment[registrationCodeVariable], !code.isEmpty else { return nil }
        return E2EEnvironment(baseURL: baseURL(environment: environment), registrationCode: code)
    }

    /// The instance URL: E2E_BASE_URL when set and usable, else the default.
    static func baseURL(environment: [String: String]) -> URL {
        if let raw = environment[baseURLVariable], !raw.isEmpty, let url = URL(string: raw) { return url }
        return URL(string: defaultBaseURL) ?? URL(fileURLWithPath: "/")
    }

    /// True when `GET <baseURL>/livez` answers 2xx within a short timeout.
    static func isReachable(baseURL: URL, timeout: TimeInterval = 3) async -> Bool {
        var request = URLRequest(url: baseURL.appendingPathComponent("livez"))
        request.timeoutInterval = timeout
        guard let (_, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse else { return false }
        return (200..<300).contains(http.statusCode)
    }

    /// Entry point for tests that only log in as seeded personas: needs the instance, not the code.
    /// Skips (never fails) when the instance is unreachable. Returns the base URL.
    static func skipUnlessReachable(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) async throws -> URL {
        let url = baseURL(environment: environment)
        guard await isReachable(baseURL: url) else {
            throw XCTSkip("E2E instance not reachable at \(url.absoluteString) (GET /livez failed); set \(baseURLVariable) or start it")
        }
        return url
    }

    /// Entry point for tests that register users: needs the instance AND the registration code.
    /// Skips when the code is missing (message names the variable) or the instance is unreachable.
    static func skipUnlessRegistrable(
        environment: [String: String] = ProcessInfo.processInfo.environment
    ) async throws -> E2EEnvironment {
        guard let loaded = load(environment: environment) else {
            throw XCTSkip("\(registrationCodeVariable) is not set; skipping the E2E test that registers a user")
        }
        guard await isReachable(baseURL: loaded.baseURL) else {
            throw XCTSkip("E2E instance not reachable at \(loaded.baseURL.absoluteString) (GET /livez failed)")
        }
        return loaded
    }
}
