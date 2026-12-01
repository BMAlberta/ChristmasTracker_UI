//
//  DashboardNonBreakingTests.swift
//  ChristmasTrackerTests
//
//  DSH1b-S2 (spec 12, decision 7): a money pair ("$X of $Y", "$X left", "over $X", "Over by $X") must not
//  break across lines. The strings that are DRAWN hold U+00A0 inside the pair; the strings that are READ
//  (VoiceOver labels and values) and the plain fields keep ordinary spaces, so the spoken output and the
//  existing text contracts do not change. All names and amounts are fake.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Dashboard non-breaking pairs Tests")
struct DashboardNonBreakingTests {

    typealias F = DashboardFixtures

    private static let nb = "\u{00A0}"
    private let shop = [F.buyable("b1")]

    private func sentence(_ lists: [GiftList], _ stats: StatsYear?) -> DashboardSentence {
        DashboardSentence.make(lists: lists, stats: stats, currencyCode: F.usd, locale: F.enUS)
    }

    /// An ordinary space between an amount and one of the pair words, in either order, is a break point.
    private func brokenPairs(in text: String) -> [String] {
        let patterns = [
            #"\$[\d,]+\.\d{2} (of|left|over)\b"#,
            #"\b(of|over|by) \$[\d,]+\.\d{2}"#,
            #"\d+ of \d+"#
        ]
        var found: [String] = []
        for pattern in patterns {
            let regex = try? NSRegularExpression(pattern: pattern)
            let range = NSRange(text.startIndex..., in: text)
            for match in regex?.matches(in: text, range: range) ?? [] {
                if let swiftRange = Range(match.range, in: text) { found.append(String(text[swiftRange])) }
            }
        }
        return found
    }

    // MARK: - Helper

    @Test("joined glues the parts with U+00A0; spoken turns U+00A0 and U+202F back into spaces")
    func helper() {
        #expect(NonBreakingText.joined("$5.00", "of", "$9.00") == "$5.00\u{00A0}of\u{00A0}$9.00")
        #expect(NonBreakingText.spoken("a\u{00A0}b\u{202F}c d") == "a b c d")
        #expect(NonBreakingText.joined("solo") == "solo")
    }

    // MARK: - Sentence

    @Test("rule 7: the displayed headline and supporting line keep $X left and $S of $T together")
    func rule7Display() {
        let result = sentence(shop, F.stats(total: "1000.00", spent: "250.25"))
        #expect(result.displayHeadline == "$749.75\u{00A0}left in your budget")
        #expect(result.displaySupporting == "You've spent $250.25\u{00A0}of\u{00A0}$1,000.00.")
        #expect(brokenPairs(in: result.displayHeadline).isEmpty)
        #expect(brokenPairs(in: result.displaySupporting).isEmpty)
    }

    @Test("rule 6: the displayed supporting line keeps $X left together")
    func rule6Display() {
        let result = sentence(shop, F.stats(total: "1000.00", spent: "925.00"))
        #expect(result.displaySupporting == "$75.00\u{00A0}left.")
    }

    @Test("rule 4 and 4b: the displayed headline keeps $X over together")
    func rule4Display() {
        let people = [F.person("p-ana", "Ana", limit: "300.00", spent: "330.50")]
        let person = sentence(shop, F.stats(total: "1000.00", spent: "330.50", people: people))
        #expect(person.displayHeadline == "You're $30.50\u{00A0}over budget for Ana")
        #expect(brokenPairs(in: person.displayHeadline).isEmpty)
        let total = sentence(shop, F.stats(total: "1000.00", spent: "1050.00"))
        #expect(total.displayHeadline == "You're $50.00\u{00A0}over your budget")
        #expect(total.displaySupporting == "You've spent $1,050.00\u{00A0}of\u{00A0}$1,000.00.")
    }

    @Test("the plain headline and supporting line (read aloud, and the existing contract) have no U+00A0")
    func sentencePlainHasNoNonBreakingSpace() {
        let people = [F.person("p-ana", "Ana", limit: "300.00", spent: "330.50")]
        let cases = [
            F.stats(total: "1000.00", spent: "250.25"),
            F.stats(total: "1000.00", spent: "925.00"),
            F.stats(total: "1000.00", spent: "1050.00"),
            F.stats(total: "1000.00", spent: "330.50", people: people)
        ]
        for stats in cases {
            let result = sentence(shop, stats)
            #expect(!result.headline.contains(Self.nb), "\(result.headline)")
            #expect(!result.supporting.contains(Self.nb), "\(result.supporting)")
            #expect(NonBreakingText.spoken(result.displayHeadline) == result.headline)
            #expect(NonBreakingText.spoken(result.displaySupporting) == result.supporting)
        }
    }

    @Test("a sentence with no pair has the same display and plain words")
    func plainSentenceUnchanged() {
        let result = sentence([], nil)
        #expect(result.displayHeadline == result.headline)
        #expect(result.displaySupporting == result.supporting)
    }

    // MARK: - Stat cells

