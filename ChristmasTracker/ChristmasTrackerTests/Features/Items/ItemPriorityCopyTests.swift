//
//  ItemPriorityCopyTests.swift
//  ChristmasTrackerTests
//

import Foundation
import Testing
@testable import ChristmasTracker

/// FRM1-5: the 1 to 10 stepper and its help text were replaced by the three-way control of spec 04 section 5.4
/// (`PriorityBand`). What these tests pinned moved with it: the band words and edges, the number beside the word, the
/// spoken value and the note now live in `PriorityBand` and are asserted here against the same `ListItemPriority` map.
struct ItemPriorityCopyTests {
    @Test func noteStatesTheBandsAndNoLongerClaimsALowOneIsHighest() {
        #expect(PriorityBand.note == "High is 1 to 3, Medium 4 to 6, Low 7 to 10.")
        #expect(!PriorityBand.note.contains("1 = Low"))
    }

    @Test(arguments: [
        (1, "High"), (3, "High"), (4, "Medium"), (5, "Medium"), (6, "Medium"), (7, "Low"), (10, "Low")
    ])
    func wordsFollowTheBands(priority: Int, word: String) {
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(PriorityBand.lineText(for: priority) == "\(word) (\(priority))")
        #expect(PriorityBand.accessibilityValue(for: priority) == "\(word) priority, \(priority)")
    }

    @Test func exactStrings() {
        #expect(ItemPriorityCopy.detailText(2) == "High (2)")
        #expect(ItemPriorityCopy.detailText(9) == "Low (9)")
        #expect(PriorityBand.lineText(for: 5) == "Medium (5)")
        #expect(PriorityBand.accessibilityValue(for: 5) == "Medium priority, 5")
    }

    @Test(arguments: [(0, "High"), (-1, "High"), (11, "Low")])
    func outOfRangeClampsInEveryFunction(priority: Int, word: String) {
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(PriorityBand.lineText(for: priority) == "\(word) (\(priority))")
        #expect(PriorityBand.accessibilityValue(for: priority) == "\(word) priority, \(priority)")
    }

    @Test(arguments: Array(1...10))
    func everyValueOneThroughTen(priority: Int) {
        let word = ListItemPriority(apiValue: priority).word
        #expect(PriorityBand.lineText(for: priority) == "\(word) (\(priority))")
        #expect(ItemPriorityCopy.detailText(priority) == "\(word) (\(priority))")
        #expect(PriorityBand.accessibilityValue(for: priority) == "\(word) priority, \(priority)")
    }

    /// Drift pin: the band edges come from `ListItemPriority`, so changing the map fails this.
    @Test func noteBandsMatchTheMap() {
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
        let wording = edges.map { "\($0.word) \(($0.word == "High") ? "is " : "")\($0.first) to \($0.last)" }
        // "High is 1 to 3", "Medium 4 to 6", "Low 7 to 10" (the note lists the word first, then its range)
        let expected = [wording[0], "Medium 4 to 6", "Low 7 to 10"]
        for (index, piece) in expected.enumerated() {
            #expect(PriorityBand.note.contains(piece), "note lacks \"\(piece)\" (band \(index))")
        }
        #expect(edges[1].first == 4 && edges[1].last == 6 && edges[2].first == 7 && edges[2].last == 10)
    }

    // MARK: Source pins

    private func source(_ relative: String, file: String = #filePath) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
        let url = try #require(tree.all.first { tree.relativePath($0) == relative }, "missing \(relative)")
        return ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
    }

    /// Relocated from the old stepper pin: the control keeps the 1 to 10 scale through `PriorityBand` and uses its
    /// copy (line, spoken value, note) instead of the removed stepper label and help text.
    @Test func formControlUsesTheBandCopy() throws {
        let code = try source("Features/Items/Components/ItemPriorityControl.swift")
        #expect(code.contains("PriorityBand.lineText(for: priority)"))
        #expect(code.contains(".accessibilityValue(PriorityBand.accessibilityValue(for: priority))"))
        #expect(code.contains("Text(PriorityBand.note)"))
        // Spoken once: the control carries the one phrase, the visible line is hidden from accessibility.
        #expect(code.components(separatedBy: ".accessibilityValue(PriorityBand.").count == 2)
        #expect(code.contains(".accessibilityHidden(true)"))
        #expect(code.contains("item.priority.value"))
        #expect(!code.contains("Stepper"))
        #expect(!code.contains("1 = Low"))
        let fields = try source("Features/Items/Components/ItemFormFields.swift")
        #expect(fields.contains("ItemPriorityControl("))
    }

    /// Relocated from `@State private var priority = 5` in AddItemView: the default priority now lives in the form state.
    @Test func addFormDefaultPriorityIsFive() throws {
        let code = try source("Features/Items/ViewState/AddItemFormState.swift")
        #expect(code.contains("static let defaultPriority = 5"))
        #expect(code.contains("priority = AddItemFormState.defaultPriority"))
    }
}
