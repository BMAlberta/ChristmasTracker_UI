//
//  ListDetailSentenceTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-4: header sentence rules 0 to 10, chip, tone and non-breaking spaces.
//

import Foundation
import Testing
@testable import ChristmasTracker

nonisolated enum ListDetailHeaderFixtures {
    typealias Fx = ListDetailActionsFixtures

    static let locale = Locale(identifier: "en_US")
    static let nb = "\u{00A0}"

    static func list(
        caps: ListCapabilities, status: ListStatus = .active, year: Int = 2026, recipient: String = "Ann"
    ) -> GiftList {
        GiftList(
            id: "list-1", name: "Fake Family List", theme: nil, year: year, visibility: .private,
            status: status, recipient: ListPerson(id: "r-1", displayName: recipient),
            owner: Fx.person("owner-1"), coOwner: nil, myRole: .member, capabilities: caps,
            memberCount: 0, itemCount: nil, purchasedCount: nil,
            createdAt: Date(timeIntervalSince1970: 1_767_600_000),
            updatedAt: Date(timeIntervalSince1970: 1_767_686_400)
        )
    }

    static func sentence(
        _ items: [ListItem], caps: ListCapabilities = Fx.sightedShopper, status: ListStatus = .active,
        year: Int = 2026, budget: ListDetailBudget? = nil, currentYear: Int = 2026
    ) -> ListDetailSentence {
        let gift = list(caps: caps, status: status, year: year)
        return ListDetailSentence.make(
            list: gift, actions: ListDetailActions(capabilities: caps, status: status),
            items: ListDetailItems(items: items, capabilities: caps, status: status),
            budget: budget, currentYear: currentYear, currencyCode: "USD", locale: locale
        )
    }

    static func cells(
        _ items: [ListItem], caps: ListCapabilities = Fx.sightedShopper, status: ListStatus = .active,
        year: Int = 2026, budget: ListDetailBudget? = nil, currentYear: Int = 2026
    ) -> [ListDetailStatCell] {
        let gift = list(caps: caps, status: status, year: year)
        return ListDetailStatCells.make(
            list: gift, actions: ListDetailActions(capabilities: caps, status: status),
            items: ListDetailItems(items: items, capabilities: caps, status: status),
            budget: budget, currentYear: currentYear, currencyCode: "USD", locale: locale
        )
    }

    static func open(_ count: Int) -> [ListItem] {
        (0..<count).map { ItemFixtures.item(id: "o\($0)", name: "Open \($0)", priority: 5) }
    }

    static func bought(_ count: Int) -> [ListItem] {
        (0..<count).map { ItemFixtures.item(id: "b\($0)", name: "Bought \($0)", status: .purchased) }
    }
}

@Suite("ListDetailSentence")
struct ListDetailSentenceTests {

    private typealias H = ListDetailHeaderFixtures
    private typealias Fx = ListDetailActionsFixtures

    private func budget(limit: Decimal?, spent: Decimal) -> ListDetailBudget {
        ListDetailBudget(limit: limit, spent: spent)
    }

    // MARK: Blind kinds

    @Test("Rule 1: recipient with items")
    func rule1() {
        let s = H.sentence(H.open(2), caps: Fx.blindOwner)
        #expect(s.headline == "Add anything you'd like")
        #expect(s.supporting == "Edit it any time.")
        #expect(s.rule == 1)
        #expect(s.tone == .none)
        #expect(s.chip == nil)
    }

    @Test("Rule 2: recipient with no items")
    func rule2() {
        let s = H.sentence([], caps: Fx.blindOwner)
        #expect(s.headline == "Start your list")
        #expect(s.supporting == "Add things you'd like to receive.")
        #expect(s.rule == 2)
    }

    @Test("Rule 3: viewer, even when empty")
    func rule3() {
        let caps = Fx.caps(canSeeMembers: true)
        for items in [H.open(2), []] {
            let s = H.sentence(items, caps: caps)
            #expect(s.headline == "You're following this list")
            #expect(s.supporting == "Take a look at what's on it.")
            #expect(s.rule == 3)
        }
    }

