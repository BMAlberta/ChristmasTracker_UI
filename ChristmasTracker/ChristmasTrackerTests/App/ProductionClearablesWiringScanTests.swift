//
//  ProductionClearablesWiringScanTests.swift
//  ChristmasTrackerTests
//
//  DSH1-S3 (composition guard W1 from Gate 2): a text scan that `ChristmasTrackerApp.swift` passes the
//  hue assigner to `makeProductionClearables`, so a sign-out clears the persisted person hues. Comment
//  lines are ignored. The source root is found from #filePath. Expected to pass already.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Production clearables wiring scan Tests")
struct ProductionClearablesWiringScanTests {

    private func makeSUT(file: String = #filePath) throws -> String {
        var directory = URL(fileURLWithPath: file).standardizedFileURL.deletingLastPathComponent()
        while directory.pathComponents.count > 1, directory.lastPathComponent != "ChristmasTrackerTests" {
            directory = directory.deletingLastPathComponent()
        }
        let appFile = directory.deletingLastPathComponent()
            .appendingPathComponent("ChristmasTracker/ChristmasTrackerApp.swift")
        return try String(contentsOf: appFile, encoding: .utf8)
    }

    /// The text of the `makeProductionClearables(` call: from that line to the line holding only `)`.
    private func clearablesCall(in source: String) -> String {
        var collected: [String] = []
        var inCall = false
        for line in source.components(separatedBy: "\n") {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.hasPrefix("//") { continue }
            if !inCall, trimmed.contains("makeProductionClearables(") { inCall = true }
            if inCall {
                if trimmed == ")" { break }
                collected.append(line)
            }
        }
        return collected.joined(separator: "\n")
    }

    @Test("the makeProductionClearables call passes personHueAssigner: personHueAssigner")
    func hueAssignerIsPassed() throws {
        let call = clearablesCall(in: try makeSUT())
        #expect(call.contains("makeProductionClearables("), "The makeProductionClearables call was not found")
        #expect(call.contains("personHueAssigner: personHueAssigner"))
    }
}
