//
//  AppIconsTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: every SF Symbol of dashboard spec section 11 exists on the simulator runtime.
//

import Testing
import UIKit
@testable import ChristmasTracker

@Suite("AppIcons Tests")
struct AppIconsTests {

    @Test("The constants are the symbols named in spec section 11")
    func names() {
        #expect(AppIcons.plus == "plus")
        #expect(AppIcons.gift == "gift")
        #expect(AppIcons.snowflake == "snowflake")
        #expect(AppIcons.clock == "clock")
        #expect(AppIcons.calm == "checkmark.circle")
        #expect(AppIcons.alert == "exclamationmark.circle")
        #expect(AppIcons.warning == "exclamationmark.triangle")
        #expect(AppIcons.chevron == "chevron.right")
        #expect(AppIcons.wallet == "wallet.bifold")
        #expect(AppIcons.budget == "chart.pie")
        #expect(AppIcons.enRoute == "box.truck")
        #expect(AppIcons.viewer == "person")
        #expect(AppIcons.coOwner == "person.2")
        #expect(AppIcons.birthday == "birthday.cake")
        #expect(AppIcons.viewDetailed == "rectangle.grid.1x2")
        #expect(AppIcons.viewCompact == "list.bullet.rectangle")
        #expect(AppIcons.viewRows == "list.bullet")
    }

    @Test("The list of all icons has 28 entries with unique names; two LST1-5a names alias existing symbols")
    func allList() {
        #expect(AppIcons.all.count == 28)
        #expect(Set(AppIcons.all.map(\.name)).count == 28)
        #expect(Set(AppIcons.all.map(\.symbol)).count == 26)
    }

    @Test("Every symbol resolves with UIImage(systemName:)", arguments: AppIcons.all)
    func resolves(icon: AppIcons.Entry) {
        #expect(UIImage(systemName: icon.symbol) != nil, "\(icon.name): \(icon.symbol) does not exist on this runtime")
    }
}
