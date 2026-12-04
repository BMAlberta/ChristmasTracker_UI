//
//  ListDetailBodyScenarioHost.swift
//  ChristmasTracker
//
//  LST1-6b: a UI-test-only host that shows the real `ListDetailBody` from one fixture scenario, so the list detail
//  views can be looked at (and screenshotted) before the screen is rewired in LST1-6c. Reached only with the
//  launch argument `-uiTestListDetailBody <scenario>`, which `UITestLaunchOptions.parse` ignores in production
//  (it returns `.none` there). It uses no service, no network and no stored setting: the item view is local state,
//  and every tap is a no-op.
//

import SwiftUI

struct ListDetailBodyScenarioHost: View {
    let scenario: ListDetailBodyScenario
    @State private var viewMode: ListItemViewMode

    init(scenario: ListDetailBodyScenario) {
        self.scenario = scenario
        _viewMode = State(initialValue: scenario.viewMode)
    }

    var body: some View {
        ListDetailBody(
            content: scenario.content(), recipientName: scenario.recipientName, hue: scenario.hue,
            viewMode: viewMode, onSelectViewMode: { viewMode = $0 }, onBack: {}, onMenu: {}, onAdd: {},
            onOpenItem: { _ in }, onBuy: { _ in }
        )
    }
}

#Preview("Scenario host, shopper") {
    ListDetailBodyScenarioHost(scenario: .shopper)
}
