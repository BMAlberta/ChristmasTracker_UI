//
//  ListDetailRowDescriptionTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-6a: row meta line and accessibility label (spec 10), for every item state, and the
//  blind kinds never getting state words, counts or "Surprise".
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetailRowDescription")
struct ListDetailRowDescriptionTests {

    private typealias F = ListDetailScreenContentFixtures

    private func item(
        price: Decimal? = nil, quantity: Int = 1, priority: Int = 5, status: ItemStatus = .available,
        offList: Bool = false, quantityPurchased: Int? = nil, byMe: Int? = nil
    ) -> ListItem {
        ItemFixtures.item(
            name: "Fake Gift", price: price, quantity: quantity, priority: priority, status: status,
            offList: offList, quantityPurchased: quantityPurchased, quantityPurchasedByMe: byMe
        )
    }

    // MARK: Meta line

    @Test("Meta line has priority, price and quantity above one")
    func metaFull() throws {
        let d = try #require(F.description(of: item(price: 45, quantity: 2, priority: 1), caps: F.sighted))
        #expect(d.metaLine == "High · $45.00 · Qty 2")
    }

    @Test("Priority words by api value", arguments: [
        (1, "High"), (3, "High"), (4, "Medium"), (6, "Medium"), (7, "Low"), (10, "Low")
    ])
    func priorityWords(value: Int, word: String) throws {
        let d = try #require(F.description(of: item(priority: value), caps: F.sighted))
        #expect(d.metaLine == word)
    }

    @Test("Price is omitted when nil")
    func metaNoPrice() throws {
        let d = try #require(F.description(of: item(quantity: 3, priority: 5), caps: F.sighted))
        #expect(d.metaLine == "Medium · Qty 3")
    }

    @Test("Qty is omitted when the quantity is 1")
    func metaQtyOne() throws {
        let d = try #require(F.description(of: item(price: Decimal(string: "12.5"), quantity: 1, priority: 8), caps: F.sighted))
        #expect(d.metaLine == "Low · $12.50")
    }

