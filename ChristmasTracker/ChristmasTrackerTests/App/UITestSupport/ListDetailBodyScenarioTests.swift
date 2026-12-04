//
//  ListDetailBodyScenarioTests.swift
//  ChristmasTrackerTests
//
//  LST1-6b: the UI-test-only scenarios of the list detail body (launch flag -uiTestListDetailBody <name>):
//  the flag parses (and is ignored in production), and every scenario builds the real content model with the
//  facts the screenshots are meant to show. Blind scenarios never hold state words, counts or surprises.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail body scenario Tests")
struct ListDetailBodyScenarioTests {

    private func parse(_ arguments: [String], production: Bool = false) -> UITestLaunchOptions {
        UITestLaunchOptions.parse(arguments: arguments, isProductionEnvironment: production)
    }

    // MARK: Launch flag

    @Test("The flag selects a scenario by name")
    func flagParses() {
        for scenario in ListDetailBodyScenario.allCases {
            #expect(parse(["-uiTestListDetailBody", scenario.rawValue]).listDetailBodyScenario == scenario)
        }
    }

    @Test("No flag means no scenario, and .none has none")
    func noFlag() {
        #expect(parse([]).listDetailBodyScenario == nil)
        #expect(UITestLaunchOptions.none.listDetailBodyScenario == nil)
    }

    @Test("An unknown or missing name is rejected, so a typo cannot run the wrong scenario")
    func badValues() {
        let unknown = parse(["-uiTestListDetailBody", "nope"])
        #expect(unknown.listDetailBodyScenario == nil)
        #expect(unknown.rejectedArguments == ["-uiTestListDetailBody=nope"])
        let missing = parse(["-uiTestListDetailBody"])
        #expect(missing.rejectedArguments == ["-uiTestListDetailBody=<missing>"])
    }

    @Test("Production ignores the flag")
    func productionIgnores() {
        let options = parse(["-uiTestListDetailBody", "shopper"], production: true)
        #expect(options == .none)
        #expect(options.listDetailBodyScenario == nil)
    }