    @Test("budget cell: 'of $T' and 'over $T' sub lines are glued on screen and plain for VoiceOver")
    func cellSubLines() {
        let under = DashboardStatCells.make(stats: F.stats(total: "1000.00", spent: "250.25"), currencyCode: F.usd, locale: F.enUS)
        #expect(under.budget.displaySubLine == "of\u{00A0}$1,000.00")
        #expect(under.budget.subLine == "of $1,000.00")
        let over = DashboardStatCells.make(stats: F.stats(total: "1000.00", spent: "1160.00"), currencyCode: F.usd, locale: F.enUS)
        #expect(over.budget.displaySubLine == "over\u{00A0}$1,000.00")
        #expect(over.budget.subLine == "over $1,000.00")
        for cell in [under.budget, over.budget, under.bought, under.spent] {
            #expect(!cell.accessibilityLabel.contains(Self.nb), "\(cell.accessibilityLabel)")
        }
        #expect(over.budget.accessibilityLabel == "Budget, -$160.00, over $1,000.00, Over budget")
    }

    // MARK: - Tag

    @Test("Over by $X: displayed with U+00A0 inside, read and compared with ordinary spaces")
    func overByTag() {
        let tag = TagState.overBy(30, currencyCode: "USD", locale: F.enUS)
        #expect(tag.displayText == "Over\u{00A0}by\u{00A0}$30.00")
        #expect(tag.text == "Over by $30.00")
        #expect(tag.accessibilityLabel == "Over by $30.00")
        #expect(brokenPairs(in: tag.displayText).isEmpty)
    }

    @Test("a tag without a pair displays its own words")
    func plainTag() {
        #expect(TagState.nearLimit.displayText == "Near limit")
        #expect(TagState.viewer.displayText == "Viewer")
    }

    // MARK: - Meta line (Compact and Rows)

    @Test("meta line: 'n of m bought' and '$S of $L' keep their pairs together")
    func metaLine() throws {
        let people = [F.person("p-ana", "Ana", limit: "300.00", spent: "79.99")]
        let content = DashboardContent.make(
            lists: [F.buyable("l-ana", person: "p-ana", name: "Ana", title: "Ana's Wishes", items: 5, bought: 2)],
            stats: F.stats(items: 2, total: "1000.00", spent: "79.99", people: people),
            statsYear: F.year, currencyCode: "USD", locale: F.enUS
        )
        let entry = try #require(content.sections.flatMap(\.entries).first { $0.id == "l-ana" })
        let line = DashboardEntryMeta.line(for: entry, currencyCode: "USD", locale: F.enUS)
        #expect(line == "2\u{00A0}of\u{00A0}5 bought \u{00B7} $79.99\u{00A0}of\u{00A0}$300.00")
        #expect(brokenPairs(in: line).isEmpty, "\(line)")
        // Spoken, the line reads as before.
        #expect(NonBreakingText.spoken(line) == "2 of 5 bought \u{00B7} $79.99 of $300.00")
    }

    @Test("meta line with a count and no limit: the count pair is glued")
    func metaLineNoLimit() throws {
        let content = DashboardContent.make(
            lists: [F.buyable("l-bob", person: "p-bob", name: "Bob", items: 6, bought: 1)],
            stats: F.stats(items: 1, total: nil, spent: "10.00"), statsYear: F.year, currencyCode: "USD", locale: F.enUS
        )
        let entry = try #require(content.sections.flatMap(\.entries).first { $0.id == "l-bob" })
        #expect(DashboardEntryMeta.line(for: entry, currencyCode: "USD", locale: F.enUS) == "1\u{00A0}of\u{00A0}6 bought")
    }

    // MARK: - Detailed card words

    @Test("Detailed card sub lines and the progress words keep their pairs together")
    func detailedWords() {
        #expect(DashboardCardWords.ofSubLine("$300.00") == "of\u{00A0}$300.00")
        #expect(DashboardCardWords.ofSubLine("5") == "of\u{00A0}5")
        #expect(DashboardCardWords.progress(bought: 2, total: 5) == "2\u{00A0}of\u{00A0}5")
        #expect(DashboardCardWords.legend("Bought", count: 3) == "Bought\u{00A0}3")
        #expect(DashboardCardWords.legend("Open", count: 2) == "Open\u{00A0}2")
    }

    // MARK: - VoiceOver

    @Test("the card's spoken value has ordinary spaces and reads as before")
    func spokenValueUnchanged() throws {
        let people = [F.person("p-ana", "Ana", limit: "300.00", spent: "79.99")]
        let content = DashboardContent.make(
            lists: [F.buyable("l-ana", person: "p-ana", name: "Ana", title: "Ana's Wishes", items: 5, bought: 2)],
            stats: F.stats(items: 2, total: "1000.00", spent: "79.99", people: people),
            statsYear: F.year, currencyCode: "USD", locale: F.enUS
        )
        let entry = try #require(content.sections.flatMap(\.entries).first { $0.id == "l-ana" })
        let value = try #require(DashboardEntryAccessibility.value(for: entry, currencyCode: "USD", locale: F.enUS))
        #expect(value == "2 of 5 bought, spent $79.99 of $300.00")
        #expect(!value.contains(Self.nb))
        #expect(DashboardEntryAccessibility.hint(for: entry) == "Opens the list")
    }
}
