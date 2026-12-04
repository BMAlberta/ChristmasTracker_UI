//
//  ListDetailBodyScenario.swift
//  ChristmasTracker
//
//  LST1-6b: the fixture scenarios of the list detail body, for the UI-test-only host (launch flag
//  -uiTestListDetailBody <name>, ignored in production) and for previews. Each builds the REAL content model
//  (`ListDetailScreenContent`) from a list, its items and a budget; there is no network and no service.
//  The scenario ids follow spec 02 section 11 (shopper, near, over, done, co-owner, member, recipient, viewer,
//  archived, empty, empty recipient, states) plus a blind co-owner, an empty list nobody can add to, the Compact
//  and Gallery views, and a stress case of long words for the largest Dynamic Type size.
//

import Foundation

nonisolated enum ListDetailBodyScenario: String, CaseIterable, Sendable {
    case shopper, shopperCompact, shopperGallery
    case nearLimit, overBudget, allBought
    case coOwner, member
    case recipient, viewer, blindCoOwner
    case archived
    case emptyCanAdd, emptyRecipient, emptyCannotAdd
    case stress, stressGallery

    /// The item view the scenario opens in.
    var viewMode: ListItemViewMode {
        switch self {
        case .shopperCompact: return .compact
        case .shopperGallery, .stressGallery: return .gallery
        default: return .detailed
        }
    }

    /// Whose list it is (the recipient's name), used for the group note "NAME can't see these.".
    var recipientName: String {
        switch self {
        case .stress, .stressGallery: return Self.longName
        case .recipient, .emptyRecipient: return "Tess"
        case .viewer, .emptyCannotAdd: return "Ravi"
        case .blindCoOwner: return "Carl"
        case .archived: return "Noor"
        default: return "Mia"
        }
    }

    var hue: PersonHue {
        switch self {
        case .nearLimit: return .c5
        case .overBudget: return .c4
        case .member: return .c2
        case .stress, .stressGallery: return .c8
        default: return .c1
        }
    }

    /// The year of the list and of the clock, so the budget rules do not depend on today's date.
    static let year = 2026
    private static let currentUser = "user-me"
    private static let longName = "Alexandria-Josephine Montgomery-Whitfield"

    func content() -> ListDetailScreenContent {
        let fixture = Fixture(scenario: self)
        return ListDetailScreenContent(
            detail: fixture.detail, items: fixture.items, budget: fixture.budget,
            currentUserID: Self.currentUser, currentYear: Self.year, currencyCode: "USD",
            locale: Locale(identifier: "en_US")
        )
    }

    // MARK: Fixture building

    private struct Fixture {
        let scenario: ListDetailBodyScenario

        var detail: ListDetail {
            let recipient = ListPerson(
                id: isOwnList ? ListDetailBodyScenario.currentUser : "recipient-1", displayName: scenario.recipientName
            )
            return ListDetail(
                id: "list-\(scenario.rawValue)", name: title, theme: theme, year: ListDetailBodyScenario.year,
                visibility: visibility, status: scenario == .archived ? .archived : .active,
                recipient: recipient, owner: ListPerson(id: "owner-1", displayName: "Olivia"),
                coOwner: scenario == .coOwner
                    ? ListPerson(id: ListDetailBodyScenario.currentUser, displayName: "Me") : nil,
                myRole: .member, capabilities: capabilities, memberCount: memberCount, itemCount: nil,
                purchasedCount: nil, createdAt: Date(timeIntervalSince1970: 1_767_600_000),
                updatedAt: Date(timeIntervalSince1970: 1_767_686_400), members: nil
            )
        }

        private var isOwnList: Bool { scenario == .recipient || scenario == .emptyRecipient }

        private var isStress: Bool { scenario == .stress || scenario == .stressGallery }

        private var title: String {
            switch scenario {
            case .recipient, .emptyRecipient: return "My Christmas Wishes"
            case .viewer, .emptyCannotAdd: return "Ravi's Wish List"
            case .stress, .stressGallery: return "Alexandria-Josephine's Birthday and Christmas Wish List"
            case .archived: return "Noor's 2026 List"
            default: return "\(scenario.recipientName)'s Christmas"
            }
        }

        private var theme: String? { isStress ? "Cozy winter gifts, books and handmade things" : nil }

        private var visibility: ListVisibility {
            switch scenario {
            case .viewer, .emptyCannotAdd: return .public
            case .member, .coOwner: return .friendsOnly
            default: return .private
            }
        }

        private var memberCount: Int {
            switch scenario {
            case .emptyRecipient: return 0
            case .recipient: return 2
            case .shopper, .shopperCompact, .shopperGallery, .stress, .stressGallery: return 3
            default: return 1
            }
        }

        private var capabilities: ListCapabilities {
            switch scenario {
            case .recipient, .emptyRecipient:
                return caps(isRecipient: true, create: true, members: true, edit: true, delete: true, manage: true)
            case .viewer, .emptyCannotAdd:
                return caps(members: true, leave: true)
            case .blindCoOwner:
                return caps(create: true, members: true, edit: true, manage: true, leave: true)
            case .member:
                return caps(gift: true, purchase: true, offAdd: true, offSee: true, create: true, members: true, leave: true)
            case .coOwner:
                return caps(
                    gift: true, purchase: true, offSee: true, create: true, members: true, edit: true,
                    manage: true, leave: true
                )
            default:
                return caps(
                    gift: true, purchase: true, offSee: true, create: true, members: true, edit: true,
                    delete: true, manage: true, coOwner: true
                )
            }
        }

        private func caps(
            isRecipient: Bool = false, gift: Bool = false, purchase: Bool = false, offAdd: Bool = false,
            offSee: Bool = false, create: Bool = false, members: Bool = false, edit: Bool = false,
            delete: Bool = false, manage: Bool = false, coOwner: Bool = false, leave: Bool = false
        ) -> ListCapabilities {
            ListCapabilities(
                isRecipient: isRecipient, canSeeGiftActivity: gift, canPurchase: purchase, canAddOffList: offAdd,
                canSeeOffList: offSee, canCreateItem: create, canSeeMembers: members, canEditList: edit,
                canDeleteList: delete, canManageMembers: manage, canSetCoOwner: coOwner, canLeaveList: leave
            )
        }

        var budget: ListDetailBudget? {
            switch scenario {
            case .nearLimit: return ListDetailBudget(limit: 300, spent: 285)
            case .overBudget: return ListDetailBudget(limit: 300, spent: Self.amount("342.75"))
            case .stress, .stressGallery: return ListDetailBudget(limit: 5000, spent: Self.amount("4750.25"))
            case .allBought: return ListDetailBudget(limit: 600, spent: Self.amount("312.40"))
            case .recipient, .viewer, .blindCoOwner, .emptyRecipient, .emptyCannotAdd, .emptyCanAdd: return nil
            default: return ListDetailBudget(limit: 600, spent: Self.amount("250.50"))
            }
        }

        var items: [ListItem] {
            switch scenario {
            case .emptyCanAdd, .emptyRecipient, .emptyCannotAdd: return []
            case .recipient, .viewer, .blindCoOwner: return Self.blindItems
            case .allBought: return Self.allBoughtItems
            case .stress, .stressGallery: return Self.stressItems
            case .archived: return Self.archivedItems
            default: return Self.shopperItems
            }
        }

        // MARK: Items

        /// A money amount from digits ("59.99"), in a fixed locale.
        private static func amount(_ text: String) -> Decimal {
            Decimal(string: text, locale: Locale(identifier: "en_US_POSIX")) ?? .zero
        }

        private static func item(
            _ id: String, _ name: String, price: Decimal? = nil, quantity: Int = 1, priority: Int,
            status: ItemStatus = .available, offList: Bool = false, bought: Int? = nil, byMe: Int? = nil
        ) -> ListItem {
            ListItem(
                id: id, listId: "list", name: name, description: "", expectedUnitPrice: price,
                quantityRequested: quantity, priority: priority, status: status, offList: offList,
                createdBy: ListItemPerson(id: "owner-1", displayName: "Olivia"),
                createdAt: Date(timeIntervalSince1970: 1_767_600_000), canEdit: true, canDelete: true,
                quantityPurchased: bought, quantityPurchasedByMe: byMe
            )
        }

        /// Every item state once, a surprise in three states, and prices, quantities and priorities of each kind.
        static let shopperItems: [ListItem] = [
            item("s1", "Botanical Building Set", price: Self.amount("59.99"), priority: 1),
            item("s2", "Winter Hiking Boots", price: 129, quantity: 3, priority: 2, status: .partial, bought: 2),
            item("s3", "Wool Socks", price: Self.amount("14.50"), quantity: 4, priority: 5),
            item("s4", "Family Board Game", priority: 8),
            item("s5", "Cookbook", price: 32, priority: 3, status: .purchased, bought: 1, byMe: 1),
            item("s6", "Wireless Headphones", price: Self.amount("249.99"), priority: 2, status: .purchased, bought: 1),
            item("s7", "Cashmere Scarf", price: 28, priority: 4, status: .wrapped, bought: 1, byMe: 1),
            item("s8", "Ceramic Mug Set", price: 18, priority: 6, status: .gifted, bought: 1, byMe: 1),
            item("s9", "Concert Tickets", price: 180, priority: 1, offList: true),
            item("s10", "Spa Day Voucher", price: 95, priority: 3, status: .purchased, offList: true, bought: 1, byMe: 1),
            item("s11", "Weekend Cabin Stay", price: 340, quantity: 2, priority: 4, status: .partial, offList: true, bought: 1)
        ]

        /// Blind views get a purchased item and a surprise too: the client must hide both.
        static let blindItems: [ListItem] = [
            item("b1", "Cozy Blanket", price: 45, priority: 1),
            item("b2", "Fountain Pen", price: Self.amount("24.99"), quantity: 2, priority: 2),
            item("b3", "Hiking Backpack", price: 89, priority: 4, status: .purchased, bought: 1),
            item("b4", "Jigsaw Puzzle", priority: 7),
            item("b5", "Secret Concert Tickets", price: 180, priority: 1, offList: true)
        ]

        static let allBoughtItems: [ListItem] = [
            item("a1", "Cookbook", price: 32, priority: 1, status: .purchased, bought: 1, byMe: 1),
            item("a2", "Wireless Headphones", price: Self.amount("249.99"), priority: 2, status: .purchased, bought: 1),
            item("a3", "Cashmere Scarf", price: 28, priority: 4, status: .wrapped, bought: 1, byMe: 1),
            item("a4", "Ceramic Mug Set", price: 18, priority: 6, status: .gifted, bought: 1, byMe: 1)
        ]

        static let archivedItems: [ListItem] = [
            item("r1", "Cookbook", price: 32, priority: 1, status: .purchased, bought: 1, byMe: 1),
            item("r2", "Desk Lamp", price: Self.amount("39.90"), priority: 3, status: .purchased, bought: 1),
            item("r3", "Rain Jacket", price: 120, priority: 4)
        ]

        /// Long names, large prices and quantities: for the largest text size.
        static let stressItems: [ListItem] = [
            item(
                "x1", "Professional Mirrorless Camera Body With 24-70mm Lens Kit and Carrying Case",
                price: Self.amount("2499.99"), quantity: 12, priority: 1
            ),
            item(
                "x2", "Extraordinarily Comfortable Hand-Knitted Merino Wool Winter Sweater",
                price: Self.amount("189.5"), quantity: 3, priority: 2, status: .partial, bought: 1
            ),
            item("x3", "Antidisestablishmentarianism: A Complete History", price: 42, priority: 5),
            item(
                "x4", "Limited Edition Collector's Vinyl Box Set", price: 310, priority: 3,
                status: .purchased, bought: 1, byMe: 1
            ),
            item("x5", "Wrapped Mystery Hamper With Seasonal Treats", price: 75, priority: 6, status: .wrapped, bought: 1),
            item("x6", "Gifted Heirloom Watch", price: 1200, priority: 4, status: .gifted, bought: 1, byMe: 1),
            item(
                "x7", "Surprise Weekend Getaway To The Mountains With Spa Access", price: 640, quantity: 3, priority: 1,
                status: .partial, offList: true, bought: 1
            ),
            item("x8", "Already Purchased By Someone Else", price: 55, priority: 7, status: .purchased, bought: 1)
        ]
    }
}
