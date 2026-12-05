//
//  ListDetailMetaSeparatorTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-4 (B7, spec 02 section 15 item 5): a wrapped meta line never begins with "·". The drawn string holds a
//  non-breaking space BEFORE each "·", so the separator stays with the item before it. The plain and spoken
//  strings keep ordinary spaces (no U+00A0 reaches VoiceOver or a test identifier).
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail meta separator Tests")
struct ListDetailMetaSeparatorTests {

    private typealias Fx = ListDetailScreenContentFixtures

    private let nb = "\u{00A0}"

    private func rowLayout(price: Decimal?, quantity: Int, priority: Int) throws -> ListDetailRowLayout {
        let item = ItemFixtures.item(price: price, quantity: quantity, priority: priority)
        let content = Fx.content(Fx.detail(caps: Fx.sighted), items: [item])
        let row = try #require(content.groups.flatMap(\.rows).first)
        let description = try #require(content.rowDescriptions[row.id])
        return ListDetailRowLayout(row: row, description: description, mode: .detailed)
    }

    @Test("The dot joiner puts a non-breaking space before each dot and an ordinary space after it")
    func joiner() {
        #expect(NonBreakingText.joinedWithDots(["A", "B", "C"]) == "A\(nb)· B\(nb)· C")
        #expect(NonBreakingText.joinedWithDots(["A"]) == "A")
        #expect(NonBreakingText.joinedWithDots([]) == "")
    }

    @Test("Spoken text turns the joiner back into ordinary spaces")
    func joinerSpoken() {
        #expect(NonBreakingText.spoken(NonBreakingText.joinedWithDots(["A", "B"])) == "A · B")
    }

    @Test("Header meta line: the drawn line has no ordinary space before a dot, the plain line is unchanged")
    func headerMetaLine() throws {
        let content = Fx.content(Fx.detail(caps: Fx.sighted, memberCount: 4))
        let display = content.metaLine.display
        #expect(display.contains("\(nb)·"))
        #expect(!display.contains(" ·"), "an ordinary space before a dot allows a line to start with the dot")
        #expect(NonBreakingText.spoken(display) == content.metaLine.plain)
        #expect(!content.metaLine.plain.contains(nb))
        #expect(content.metaLine.plain.contains(" · "))
    }

    @Test("Item row detail: the drawn text keeps the dot with the price, the plain text is unchanged")
    func rowDetailText() throws {
        let value = try rowLayout(price: 45, quantity: 2, priority: 2)
        #expect(value.detailText == "$45.00 · Qty 2")
        #expect(value.displayDetailText == "$45.00\(nb)· Qty 2")
        #expect(NonBreakingText.spoken(value.displayDetailText ?? "") == value.detailText)
        #expect(!(value.accessibilityLabel.contains(nb)))
    }

    @Test("Item row detail: a single part has nothing to join, and no detail stays nil")
    func rowDetailTextSingle() throws {
        let price = try rowLayout(price: 10, quantity: 1, priority: 5)
        #expect(price.displayDetailText == "$10.00")
        let none = try rowLayout(price: nil, quantity: 1, priority: 5)
        #expect(none.displayDetailText == nil)
    }

    @Test("The views draw the display strings")
    func viewsDrawDisplayStrings() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let parts = ItemSourceScan.codeOnly(try #require(tree.source("Features/Lists/Components/ListItemRowParts.swift")))
        #expect(parts.contains("displayDetailText"))
        #expect(!parts.contains("layout.detailText"))
    }
}
