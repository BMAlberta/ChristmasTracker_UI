//
//  ListDetailView+Sheets.swift
//  ChristmasTracker
//
//  The sheets of the list detail screen: the List actions sheet, the Members sheet (LST1-7), the Archive and
//  Leave confirmation sheets (LST1-7), edit, add item and record purchase. They are one `sheet(item:)` enum, so
//  the actions sheet hands over to a confirmation in place (a sheet never presents another sheet to do it).
//  The members sheet repeats the screen's action banner (a failed remove must be seen while the sheet covers
//  the screen).
//

import SwiftUI

extension ListDetailView {

    @ViewBuilder
    func sheetContent(_ shown: ListSheet) -> some View {
        if let detail = currentDetail {
            switch shown {
            case .menu:
                actionsSheet(detail: detail)
            case .edit:
                EditListView(list: detail)
            case .members:
                membersSheet(detail: detail)
            case .archiveConfirmation:
                confirmationSheet(
                    ListDestructiveCopy.archive(listName: detail.name, recipientName: detail.recipient.displayName),
                    idPrefix: "menu.archive"
                ) {
                    sheet = nil
                    Task { await archiveList() }
                }
            case .leaveConfirmation:
                confirmationSheet(ListDestructiveCopy.leave(listName: detail.name), idPrefix: "menu.leave") {
                    sheet = nil
                    Task { await leaveList() }
                }
            case .addItem:
                AddItemView(
                    listId: listId, context: ItemListContext(detail: detail),
                    recipientName: detail.recipientName, listTitle: detail.name,
                    onPurchaseCancelled: { toast.show(ItemFormCopy.purchaseCancelledToast) }
                )
            case .buy(let item):
                RecordPurchaseQuickSheet(
                    item: item,
                    context: ItemListContext(detail: detail),
                    recipientName: detail.recipient.displayName,
                    onFinish: { finish in handleRecordPurchaseFinish(finish, item: item) }
                )
            }
        }
    }

    private func actionsSheet(detail: ListDetail) -> some View {
        ListActionsSheet(
            rows: screenContent(detail: detail).actions.menuRows,
            isMutating: listService.isMutating,
            onEdit: { sheet = .edit },
            onMembers: { sheet = .members },
            onArchive: { sheet = .archiveConfirmation },
            onLeave: { sheet = .leaveConfirmation }
        )
    }

    private func confirmationSheet(
        _ copy: ListDestructiveCopy, idPrefix: String, onConfirm: @escaping () -> Void
    ) -> some View {
        DestructiveConfirmationSheet(
            title: copy.title, message: copy.message,
            confirmTitle: copy.confirmTitle, cancelTitle: copy.cancelTitle,
            idPrefix: idPrefix, isBusy: listService.isMutating,
            onConfirm: onConfirm,
            onCancel: { sheet = nil }
        )
    }

    func membersSheet(detail: ListDetail) -> some View {
        ListMembersSheet(
            content: membersContent(detail: detail),
            hue: { hueAssigner.hue(forPersonID: $0) },
            isMutating: listService.isMutating,
            dialog: membersDialog,
            actionBanner: actionBanner,
            onRetryAction: { Task { await retryFailedAction() } },
            onDismissBanner: { actionBanner = nil; failedAction = nil },
            onRequest: { membersDialog = membersDialog.requesting($0) },
            onCancel: { membersDialog = membersDialog.cancelled() },
            onConfirm: { confirmMembersDialog($0) },
            onAdd: { showsAddMember = true },
            onClose: { sheet = nil }
        )
        .sheet(isPresented: $showsAddMember) {
            AddMemberView(listId: listId)
        }
    }
}
