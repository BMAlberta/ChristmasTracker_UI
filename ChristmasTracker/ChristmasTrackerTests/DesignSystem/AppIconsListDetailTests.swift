//
//  AppIconsListDetailTests.swift
//  ChristmasTrackerTests
//
//  LST1-5a: the list detail header icons exist on the runtime and keep their names.
//

import Testing
import UIKit
@testable import ChristmasTracker

@Suite("AppIcons list detail Tests")
struct AppIconsListDetailTests {

    private static let added: [(name: String, symbol: String, expected: String)] = [
        ("back", AppIcons.back, "chevron.left"),
        ("menu", AppIcons.menu, "ellipsis"),
        ("surprise", AppIcons.surprise, "sparkles"),
        ("check", AppIcons.check, "checkmark"),
        ("cart", AppIcons.cart, "cart"),
        ("edit", AppIcons.edit, "pencil"),
        ("archive", AppIcons.archive, "archivebox"),
        ("leave", AppIcons.leave, "rectangle.portrait.and.arrow.right"),
        ("gallery", AppIcons.gallery, "square.grid.2x2"),
        ("members", AppIcons.members, "person.2"),
        ("byYou", AppIcons.byYou, "person")
    ]

    @Test("The new constants are the symbols named in the story")
    func names() {
        for icon in Self.added {
            #expect(icon.symbol == icon.expected, "\(icon.name)")
        }
    }

    @Test("Every new symbol exists on this runtime")
    func resolves() {
        for icon in Self.added {
            #expect(UIImage(systemName: icon.symbol) != nil, "\(icon.name): \(icon.symbol) does not exist")
        }
    }

    @Test("The new icons are in the all list, with unique names")
    func inAllList() {
        let names = Set(AppIcons.all.map(\.name))
        for icon in Self.added {
            #expect(names.contains(icon.name), "\(icon.name) missing from AppIcons.all")
        }
        #expect(names.count == AppIcons.all.count)
    }

    @Test("members and byYou are the same symbols as coOwner and viewer (aliases by design)")
    func aliases() {
        #expect(AppIcons.members == AppIcons.coOwner)
        #expect(AppIcons.byYou == AppIcons.viewer)
    }
}
