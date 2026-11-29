//
//  E2EAPI.swift
//  ChristmasTrackerUITests
//
//  UT2: the minimum HTTP the E2E lane needs (login, register, list the lists). No API model types:
//  only the few fields needed are read with untyped JSON access. Never prints or attaches passwords,
//  tokens or emails, and no error message contains them.
//

import Foundation

/// A logged-in test session. The token is never printed.
struct E2ESession: Sendable {
    let accessToken: String
}

/// Failures from the E2E helper. `serverCode` is only the numeric `error.code` from the documented error
/// envelope (Docs/client-guide.md section 4); message text, bodies, codes, passwords, tokens and emails
/// are never included. `description` is also provided because XCTest prints thrown errors with
/// `String(describing:)`, which ignores `LocalizedError`.
enum E2EAPIError: Error, LocalizedError, CustomStringConvertible, Sendable {
    case rateLimited(endpoint: String)
    case unexpectedStatus(endpoint: String, status: Int, serverCode: Int?)
    case malformedResponse(endpoint: String)

    var description: String { errorDescription ?? "E2E helper error" }

    var errorDescription: String? {
        switch self {
        case .rateLimited(let endpoint):
            return "E2E request to \(endpoint) was rate limited (429); the E2E instance should have high limits"
        case .malformedResponse(let endpoint):
            return "E2E response from \(endpoint) did not have the expected fields"
        case .unexpectedStatus(let endpoint, let status, let serverCode):
            return Self.describe(endpoint: endpoint, status: status, serverCode: serverCode)
        }
    }

    static func describe(endpoint: String, status: Int, serverCode: Int?) -> String {
        let codeNote = serverCode.map { " [server error code \($0)]" } ?? ""
        switch (endpoint, status) {
        case ("auth/register", 403):
            return "auth/register was refused (403, registration code invalid)\(codeNote): check E2E_REGISTRATION_CODE is the REGISTRATION_CODE of the E2E instance (not the dev instance code)"
        case ("auth/register", 400):
            return "auth/register rejected the request (400, validation)\(codeNote): the throwaway user or password was refused"
        case ("auth/register", 409):
            return "auth/register rejected the request (409, email already registered)\(codeNote): the throwaway email is already in use"
        case ("auth/login", 401):
            return "login failed (401): credentials rejected\(codeNote)"
        case ("auth/login", 403):
            return "login refused (403)\(codeNote): the account is disabled or refused (see Docs/error-codes.md 1008 ACCOUNT_DISABLED)"
        case (_, 426):
            return "\(endpoint) failed (426, client update required)\(codeNote): the X-Build/X-App-Version headers are below the server minimum"
        default:
            return "unexpected status \(status) from \(endpoint)\(codeNote)"
        }
    }
}

struct E2EAPI: Sendable {
    let baseURL: URL

    private static let apiPrefix = "tracker/v2"

    func login(email: String, password: String) async throws -> E2ESession {
        let data = try await send(
            path: "auth/login", method: "POST", token: nil,
            body: ["email": email, "password": password]
        )
        return E2ESession(accessToken: try Self.accessToken(in: data, endpoint: "auth/login"))
    }

    func register(
        email: String, password: String, firstName: String, lastName: String, registrationCode: String
    ) async throws -> E2ESession {
        let data = try await send(
            path: "auth/register", method: "POST", token: nil,
            body: [
                "email": email, "password": password, "firstName": firstName,
                "lastName": lastName, "registrationCode": registrationCode
            ]
        )
        return E2ESession(accessToken: try Self.accessToken(in: data, endpoint: "auth/register"))
    }

    func lists(session: E2ESession) async throws -> [(id: String, name: String)] {
        let data = try await send(path: "lists", method: "GET", token: session.accessToken, body: nil)
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let items = root["data"] as? [[String: Any]] else {
            throw E2EAPIError.malformedResponse(endpoint: "lists")
        }
        return items.compactMap { item in
            guard let id = item["id"] as? String, let name = item["name"] as? String else { return nil }
            return (id: id, name: name)
        }
    }

    // MARK: - Private

    private static func accessToken(in data: Data, endpoint: String) throws -> String {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let payload = root["data"] as? [String: Any],
              let token = payload["accessToken"] as? String, !token.isEmpty else {
            throw E2EAPIError.malformedResponse(endpoint: endpoint)
        }
        return token
    }

    private func send(path: String, method: String, token: String?, body: [String: String]?) async throws -> Data {
        let url = baseURL.appendingPathComponent("\(Self.apiPrefix)/\(path)")
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.timeoutInterval = 15
        request.httpShouldHandleCookies = false
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("ios", forHTTPHeaderField: "X-Platform")
        request.setValue("ios", forHTTPHeaderField: "X-Client-Platform")
        request.setValue("500", forHTTPHeaderField: "X-Build")
        request.setValue("5.0", forHTTPHeaderField: "X-App-Version")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body { request.httpBody = try JSONSerialization.data(withJSONObject: body) }

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw E2EAPIError.malformedResponse(endpoint: path)
        }
        if http.statusCode == 429 { throw E2EAPIError.rateLimited(endpoint: path) }
        guard (200..<300).contains(http.statusCode) else {
            throw E2EAPIError.unexpectedStatus(
                endpoint: path, status: http.statusCode, serverCode: Self.serverErrorCode(in: data)
            )
        }
        return data
    }

    /// Only the numeric `error.code`; never the message, details or any other body text.
    private static func serverErrorCode(in data: Data) -> Int? {
        guard let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let error = root["error"] as? [String: Any] else { return nil }
        return error["code"] as? Int
    }
}
