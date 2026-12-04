//
//  ListDetailBody.swift
//  ChristmasTracker
//
//  LST1-6b / spec 02 section 3: the whole list detail screen below the navigation chrome, assembled from the
//  content model: the header, a slot for the stale banner (filled by the screen in LST1-6c), then the item
//  groups or the empty card. One scroll view, identifier `listDetail.root`. Nothing here loads, navigates or
//  records anything: the taps (back, menu, plus, open item, Buy, add, view switch) are parameters.
//  Blind kinds draw no pill, cell, count or Buy button, and no empty slot hints at what is hidden.
//

import SwiftUI

struct ListDetailBody<Banner: View>: View {
    let content: ListDetailScreenContent
    /// The recipient's first name or display name, for "NAME can't see these." under SURPRISES.
    let recipientName: String
    let hue: PersonHue
    let viewMode: ListItemViewMode
    let onSelectViewMode: (ListItemViewMode) -> Void
    let onBack: () -> Void
    let onMenu: () -> Void
    let onAdd: () -> Void
    let onOpenItem: (String) -> Void
    let onBuy: (String) -> Void
    /// LST1-6c (F1): the items failed to load and nothing is cached: no empty card, sentence or cells.
    let itemsUnavailable: Bool
    private let banner: Banner

    init(
        content: ListDetailScreenContent,
        recipientName: String,
        hue: PersonHue,
        viewMode: ListItemViewMode,
        onSelectViewMode: @escaping (ListItemViewMode) -> Void,
        onBack: @escaping () -> Void,
        onMenu: @escaping () -> Void,
        onAdd: @escaping () -> Void,
        onOpenItem: @escaping (String) -> Void,
        onBuy: @escaping (String) -> Void,
        itemsUnavailable: Bool = false,
        @ViewBuilder banner: () -> Banner
    ) {
        self.itemsUnavailable = itemsUnavailable
        self.content = content
        self.recipientName = recipientName
        self.hue = hue
        self.viewMode = viewMode
        self.onSelectViewMode = onSelectViewMode
        self.onBack = onBack
        self.onMenu = onMenu
        self.onAdd = onAdd
        self.onOpenItem = onOpenItem
        self.onBuy = onBuy
        self.banner = banner()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: .zero) {
                ListDetailHeaderView(
                    content: content, hue: hue, onBack: onBack, onMenu: onMenu, onAdd: onAdd,
                    hidesSummary: itemsUnavailable
                )
                VStack(alignment: .leading, spacing: AppSpacing.sm) {
                    banner
                    if itemsUnavailable {
                        ListDetailItemsUnavailableCardView()
                            .padding(.top, AppSpacing.lg)
                    } else if let empty = content.empty {
                        ListDetailEmptyCardView(state: empty, hue: hue, onAdd: onAdd)
                            .padding(.top, AppSpacing.lg)
                    } else {
                        ListDetailGroupsView(
                            content: content, recipientName: recipientName, hue: hue, viewMode: viewMode,
                            onSelectViewMode: onSelectViewMode, onOpenItem: onOpenItem, onBuy: onBuy
                        )
                    }
                }
                .padding(.horizontal, AppSpacing.lg)
                .padding(.top, AppSpacing.lg)
                .padding(.bottom, AppSpacing.xl)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Color.backgroundPrimaryColor)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("listDetail.root")
    }
}

extension ListDetailBody where Banner == EmptyView {
    init(
        content: ListDetailScreenContent,
        recipientName: String,
        hue: PersonHue,
        viewMode: ListItemViewMode,
        onSelectViewMode: @escaping (ListItemViewMode) -> Void,
        onBack: @escaping () -> Void,
        onMenu: @escaping () -> Void,
        onAdd: @escaping () -> Void,
        onOpenItem: @escaping (String) -> Void,
        onBuy: @escaping (String) -> Void
    ) {
        self.init(
            content: content, recipientName: recipientName, hue: hue, viewMode: viewMode,
            onSelectViewMode: onSelectViewMode, onBack: onBack, onMenu: onMenu, onAdd: onAdd,
            onOpenItem: onOpenItem, onBuy: onBuy, banner: { EmptyView() }
        )
    }
}

// MARK: - Previews

/// The body of a scenario with the view mode switchable in place, as the screen will have it.
private struct BodyPreview: View {
    let scenario: ListDetailBodyScenario
    @State private var viewMode: ListItemViewMode

    init(scenario: ListDetailBodyScenario) {
        self.scenario = scenario
        _viewMode = State(initialValue: scenario.viewMode)
    }

    var body: some View {
        ListDetailBody(
            content: scenario.content(), recipientName: scenario.recipientName, hue: .c4, viewMode: viewMode,
            onSelectViewMode: { viewMode = $0 }, onBack: {}, onMenu: {}, onAdd: {},
            onOpenItem: { _ in }, onBuy: { _ in }
        )
    }
}

#Preview("Body, shopper") { BodyPreview(scenario: .shopper) }
#Preview("Body, shopper, dark") { BodyPreview(scenario: .shopper).preferredColorScheme(.dark) }
#Preview("Body, shopper, largest text") { BodyPreview(scenario: .shopper).dynamicTypeSize(.accessibility5) }

#Preview("Body, recipient") { BodyPreview(scenario: .recipient) }
#Preview("Body, recipient, dark") { BodyPreview(scenario: .recipient).preferredColorScheme(.dark) }
#Preview("Body, recipient, largest text") { BodyPreview(scenario: .recipient).dynamicTypeSize(.accessibility5) }

#Preview("Body, viewer") { BodyPreview(scenario: .viewer) }
#Preview("Body, viewer, dark") { BodyPreview(scenario: .viewer).preferredColorScheme(.dark) }
#Preview("Body, viewer, largest text") { BodyPreview(scenario: .viewer).dynamicTypeSize(.accessibility5) }

#Preview("Body, empty can add") { BodyPreview(scenario: .emptyCanAdd) }
#Preview("Body, empty can add, dark") { BodyPreview(scenario: .emptyCanAdd).preferredColorScheme(.dark) }
#Preview("Body, empty can add, largest text") { BodyPreview(scenario: .emptyCanAdd).dynamicTypeSize(.accessibility5) }

#Preview("Body, stress") { BodyPreview(scenario: .stress) }
#Preview("Body, stress, dark") { BodyPreview(scenario: .stress).preferredColorScheme(.dark) }
#Preview("Body, stress, largest text") { BodyPreview(scenario: .stress).dynamicTypeSize(.accessibility5) }

#Preview("Body, archived") { BodyPreview(scenario: .archived) }