    @Test("Rule 0: blind contributor with items")
    func rule0() {
        let s = H.sentence(H.open(2), caps: Fx.caps(canCreateItem: true))
        #expect(s.headline == "Add items to Ann's list")
        #expect(s.supporting == "Manage this list.")
        #expect(s.rule == 0)
        #expect(s.tone == .none)
        #expect(s.chip == nil)
    }

    @Test("Blind contributor with no items uses rule 4")
    func blindContributorEmpty() {
        let s = H.sentence([], caps: Fx.caps(canCreateItem: true))
        #expect(s.rule == 4)
        #expect(s.headline == "No items yet")
    }

    // MARK: Sighted

    @Test("Rule 4: empty with plus")
    func rule4() {
        let s = H.sentence([])
        #expect(s.headline == "No items yet")
        #expect(s.supporting == "Add the first item to get started.")
        #expect(s.rule == 4)
    }

    @Test("Rule 5: empty without plus")
    func rule5() {
        let s = H.sentence([], caps: Fx.caps(canSeeGiftActivity: true, canPurchase: true))
        #expect(s.headline == "No items yet")
        #expect(s.supporting == "Nothing has been added yet.")
        #expect(s.rule == 5)
    }

    @Test("Rule 6: over budget")
    func rule6() {
        let s = H.sentence(H.open(2), budget: budget(limit: 100, spent: 120))
        #expect(s.headline == "You're $20.00 over budget for Ann")
        #expect(s.supporting == "The limit is $100.00 and you've spent $120.00.")
        #expect(s.tone == .alert)
        #expect(s.chip == ListDetailChip(text: "Over budget", tone: .alert))
        #expect(s.rule == 6)
    }

    @Test("Rule 7: archived")
    func rule7() {
        let s = H.sentence(H.open(2), status: .archived)
        #expect(s.headline == "This list is archived")
        #expect(s.supporting == "It's read-only now. You can still look through it.")
        #expect(s.tone == .neutral)
        #expect(s.rule == 7)
        #expect(s.chip == ListDetailChip(text: "Archived", tone: .neutral))
    }

    @Test("Rule 8: everything bought")
    func rule8() {
        let s = H.sentence(H.bought(3))
        #expect(s.headline == "Everything's bought")
        #expect(s.supporting == "All 3 items on Ann's list are covered.")
        #expect(s.tone == .calm)
        #expect(s.chip == ListDetailChip(text: "All bought", tone: .calm))
        #expect(s.rule == 8)
    }

    @Test("Rule 8 with one item reads in the singular (POLISH1 B12)")
    func rule8OneItem() {
        let s = H.sentence(H.bought(1))
        #expect(s.headline == "Everything's bought")
        #expect(s.supporting == "The only item on Ann's list is covered.")
        #expect(s.rule == 8)
    }

    @Test("Rule 9: near limit, percent rounds down")
    func rule9() {
        let s = H.sentence(H.open(2), budget: budget(limit: 200, spent: 183))
        #expect(s.headline == "You've used 91% of Ann's budget")
        #expect(s.supporting == "$17.00 left.")
        #expect(s.tone == .warn)
        #expect(s.chip == ListDetailChip(text: "Near limit", tone: .warn))
        #expect(s.rule == 9)
    }

    @Test("Rule 10: items still open, plural and singular")
    func rule10() {
        let many = H.sentence(H.open(3))
        #expect(many.headline == "3 items still open")
        #expect(many.supporting == "Highest priority: Open 0")
        #expect(many.rule == 10)
        #expect(many.tone == .none)
        #expect(many.chip == nil)
        let one = H.sentence(H.open(1) + H.bought(2))
        #expect(one.headline == "1 item still open")
    }

    @Test("Rule 10 counts surprises as open")
    func rule10Surprise() {
        let s = H.sentence([ItemFixtures.item(id: "s", name: "Secret", offList: true)])
        #expect(s.headline == "1 item still open")
        #expect(s.supporting == "Highest priority: Secret")
    }

    // MARK: Ordering

