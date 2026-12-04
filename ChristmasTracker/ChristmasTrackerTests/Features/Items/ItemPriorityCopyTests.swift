//
//  ItemPriorityCopyTests.swift
//  ChristmasTrackerTests
//

import Foundation
import Testing
@testable import ChristmasTracker

struct ItemPriorityCopyTests {
    @Test func helpTextStatesOneIsHighest() {
        #expect(ItemPriorityCopy.helpText
            == "1 is the highest priority and 10 the lowest. 1 to 3 is High, 4 to 6 Medium, 7 to 10 Low.")
        #expect(!ItemPriorityCopy.helpText.contains("1 = Low"))
    }

    @Test(arguments: [
        (1, "High"), (3, "High"), (4, "Medium"), (5, "Medium"), (6, "Medium"), (7, "Low"), (10, "Low")
    ])
    func wordsFollowTheBands(priority: Int, word: String) {
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(ItemPriorityCopy.stepperLabel(priority) == "Priority: \(priority) (\(word))")
        #expect(ItemPriorityCopy.accessibilityValue(priority).contains(word))
    }

    @Test func exactStrings() {
        #expect(ItemPriorityCopy.detailText(2) == "High (2)")
        #expect(ItemPriorityCopy.detailText(9) == "Low (9)")
        #expect(ItemPriorityCopy.stepperLabel(5) == "Priority: 5 (Medium)")
        #expect(ItemPriorityCopy.accessibilityValue(5) == "5, Medium priority")
    }

    @Test(arguments: [(0, "High"), (-1, "High"), (11, "Low")])
    func outOfRangeClampsInEveryFunction(priority: Int, word: String) {
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(ItemPriorityCopy.stepperLabel(priority) == "Priority: \(priority) (\(word))")
        #expect(ItemPriorityCopy.accessibilityValue(priority) == "\(priority), \(word) priority")
    }

    @Test(arguments: Array(1...10))
    func everyValueOneThroughTen(priority: Int) {
        let word = ListItemPriority(apiValue: priority).word
        #expect(ItemPriorityCopy.stepperLabel(priority) == "Priority: \(priority) (\(word))")
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(ItemPriorityCopy.accessibilityValue(priority) == "\(priority), \(word) priority")
    }

    /// Drift pin: the band edges come from `ListItemPriority`, so changing the map fails this.
    @Test func helpTextBandsMatchTheMap() {
        var edges: [(word: String, first: Int, last: Int)] = []
        for value in 1...10 {
            let word = ListItemPriority(apiValue: value).word
            if let index = edges.indices.last, edges[index].word == word {
                edges[index].last = value
            } else {
                edges.append((word, value, value))
            }
        }
        #expect(edges.map(\.word) == ["High", "Medium", "Low"])
        let wording = edges.map { "\($0.first) to \($0.last) \(($0.word == "High") ? "is " : "")\($0.word)" }
        for (index, piece) in wording.enumerated() {
            #expect(ItemPriorityCopy.helpText.contains(piece), "help text lacks \"\(piece)\" (band \(index))")
        }
        #expect(ItemPriorityCopy.helpText.contains("\(edges[0].first) is the highest"))
        #expect(ItemPriorityCopy.helpText.contains("\(edges[2].last) the lowest"))
    }

    // MARK: Source pins

    private func source(_ relative: String, file: String = #filePath) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        let url = try #require(tree.all.first { tree.relativePath($0) == relative }, "missing \(relative)")
        return ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
    }

    @Test func formStepperUsesTheCopyAndKeepsItsRange() throws {
        let code = try source("Features/Items/Components/ItemFormFields.swift")
        #expect(code.contains("Stepper(ItemPriorityCopy.stepperLabel(priority), value: $priority, in: 1...10)"))
        #expect(code.contains(".accessibilityValue(ItemPriorityCopy.accessibilityValue(priority))"))
        #expect(code.contains("Text(ItemPriorityCopy.helpText)"))
        #expect(!code.contains("1 = Low"))
    }

    @Test func addFormDefaultPriorityIsFive() throws {
        let code = try source("Features/Items/Views/AddItemView.swift")
        #expect(code.contains("@State private var priority = 5"))
    }
}
