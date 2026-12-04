//
//  ListDetailActionsSourceScanTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-2: ListDetailActions.swift must never mention `myRole` in code. The source root is
//  found from #filePath, so the test needs the checkout on disk (scripts/test.sh has it).
//

import Testing
import Foundation
@testable import ChristmasTracker

@Suite("List detail actions source scan Tests")
struct ListDetailActionsSourceScanTests {

    private func makeSUT(file: String = #filePath) throws -> URL {
        var directory = URL(fileURLWithPath: file).standardizedFileURL.deletingLastPathComponent()
        while directory.pathComponents.count > 1 {
            if directory.lastPathComponent == "ChristmasTrackerTests" {
                return directory.deletingLastPathComponent()
                    .appendingPathComponent("ChristmasTracker/Features/Lists/ViewState/ListDetailActions.swift")
            }
            directory = directory.deletingLastPathComponent()
        }
        throw ScanError.rootNotFound
    }

    private enum ScanError: Error { case rootNotFound }

    /// Drops line comments and block comments so a comment that explains the rule does not fail it.
    private func codeOnly(_ source: String) -> String {
        var result = ""
        var index = source.startIndex
        var depth = 0
        while index < source.endIndex {
            let next = source.index(after: index)
            let pair = next < source.endIndex ? String(source[index...next]) : ""
            if pair == "/*" {
                depth += 1
                index = source.index(after: next)
            } else if pair == "*/" && depth > 0 {
                depth -= 1
                index = source.index(after: next)
            } else if depth > 0 {
                index = next
            } else if pair == "//" {
                while index < source.endIndex && source[index] != "\n" { index = source.index(after: index) }
            } else {
                result.append(source[index])
                index = next
            }
        }
        return result
    }

    @Test("ListDetailActions.swift exists and never contains myRole in code")
    func neverMentionsMyRole() throws {
        let url = try makeSUT()
        let text = try #require(try? String(contentsOf: url, encoding: .utf8),
                                "ListDetailActions.swift must exist at \(url.path)")
        let code = codeOnly(text)
        #expect(!code.isEmpty)
        #expect(!code.contains("myRole"), "ListDetailActions.swift must not read or mention myRole")
    }

    @Test("The raw file text does not contain myRole at all, comments included")
    func rawTextHasNoMyRole() throws {
        let url = try makeSUT()
        let text = try #require(try? String(contentsOf: url, encoding: .utf8),
                                "ListDetailActions.swift must exist at \(url.path)")
        #expect(!text.contains("myRole"))
    }
}
