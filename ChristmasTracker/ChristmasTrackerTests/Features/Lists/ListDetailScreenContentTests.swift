//
//  ListDetailScreenContentTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-6a: meta line, avatar, theme line, title, delegation to the LST1-2 to 1-4 types
//  and the ListDetail to GiftList bridge.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("ListDetailScreenContent")
struct ListDetailScreenContentTests {

    private typealias F = ListDetailScreenContentFixtures

    // MARK: Meta line, recipient

    @Test("Recipient, shared with several")
    func recipientShared() {
        let c = F.content(F.detail(caps: F.recipient, memberCount: 3))
        #expect(c.metaLine.plain == "Your list · Shared with 3")
    }

    @Test("Recipient, shared with one is singular-neutral: Shared with 1")
    func recipientSharedWithOne() {
        let c = F.content(F.detail(caps: F.recipient, memberCount: 1))
        #expect(c.metaLine.plain == "Your list · Shared with 1")
    }

    @Test("Recipient, not shared yet")
    func recipientNotShared() {
        let c = F.content(F.detail(caps: F.recipient, memberCount: 0))
        #expect(c.metaLine.plain == "Your list · Not shared yet")
    }

    @Test("Recipient meta ignores visibility, year and owner")
    func recipientIgnoresOthers() {
        let c = F.content(F.detail(caps: F.recipient, visibility: .public, memberCount: 2))
        #expect(c.metaLine.plain == "Your list · Shared with 2")
    }

    // MARK: Meta line, everyone else

    @Test("Visibility words", arguments: [
        (ListVisibility.private, "Private"),
        (ListVisibility.inviteOnly, "Invite only"),
        (ListVisibility.friendsOnly, "Friends only"),
        (ListVisibility.public, "Public")
    ])
    func visibilityWords(visibility: ListVisibility, word: String) {
        let c = F.content(F.detail(caps: F.sighted, visibility: visibility, memberCount: 4))
        #expect(c.metaLine.plain == "For Ann · 2026 · \(word) · 4 members")
    }

    @Test("Singular member")
    func singularMember() {
        let c = F.content(F.detail(caps: F.sighted, memberCount: 1))
        #expect(c.metaLine.plain == "For Ann · 2026 · Private · 1 member")
    }

    @Test("Zero members is plural")
    func zeroMembers() {
        let c = F.content(F.detail(caps: F.sighted, memberCount: 0))
        #expect(c.metaLine.plain == "For Ann · 2026 · Private · 0 members")
    }

    @Test("Blind kinds use the same non-recipient meta line", arguments: [0, 1])
    func blindKindsMeta(index: Int) {
        let caps = index == 0 ? F.blindContributor : F.viewer
        let c = F.content(F.detail(caps: caps, visibility: .inviteOnly, memberCount: 2))
        #expect(c.metaLine.plain == "For Ann · 2026 · Invite only · 2 members")
    }

    @Test("Year comes from the list")
    func metaYear() {
        let c = F.content(F.detail(caps: F.sighted, year: 2025, memberCount: 2), currentYear: 2026)
        #expect(c.metaLine.plain == "For Ann · 2025 · Private · 2 members")
    }

    // MARK: Co-owner

    @Test("Co-owner sees Owned by instead of visibility and members")
    func coOwnerMeta() {
        let detail = F.detail(
            caps: F.sighted, visibility: .public, ownerName: "Olivia",
            coOwner: ListPerson(id: "user-1", displayName: "Me"), memberCount: 5
        )
        let c = F.content(detail, currentUserID: "user-1")
        #expect(c.metaLine.plain == "For Ann · 2026 · Owned by Olivia")
    }

    @Test("Another user's co-owned list shows the normal meta line")
    func otherUserCoOwned() {
        let detail = F.detail(
            caps: F.sighted, coOwner: ListPerson(id: "user-9", displayName: "Other"), memberCount: 2
        )
        let c = F.content(detail, currentUserID: "user-1")
        #expect(c.metaLine.plain == "For Ann · 2026 · Private · 2 members")
    }

    @Test("No current user is never a co-owner")
    func nilCurrentUser() {
        let detail = F.detail(
            caps: F.sighted, coOwner: ListPerson(id: "user-1", displayName: "Me"), memberCount: 2
        )
        let c = F.content(detail, currentUserID: nil)
        #expect(c.metaLine.plain == "For Ann · 2026 · Private · 2 members")
    }

