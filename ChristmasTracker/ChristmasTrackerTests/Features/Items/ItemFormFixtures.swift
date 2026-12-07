//
//  ItemFormFixtures.swift
//  ChristmasTrackerTests
//
//  FRM1-5: shared fake inputs of the Add item and Edit item form state tests. Capability bundles are named
//  after what the flags allow, never after a role (spec 04 section 1). All data is fake.
//

import Foundation
@testable import ChristmasTracker

nonisolated enum ItemFormFixtures {

    static let posix = Locale(identifier: "en_US_POSIX")
    static let usLocale = Locale(identifier: "en_US")

    /// Adds to a list for someone else and sees everything: not a surprise, no purchase option on the form.
    static var seesEverything: ListCapabilities {
        ItemFixtures.capabilities(canCreateItem: true, canSeeGiftActivity: true, canSeeOffList: true, canPurchase: true)
    }

    /// The recipient on their own list: adds, sees nothing about gifts or hidden items.
    static var ownList: ListCapabilities {
        var flags = ListFixtures.Flags()
        flags.isRecipient = true
        flags.canCreateItem = true
        return ListFixtures.capabilities(flags)
    }

    /// Adds a surprise and can buy: the chip, the "I already bought this" switch.
    static var surpriseAndPurchase: ListCapabilities {
        ItemFixtures.capabilities(
            canCreateItem: true, canAddOffList: true, canSeeGiftActivity: true, canSeeOffList: true, canPurchase: true
        )
    }

    /// Adds a surprise but cannot purchase: the chip, no switch.
    static var surpriseOnly: ListCapabilities {
        ItemFixtures.capabilities(canCreateItem: true, canAddOffList: true, canSeeGiftActivity: true, canSeeOffList: true)
    }

    static func text(_ count: Int, _ character: Character = "a") -> String {
        String(repeating: character, count: count)
    }

    /// An https link of exactly `length` characters.
    static func link(ofLength length: Int) -> String {
        let prefix = "https://example.com/"
        return prefix + String(repeating: "a", count: length - prefix.count)
    }

    /// A stored item for the Edit form. Defaults give a fully filled item.
    static func item(
        name: String = "Fake Lamp",
        description: String = "A fake lamp",
        url: String? = "https://example.com/lamp",
        imageUrl: String? = "https://example.com/lamp.png",
        price: String? = "19.99",
        quantity: Int = 2,
        priority: Int = 4,
        offList: Bool = false
    ) -> ListItem {
        ItemFixtures.item(
            name: name, description: description, url: url, imageUrl: imageUrl,
            price: price.map(ItemFixtures.decimal), quantity: quantity, priority: priority, offList: offList
        )
    }
}
