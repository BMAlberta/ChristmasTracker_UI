//
//  ArchivedListsView.swift
//  ChristmasTracker
//
//  DSH1-S4 / ruling 7: the minimal destination of the "Archived lists (n)" link: the archived lists with
//  the person's name, the list title and a chevron, each opening List detail. DSH1-S5: Rows style, ONE
//  grouped card of rows (the same card as the Rows density of the dashboard), whatever the dashboard's
//  setting is. Archived lists show no counts, tags or spend here, and each row is one element.
//

import SwiftUI

struct ArchivedListsView: View {
    @Environment(\.listService) private var listService
    @Environment(\.personHueAssigner) private var hueAssigner
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selectedListId: String?

    var body: some View {
        ScrollView {
            DashboardGroupedRows(items: listService.archivedLists) { list in
                Button {
                    selectedListId = list.id
                } label: {
                    row(for: list)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(list.recipient.displayName). \(list.name).")
                .accessibilityHint("Opens the list")
                .accessibilityAddTraits(.isButton)
                .accessibilityIdentifier(AccessibilityID.make("archived.row", id: list.id))
            }
            .padding(EdgeInsets.appScreenPadding)
        }
        .background(Color.backgroundPrimaryColor)
        .navigationTitle("Archived lists")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedListId) { listId in
            ListDetailView(listId: listId)
        }
        .accessibilityIdentifier("archived.root")
    }

    private func row(for list: GiftList) -> some View {
        HStack(spacing: AppSpacing.md) {
            if !dynamicTypeSize.isAccessibilitySize {
                AvatarTile(
                    state: AvatarTileState(name: list.recipient.displayName, style: .person(hueAssigner.hue(forPersonID: list.recipient.id))),
                    size: AppSize.avatarSmall
                )
            }
            VStack(alignment: .leading, spacing: AppSpacing.xs) {
                Text(list.recipient.displayName)
                    .appText(.rowTitle)
                    .foregroundStyle(Color.textPrimaryColor)
                Text(list.name)
                    .appText(.secondary)
                    .foregroundStyle(Color.textMutedColor)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Image(systemName: AppIcons.chevron)
                .appText(.pillTag)
                .foregroundStyle(Color.textMutedColor)
        }
        .frame(minHeight: AppSize.minRowHeight - 2 * AppCardStyle.padding)
        .padding(AppCardStyle.padding)
        .contentShape(Rectangle())
    }
}

#Preview("Archived lists") {
    NavigationStack {
        ArchivedListsView()
    }
    .environment(\.listService, ListService(
        repository: MockListRepository(includeAllScenarios: true),
        dataStore: ListDataStore()
    ))
}