    @Test("A recipient who is also listed as co-owner keeps the recipient line")
    func recipientCoOwner() {
        let detail = F.detail(
            caps: F.recipient, coOwner: ListPerson(id: "user-1", displayName: "Me"), memberCount: 2
        )
        let c = F.content(detail, currentUserID: "user-1")
        #expect(c.metaLine.plain == "Your list · Shared with 2")
    }

    @Test("Display variant has the same words as the plain variant")
    func displayMatchesPlain() {
        let details = [
            F.detail(caps: F.recipient, memberCount: 3),
            F.detail(caps: F.sighted, memberCount: 1),
            F.detail(caps: F.sighted, coOwner: ListPerson(id: "user-1", displayName: "Me"))
        ]
        for detail in details {
            let c = F.content(detail)
            #expect(NonBreakingText.spoken(c.metaLine.display) == c.metaLine.plain)
            #expect(!c.metaLine.plain.contains("\u{00A0}"))
        }
    }

    // MARK: Avatar

    @Test("Avatar initial is the first letter of the recipient, uppercased")
    func avatarInitial() {
        #expect(F.content(F.detail(caps: F.sighted, recipientName: "ann")).avatarInitial == "A")
        #expect(F.content(F.detail(caps: F.sighted, recipientName: "Zoe Smith")).avatarInitial == "Z")
    }

    @Test("Avatar initial falls back to a question mark, never empty")
    func avatarFallback() {
        #expect(F.content(F.detail(caps: F.sighted, recipientName: "")).avatarInitial == "?")
    }

    @Test("Own list flag is true only for the recipient view")
    func avatarOwn() {
        #expect(F.content(F.detail(caps: F.recipient)).avatarIsOwnList)
        #expect(!F.content(F.detail(caps: F.sighted)).avatarIsOwnList)
        #expect(!F.content(F.detail(caps: F.blindContributor)).avatarIsOwnList)
        #expect(!F.content(F.detail(caps: F.viewer)).avatarIsOwnList)
    }

    // MARK: Title, theme, banner space

    @Test("Title is the list name")
    func title() {
        #expect(F.content(F.detail(caps: F.sighted)).title == "Fake Family List")
    }

    @Test("Theme line shows a non-empty theme")
    func themeLine() {
        #expect(F.content(F.detail(caps: F.sighted, theme: "Cozy Christmas")).themeLine == "Cozy Christmas")
    }

    @Test("Theme line is nil for nil or empty theme")
    func themeLineNil() {
        #expect(F.content(F.detail(caps: F.sighted, theme: nil)).themeLine == nil)
        #expect(F.content(F.detail(caps: F.sighted, theme: "")).themeLine == nil)
    }

    @Test("Stale banner space is never reserved")
    func bannerSpace() {
        #expect(!F.content(F.detail(caps: F.sighted)).showsStaleBannerSpace)
    }

    // MARK: View kind and delegation

    @Test("View kind and actions follow the capabilities and status", arguments: [0, 1, 2, 3])
    func viewKinds(index: Int) {
        let cases: [(ListCapabilities, ListDetailViewKind)] = [
            (F.sighted, .sighted), (F.recipient, .recipient),
            (F.blindContributor, .blindContributor), (F.viewer, .viewer)
        ]
        let (caps, kind) = cases[index]
        let c = F.content(F.detail(caps: caps, status: .archived))
        #expect(c.viewKind == kind)
        #expect(c.actions == ListDetailActions(capabilities: caps, status: .archived))
        #expect(c.actions.isArchived)
    }