    @Test("Rule 6 beats 8 and 9")
    func sixBeatsEightNine() {
        let s = H.sentence(H.bought(2), budget: budget(limit: 100, spent: 150))
        #expect(s.rule == 6)
    }

    @Test("Rule 8 beats 9")
    func eightBeatsNine() {
        let s = H.sentence(H.bought(2), budget: budget(limit: 100, spent: 95))
        #expect(s.rule == 8)
    }

    @Test("Rule 7 beats 8 and 9 and never shows 6")
    func sevenBeats() {
        let all = H.sentence(H.bought(2), status: .archived, budget: budget(limit: 100, spent: 95))
        #expect(all.rule == 7)
        let over = H.sentence(H.open(2), status: .archived, budget: budget(limit: 100, spent: 150))
        #expect(over.rule == 7)
    }

    @Test("Rules 4 and 5 beat 6")
    func emptyBeatsSix() {
        let s = H.sentence([], budget: budget(limit: 100, spent: 150))
        #expect(s.rule == 4)
    }

    // MARK: Archived

    @Test("Archived carries the chip for every view kind")
    func archivedChipEveryKind() {
        let kinds: [ListCapabilities] = [
            Fx.sightedShopper, Fx.blindOwner, Fx.caps(canSeeMembers: true), Fx.caps(canCreateItem: true)
        ]
        let chip = ListDetailChip(text: "Archived", tone: .neutral)
        for caps in kinds {
            #expect(H.sentence(H.open(2), caps: caps, status: .archived).chip == chip)
            #expect(H.sentence([], caps: caps, status: .archived).chip == chip)
        }
    }

    @Test("Archived empty sighted keeps rule 5 with the Archived chip")
    func archivedEmpty() {
        let s = H.sentence([], status: .archived)
        #expect(s.rule == 5)
        #expect(s.chip?.text == "Archived")
    }

    // MARK: Budget edge cases

    @Test("Older-year list ignores the limit")
    func olderYear() {
        let s = H.sentence(H.open(2), year: 2025, budget: budget(limit: 100, spent: 150))
        #expect(s.rule == 10)
        let near = H.sentence(H.open(2), year: 2025, budget: budget(limit: 100, spent: 95))
        #expect(near.rule == 10)
    }