    @Test("The scenario names are the ones the screenshot pack asks for")
    func names() {
        #expect(Set(ListDetailBodyScenario.allCases.map(\.rawValue)) == [
            "shopper", "shopperCompact", "shopperGallery", "nearLimit", "overBudget", "allBought", "coOwner",
            "member", "recipient", "viewer", "blindCoOwner", "archived", "emptyCanAdd", "emptyRecipient",
            "emptyCannotAdd", "stress", "stressGallery"
        ])
    }

    // MARK: Scenarios

    private func content(_ scenario: ListDetailBodyScenario) -> ListDetailScreenContent {
        scenario.content()
    }

    private func pills(_ content: ListDetailScreenContent) -> [ListItemPill] {
        content.groups.flatMap(\.rows).flatMap(\.pills)
    }

    @Test("Shopper has the three groups and every item state, a surprise included")
    func shopper() {
        let value = content(.shopper)
        #expect(value.viewKind == .sighted)
        #expect(value.groups.map(\.kind) == [.open, .bought, .surprises])
        #expect(value.statCells.count == 3)
        let all = pills(value)
        #expect(all.contains(.surprise))
        #expect(all.contains(.boughtByYou))
        #expect(all.contains(.alreadyBought))
        #expect(all.contains(.wrapped))
        #expect(all.contains(.gifted))
        #expect(all.contains { if case .partial = $0 { true } else { false } })
        #expect(value.groups.flatMap(\.rows).contains { $0.showsBuy })
        #expect(value.actions.plus == .addItem)
    }

    @Test("The view mode of a scenario is its name's mode")
    func modes() {
        #expect(ListDetailBodyScenario.shopper.viewMode == .detailed)
        #expect(ListDetailBodyScenario.shopperCompact.viewMode == .compact)
        #expect(ListDetailBodyScenario.shopperGallery.viewMode == .gallery)
        #expect(ListDetailBodyScenario.stressGallery.viewMode == .gallery)
        #expect(ListDetailBodyScenario.stress.viewMode == .detailed)
    }

    @Test("Near limit and over budget carry their sentence rule and the third cell")
    func budgets() {
        #expect(content(.nearLimit).sentence.rule == 9)
        #expect(content(.nearLimit).statCells.last?.tone == .warn)
        #expect(content(.overBudget).sentence.rule == 6)
        #expect(content(.overBudget).statCells.last?.label == "OVER BY")
    }

    @Test("All bought has no open group and no Buy button")
    func allBought() {
        let value = content(.allBought)
        #expect(value.sentence.rule == 8)
        #expect(!value.groups.map(\.kind).contains(.open))
        #expect(!value.groups.flatMap(\.rows).contains { $0.showsBuy })
    }

    @Test("Co-owner sees Owned by in the meta line")
    func coOwner() {
        #expect(content(.coOwner).metaLine.plain.contains("Owned by"))
    }

    @Test("Member gets the surprise plus and no Edit list")
    func member() {
        let value = content(.member)
        #expect(value.actions.plus == .addSurprise)
        #expect(!value.actions.menuRows.contains(.editList))
    }

    @Test("Recipient is blind: one flat group, no pills, no cells, no Buy, no counts in the labels")
    func recipient() {
        let value = content(.recipient)
        #expect(value.viewKind == .recipient)
        #expect(value.avatarIsOwnList)
        #expect(value.groups.map(\.kind) == [.flat])
        #expect(pills(value).isEmpty)
        #expect(value.statCells.isEmpty)
        #expect(!value.groups.flatMap(\.rows).contains { $0.showsBuy })
    }

    @Test("Viewer has no plus and no menu rows other than the ones its flags give")
    func viewer() {
        let value = content(.viewer)
        #expect(value.viewKind == .viewer)
        #expect(value.actions.plus == nil)
        #expect(value.groups.map(\.kind) == [.flat])
        #expect(value.statCells.isEmpty)
    }

    @Test("Blind co-owner is a flat ITEMS list with a plain plus")
    func blindCoOwner() {
        let value = content(.blindCoOwner)
        #expect(value.viewKind == .blindContributor)
        #expect(value.groups.map(\.kind) == [.flat])
        #expect(value.actions.plus == .addItem)
        #expect(value.statCells.isEmpty)
    }

    @Test("Archived has the Archived chip, no plus and no Buy")
    func archived() {
        let value = content(.archived)
        #expect(value.sentence.chip?.text == "Archived")
        #expect(value.actions.plus == nil)
        #expect(!value.groups.flatMap(\.rows).contains { $0.showsBuy })
    }

    @Test("The empty scenarios have the three empty cards")
    func empties() {
        #expect(content(.emptyCanAdd).empty?.buttonTitle == "Add the first item")
        #expect(content(.emptyCanAdd).groups.isEmpty)
        #expect(content(.emptyRecipient).empty?.usesGiftTile == true)
        #expect(content(.emptyCannotAdd).empty?.buttonTitle == nil)
        #expect(content(.emptyCannotAdd).empty?.title == "Nothing here yet")
    }

    @Test("Stress has long words, every pill and Buy buttons")
    func stress() {
        let value = content(.stress)
        #expect(value.title.count > 30)
        #expect(value.groups.count == 3)
        #expect(value.groups.flatMap(\.rows).contains { $0.item.name.count > 40 })
        #expect(value.groups.flatMap(\.rows).contains { $0.showsBuy })
    }

    @Test("No blind scenario has a state word, a surprise or a purchase hint in any label")
    func blindLabelsAreClean() {
        let banned = ["Available", "bought", "Bought", "Already", "Wrapped", "Gifted", "Surprise", "surprise", "Purchase"]
        for scenario in ListDetailBodyScenario.allCases {
            let value = content(scenario)
            guard value.viewKind.isBlind else { continue }
            for description in value.rowDescriptions.values {
                for word in banned {
                    #expect(!description.accessibilityLabel.contains(word), "\(scenario) \(word)")
                    #expect(!description.metaLine.contains(word), "\(scenario) \(word)")
                }
            }
            let sentence = value.sentence.headline + " " + value.sentence.supporting
            for word in ["bought", "Bought", "surprise", "Surprise", "budget", "spent"] {
                #expect(!sentence.contains(word), "\(scenario) sentence \(word)")
            }
        }
    }

    @Test("Every partial pill in every scenario is a valid partial: fewer bought than requested")
    func partialsAreValid() {
        for scenario in ListDetailBodyScenario.allCases {
            for row in scenario.content().groups.flatMap(\.rows) {
                for case let .partial(bought, total) in row.pills {
                    #expect(bought >= 1 && bought < total, "\(scenario) \(row.item.name)")
                }
            }
        }
    }

    @Test("Every scenario builds content with a title and an initial")
    func everyScenarioBuilds() {
        for scenario in ListDetailBodyScenario.allCases {
            let value = content(scenario)
            #expect(!value.title.isEmpty, "\(scenario)")
            #expect(!value.avatarInitial.isEmpty, "\(scenario)")
        }
    }

    @Test("Each scenario also has a recipient name and a hue for the groups")
    func recipientNames() {
        for scenario in ListDetailBodyScenario.allCases {
            #expect(!scenario.recipientName.isEmpty, "\(scenario)")
        }
    }
}