    @Test("Meta line never holds state words")
    func metaNoState() throws {
        let states: [ItemStatus] = [.available, .partial, .purchased, .wrapped, .gifted]
        for status in states {
            let d = try #require(F.description(
                of: item(price: 10, status: status, quantityPurchased: 1), caps: F.sighted
            ))
            #expect(d.metaLine == "Medium · $10.00")
        }
    }

    // MARK: Accessibility label, sighted

    @Test("Available")
    func labelAvailable() throws {
        let d = try #require(F.description(of: item(price: 45, priority: 2), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. High priority. $45.00. Available.")
    }

    @Test("Label without a price skips the price sentence")
    func labelNoPrice() throws {
        let d = try #require(F.description(of: item(priority: 5), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. Available.")
    }

    @Test("Partial: n of m bought")
    func labelPartial() throws {
        let d = try #require(F.description(
            of: item(price: 20, quantity: 3, priority: 8, status: .partial, quantityPurchased: 1),
            caps: F.sighted
        ))
        #expect(d.accessibilityLabel == "Fake Gift. Low priority. $20.00. 1 of 3 bought.")
    }

    @Test("Purchased by the caller")
    func labelByYou() throws {
        let d = try #require(F.description(of: item(price: 45, status: .purchased, byMe: 1), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Bought by you.")
    }

    @Test("Purchased by someone else")
    func labelAlreadyBought() throws {
        let d = try #require(F.description(of: item(price: 45, status: .purchased), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Already bought.")
    }

    @Test("Wrapped")
    func labelWrapped() throws {
        let d = try #require(F.description(of: item(price: 45, status: .wrapped), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Wrapped.")
    }

    @Test("Gifted")
    func labelGifted() throws {
        let d = try #require(F.description(of: item(price: 45, status: .gifted), caps: F.sighted))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Gifted.")
    }

    @Test("Surprise comes before the state words")
    func labelSurprise() throws {
        let available = try #require(F.description(of: item(price: 45, offList: true), caps: F.sightedSurprise))
        #expect(available.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Surprise. Available.")
        let wrapped = try #require(F.description(of: item(price: 45, status: .wrapped, offList: true), caps: F.sightedSurprise))
        #expect(wrapped.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Surprise. Wrapped.")
    }

    @Test("Surprise without a price")
    func labelSurpriseNoPrice() throws {
        let d = try #require(F.description(of: item(offList: true), caps: F.sightedSurprise))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. Surprise. Available.")
    }

    @Test("Every sighted row carries exactly one state phrase")
    func oneStatePhrase() throws {
        let phrases = ["Available", "of 3 bought", "Bought by you", "Already bought", "Wrapped", "Gifted"]
        let items = [
            item(), item(quantity: 3, status: .partial, quantityPurchased: 2),
            item(status: .purchased, byMe: 1), item(status: .purchased),
            item(status: .wrapped), item(status: .gifted)
        ]
        for (index, entry) in items.enumerated() {
            let d = try #require(F.description(of: entry, caps: F.sighted))
            let label: String = d.accessibilityLabel
            var hits = 0
            for phrase in phrases where label.contains(phrase) { hits += 1 }
            #expect(hits == 1, "row \(index) label: \(label)")
        }
    }

    // MARK: Blind kinds

    @Test("Blind kinds get a label with name, priority and price only")
    func blindLabels() throws {
        let states: [ItemStatus] = [.available, .partial, .purchased, .wrapped, .gifted]
        for caps in [F.recipient, F.blindContributor, F.viewer] {
            for status in states {
                let entry = item(price: 45, quantity: 3, priority: 2, status: status, quantityPurchased: 1, byMe: 1)
                let d = try #require(F.description(of: entry, caps: caps))
                #expect(d.accessibilityLabel == "Fake Gift. High priority. $45.00.")
                #expect(d.metaLine == "High · $45.00 · Qty 3")
            }
        }
    }

    @Test("Blind kinds never say state words, counts or Surprise")
    func blindNoWords() throws {
        let banned = [
            "Available", "bought", "Bought", "Wrapped", "Gifted", "Surprise", "surprise", "of 3", "purchased"
        ]
        for caps in [F.recipient, F.blindContributor, F.viewer] {
            let entry = item(price: 45, quantity: 3, status: .partial, quantityPurchased: 1)
            let d = try #require(F.description(of: entry, caps: caps))
            for word in banned {
                #expect(!d.accessibilityLabel.contains(word))
                #expect(!d.metaLine.contains(word))
            }
        }
    }

    @Test("Blind kinds get no description for a hidden off-list item")
    func blindOffListHidden() {
        let hidden = item(offList: true)
        for caps in [F.recipient, F.blindContributor, F.viewer] {
            #expect(F.description(of: hidden, caps: caps) == nil)
        }
    }

    // MARK: Keys

    @Test("Descriptions are keyed by item id, one per visible item")
    func keyedById() {
        let items = [
            ItemFixtures.item(id: "a", name: "Alpha"),
            ItemFixtures.item(id: "b", name: "Beta", status: .wrapped),
            ItemFixtures.item(id: "c", name: "Gamma", offList: true)
        ]
        let c = F.content(F.detail(caps: F.sightedSurprise), items: items)
        #expect(Set(c.rowDescriptions.keys) == ["a", "b", "c"])
        #expect(c.rowDescriptions["a"]?.accessibilityLabel.hasPrefix("Alpha. ") == true)
    }

    @Test("Archived sighted lists still describe rows")
    func archivedStillDescribes() throws {
        let d = try #require(F.description(of: item(price: 45), caps: F.sighted, status: .archived))
        #expect(d.accessibilityLabel == "Fake Gift. Medium priority. $45.00. Available.")
    }
}