    @Test("Sentence, stat cells and groups are the LST1-2 to 1-4 results")
    func delegation() {
        let items = [
            ItemFixtures.item(id: "a", name: "Alpha", priority: 2),
            ItemFixtures.item(id: "b", name: "Beta", priority: 5, status: .purchased, quantityPurchasedByMe: 1),
            ItemFixtures.item(id: "c", name: "Gamma", offList: true)
        ]
        let budget = ListDetailBudget(limit: 100, spent: 95)
        let detail = F.detail(caps: F.sightedSurprise)
        let c = F.content(detail, items: items, budget: budget)

        let gift = detail.asGiftList()
        let actions = ListDetailActions(capabilities: F.sightedSurprise, status: .active)
        let listItems = ListDetailItems(items: items, capabilities: F.sightedSurprise, status: .active)
        #expect(c.groups == listItems.groups)
        #expect(c.sentence == ListDetailSentence.make(
            list: gift, actions: actions, items: listItems, budget: budget,
            currentYear: 2026, currencyCode: "USD", locale: F.locale
        ))
        #expect(c.statCells == ListDetailStatCells.make(
            list: gift, actions: actions, items: listItems, budget: budget,
            currentYear: 2026, currencyCode: "USD", locale: F.locale
        ))
        #expect(c.statCells.count == 3)
    }

    @Test("Blind kinds have no stat cells and no counts words")
    func blindNoCells() {
        let items = [ItemFixtures.item(id: "a", status: .purchased)]
        for caps in [F.recipient, F.blindContributor, F.viewer] {
            let c = F.content(F.detail(caps: caps), items: items)
            #expect(c.statCells.isEmpty)
        }
    }

    @Test("Whitespace-only recipient name gives the fallback avatar")
    func avatarWhitespace() {
        #expect(F.content(F.detail(caps: F.sighted, recipientName: "   ")).avatarInitial == "?")
    }

    @Test("Blind kinds leak nothing: no digits besides year and member count, no money, no state words")
    func blindPrivacy() {
        let bannedWords = ["bought", "purchased", "surprise", "left", "budget", "limit", "spent"]
        let itemSets: [[ListItem]] = [
            [
                ItemFixtures.item(id: "a", name: "Alpha", status: .purchased, quantityPurchasedByMe: 1),
                ItemFixtures.item(id: "b", name: "Beta", status: .wrapped),
                ItemFixtures.item(id: "c", name: "Gamma", status: .gifted),
                ItemFixtures.item(id: "d", name: "Delta", status: .partial, quantityPurchased: 1),
                ItemFixtures.item(id: "e", name: "Epsilon", offList: true)
            ],
            [ItemFixtures.item(id: "e", name: "Epsilon", offList: true)],
            []
        ]
        let kinds = [F.recipient, F.blindContributor, F.viewer]
        for caps in kinds {
            for items in itemSets {
                let c = F.content(
                    F.detail(caps: caps, memberCount: 3), items: items,
                    budget: ListDetailBudget(limit: 100, spent: 120)
                )
                var texts: [String] = [
                    c.sentence.headline, c.sentence.supporting,
                    c.sentence.displayHeadline, c.sentence.displaySupporting,
                    c.metaLine.plain, c.metaLine.display
                ]
                if let chip = c.sentence.chip { texts.append(chip.text) }
                if let empty = c.empty {
                    texts.append(empty.title)
                    texts.append(empty.message)
                    if let button = empty.buttonTitle { texts.append(button) }
                }
                for description in c.rowDescriptions.values {
                    texts.append(description.metaLine)
                    texts.append(description.accessibilityLabel)
                }
                #expect(c.sentence.chip == nil)
                #expect(c.statCells.isEmpty)
                for text in texts {
                    let stripped = text.replacingOccurrences(of: "2026", with: "").replacingOccurrences(of: "3", with: "")
                    #expect(!stripped.contains { $0.isNumber }, "digits in: \(text)")
                    #expect(!text.contains("$"), "money in: \(text)")
                    let lower = text.lowercased()
                    for word in bannedWords {
                        #expect(!lower.contains(word), "\(word) in: \(text)")
                    }
                }
            }
        }
    }

    @Test("Budget is passed in and reaches the sentence (over budget)")
    func budgetPassedIn() {
        let c = F.content(
            F.detail(caps: F.sighted), items: [ItemFixtures.item()],
            budget: ListDetailBudget(limit: 100, spent: 120)
        )
        #expect(c.sentence.rule == 6)
    }

    @Test("Empty is nil when there are visible items")
    func emptyNilWithItems() {
        let c = F.content(F.detail(caps: F.sighted), items: [ItemFixtures.item()])
        #expect(c.empty == nil)
    }

    // MARK: Bridge

    @Test("ListDetail bridges to the GiftList with the same fields")
    func bridge() {
        let detail = F.detail(
            caps: F.sighted, status: .archived, year: 2025, visibility: .friendsOnly,
            coOwner: ListPerson(id: "co", displayName: "Co"), theme: "Snow", memberCount: 7
        )
        let gift = detail.asGiftList()
        #expect(gift.id == detail.id)
        #expect(gift.name == detail.name)
        #expect(gift.theme == "Snow")
        #expect(gift.year == 2025)
        #expect(gift.visibility == .friendsOnly)
        #expect(gift.status == .archived)
        #expect(gift.recipient == detail.recipient)
        #expect(gift.owner == detail.owner)
        #expect(gift.coOwner == detail.coOwner)
        #expect(gift.capabilities == detail.capabilities)
        #expect(gift.memberCount == 7)
        #expect(gift.myRole == detail.myRole)
    }
}
