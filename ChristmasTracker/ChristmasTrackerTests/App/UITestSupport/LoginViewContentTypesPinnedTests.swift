//
//  LoginViewContentTypesPinnedTests.swift
//  ChristmasTrackerTests
//
//  Guards that the -uiTestSignedIn fix never touches the production login form: LoginView.swift
//  keeps its AutoFill content types and knows nothing about UI test launch options.
//  Needs the checkout on disk (scripts/test.sh has it).
//

import Foundation
import Testing

@Suite("Login view content types pinned Tests")
struct LoginViewContentTypesPinnedTests {

    private let path = "Features/Authentication/Views/LoginView.swift"

    private func loginSource(file: String = #filePath) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        return try #require(tree.source(path), "LoginView.swift is missing")
    }

    private func count(of needle: String, in text: String) -> Int {
        text.components(separatedBy: needle).count - 1
    }

    @Test("the login form keeps one email and two password content types")
    func contentTypesUnchanged() throws {
        let source = try loginSource()
        #expect(count(of: ".textContentType(.emailAddress)", in: source) == 1)
        #expect(count(of: ".textContentType(.password)", in: source) == 2)
    }

    @Test("the login form has no UI test hooks")
    func noUITestHooks() throws {
        let source = try loginSource()
        #expect(!source.contains("uiTest"))
        #expect(!source.contains("UITestLaunchOptions"))
    }
}
