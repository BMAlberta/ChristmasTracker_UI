//
//  ListDetailView+Sheets.swift
//  ChristmasTracker
//
//  LST1-6c: the sheets of the list detail screen (menu, edit, members, add item, record purchase). Moved out
//  of ListDetailView.swift; no change of behaviour except that the members sheet now also shows the screen's
//  action banner (a failed remove member or leave must be seen while the sheet covers the screen).
//

import SwiftUI

extension ListDetailView {

    @ViewBuilder
    func sheetContent(_ sheet: ListSheet) -> some View {
        if let detail = currentDetail {
            switch sheet {
            case .menu:
                menuSheet(detail: detail)
            case .edit:
                EditListView(list: detail)
            case .members:
                membersSheet(detail: detail)
            case .addItem:
                AddItemView(listId: listId, context: ItemListContext(detail: detail))
            case .buy(let item):
                RecordPurchaseView(item: item, context: ItemListContext(detail: detail), onFinish: { finish in
                    handleRecordPurchaseFinish(finish, item: item)
                })
            }
        }
    }

    private func menuSheet(detail: ListDetail) -> some View {
        ListDetailMenuSheet(
            rows: screenContent(detail: detail).actions.menuRows,
            isMutating: listService.isMutating,
            onEdit: { sheet = .edit },
            onMembers: { sheet = .members },
            onArchive: { sheet = nil; Task { await archiveList() } },
            onLeave: { sheet = nil; Task { await leaveList() } },
            onClose: { sheet = nil }
        )
    }

    func membersSheet(detail: ListDetail) -> some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppSpacing.md) {
                    // The action banner is also drawn here: the sheet covers the screen's own banner.
                    if let actionBanner {
                        InlineErrorBanner(
                            state: actionBanner,
                            onTryAgain: { Task { await retryFailedAction() } },
                            onDismiss: { self.actionBanner = nil; failedAction = nil }
                        )
                        .accessibilityIdentifier("members.actionBanner")
                    }
                    membersSection(detail: detail)
                }
                .padding(EdgeInsets.appScreenPadding)
            }
            .background(Color.backgroundPrimaryColor)
            .navigationTitle("Members")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { sheet = nil }
                }
            }
            .sheet(isPresented: $showsAddMember) {
                AddMemberView(listId: listId)
            }
        }
    }
}