    @Test("Ninety percent boundary")
    func boundary() {
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: 899)).rule == 10)
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: 900)).rule == 9)
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: 900)).headline == "You've used 90% of Ann's budget")
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: 1000)).rule == 9)
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: 1000)).headline == "You've used 100% of Ann's budget")
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: Decimal(string: "899.9") ?? 0)).rule == 10)
        #expect(H.sentence(H.open(2), budget: budget(limit: 1000, spent: Decimal(string: "999.9") ?? 0)).headline == "You've used 99% of Ann's budget")
    }

    @Test("Limit zero, nil, or a nil budget skips rules 6 and 9")
    func noLimit() {
        #expect(H.sentence(H.open(2), budget: budget(limit: 0, spent: 50)).rule == 10)
        #expect(H.sentence(H.open(2), budget: budget(limit: nil, spent: 50)).rule == 10)
        #expect(H.sentence(H.open(2), budget: nil).rule == 10)
    }

    // MARK: Added review tests

    @Test("Rules 2, 3, 4 and 5 have tone none and no chip when not archived")
    func toneAndChipNoTone() {
        let r2 = H.sentence([], caps: Fx.blindOwner)
        let r3 = H.sentence(H.open(1), caps: Fx.caps(canSeeMembers: true))
        let r4 = H.sentence([])
        let r5 = H.sentence([], caps: Fx.caps(canSeeGiftActivity: true, canPurchase: true))
        let rules: [Int] = [r2.rule, r3.rule, r4.rule, r5.rule]
        #expect(rules == [2, 3, 4, 5])
        for s in [r2, r3, r4, r5] {
            #expect(s.tone == .none)
            #expect(s.chip == nil)
        }
    }

    @Test("Viewer and recipient on an archived list keep their rule and add the Archived chip")
    func archivedBlindRules() {
        let archivedChip = ListDetailChip(text: "Archived", tone: .neutral)
        let viewer = H.sentence(H.open(2), caps: Fx.caps(canSeeMembers: true), status: .archived)
        #expect(viewer.rule == 3)
        #expect(viewer.headline == "You're following this list")
        #expect(viewer.tone == .none)
        #expect(viewer.chip == archivedChip)
        let r1 = H.sentence(H.open(2), caps: Fx.blindOwner, status: .archived)
        #expect(r1.rule == 1)
        #expect(r1.headline == "Add anything you'd like")
        #expect(r1.tone == .none)
        #expect(r1.chip == archivedChip)
        let r2 = H.sentence([], caps: Fx.blindOwner, status: .archived)
        #expect(r2.rule == 2)
        #expect(r2.headline == "Start your list")
        #expect(r2.tone == .none)
        #expect(r2.chip == archivedChip)
    }

    @Test("Archived blind contributor with no items is rule 5 with the Archived chip")
    func archivedContributorEmpty() {
        let s = H.sentence([], caps: Fx.caps(canCreateItem: true), status: .archived)
        #expect(s.rule == 5)
        #expect(s.chip == ListDetailChip(text: "Archived", tone: .neutral))
    }

    @Test("Rule 9 at exactly 100 percent")
    func exactlyHundred() {
        let s = H.sentence(H.open(2), budget: budget(limit: 100, spent: 100))
        #expect(s.rule == 9)
        #expect(s.headline == "You've used 100% of Ann's budget")
        #expect(s.supporting == "$0.00 left.")
    }

    @Test("Rule 6 just over the limit shows $0.01 with two decimals")
    func justOver() {
        let s = H.sentence(H.open(2), budget: budget(limit: 100, spent: Decimal(string: "100.01") ?? 0))
        #expect(s.rule == 6)
        #expect(s.headline == "You're $0.01 over budget for Ann")
        #expect(s.supporting == "The limit is $100.00 and you've spent $100.01.")
    }

    @Test("Rule 6 and 9 inputs on an archived list give rule 7, neutral, Archived chip")
    func archivedIgnoresBudgetRules() {
        for spent in [Decimal(150), Decimal(95)] {
            let s = H.sentence(H.open(2), status: .archived, budget: budget(limit: 100, spent: spent))
            #expect(s.rule == 7)
            #expect(s.tone == .neutral)
            #expect(s.chip == ListDetailChip(text: "Archived", tone: .neutral))
        }
    }

    // MARK: Text

    @Test("Display strings join money pairs with non-breaking spaces, plain strings do not")
    func nonBreaking() {
        let nb = H.nb
        let over = H.sentence(H.open(2), budget: budget(limit: 100, spent: 120))
        #expect(over.displayHeadline == "You're $20.00\(nb)over budget for Ann")
        #expect(over.headline == "You're $20.00 over budget for Ann")
        #expect(!over.headline.contains(nb))
        #expect(!over.supporting.contains(nb))
        let near = H.sentence(H.open(2), budget: budget(limit: 200, spent: 183))
        #expect(near.displaySupporting == "$17.00\(nb)left.")
        #expect(near.supporting == "$17.00 left.")
    }

    @Test("Blind kinds never show a count, money or status word")
    func blindNoLeak() {
        let banned = ["$", "bought", "open", "purchased", "wrapped", "gifted", "surprise", "item(s)"]
        let kinds: [ListCapabilities] = [Fx.blindOwner, Fx.caps(canSeeMembers: true), Fx.caps(canCreateItem: true)]
        for caps in kinds {
            for items in [H.open(3) + H.bought(2), []] {
                for status in [ListStatus.active, .archived] {
                    let s = H.sentence(items, caps: caps, status: status, budget: budget(limit: 100, spent: 150))
                    let text = ([s.headline, s.supporting, s.chip?.text ?? ""].joined(separator: " ")).lowercased()
                    for word in banned where word != "item(s)" {
                        #expect(!text.contains(word), "\(word) in \(text)")
                    }
                    #expect(text.rangeOfCharacter(from: .decimalDigits) == nil, "digit in \(text)")
                }
            }
        }
    }
}
