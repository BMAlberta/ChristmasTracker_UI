//
//  ListDetailView+Actions.swift
//  ChristmasTracker
//
//  LST1-6c: the list actions of the detail screen (archive, remove member, leave, Try Again of a failed
//  action) and the record purchase finish with its refresh. Moved out of ListDetailView.swift; no change of
//  behaviour. Errors stay in the screen's own banner.
//

import SwiftUI

extension ListDetailView {

    func archiveList() async {
        actionBanner = nil
        do {
            try await listService.deleteList(id: listId)
            // A failed follow-up reload is no longer published: the archive itself succeeded.
            dismiss()
        } catch is CancellationError {
            return
        } catch {
            hold(error, for: .archiveList)
        }
    }

    func removeMember(userId: String) async {
        actionBanner = nil
        do {
            try await listService.removeMember(listId: listId, userId: userId)
        } catch is CancellationError {
            return
        } catch {
            hold(error, for: .removeMember(userId: userId))
        }
    }

    /// Removes the co-owner (the Remove on the co-owner row of the members sheet). The service refetches the
    /// detail, so the row goes away on success; a failure stays in the banner.
    func removeCoOwner() async {
        actionBanner = nil
        do {
            try await listService.removeCoOwner(listId: listId)
        } catch is CancellationError {
            return
        } catch {
            hold(error, for: .removeCoOwner)
        }
    }

    /// Leaves the list as the signed-in user. The detail screen pops when the service reports
    /// the list gone.
    func leaveList() async {
        actionBanner = nil
        guard let userId = authenticationService.currentUser?.id else {
            failedAction = nil
            return
        }
        do {
            try await listService.leaveList(id: listId, userId: userId)
        } catch is CancellationError {
            return
        } catch {
            hold(error, for: .leaveList)
        }
    }

    /// Keeps a thrown mutation error in this screen's own banner; nil for an ended session.
    private func hold(_ error: Error, for action: FailedAction) {
        failedAction = action
        actionBanner = MutationBanner.state(for: (error as? ListError) ?? .server)?.usingRetryWording()
    }

    func retryFailedAction() async {
        switch failedAction {
        case .archiveList: await archiveList()
        case .leaveList: await leaveList()
        case .removeMember(let userId): await removeMember(userId: userId)
        case .removeCoOwner: await removeCoOwner()
        case nil: break
        }
    }

    // MARK: - Record purchase

    /// The sheet closes in every case. A recorded purchase shows the toast (success only; an error stays in
    /// the sheet's banner) and refreshes the screens (the server decides what changed); the scroll position
    /// is untouched because the screen updates in place. A 404 means the item is gone, so the items are
    /// fetched again.
    func handleRecordPurchaseFinish(_ finish: RecordPurchaseFinish, item: ListItem) {
        sheet = nil
        switch finish {
        case .recorded:
            toast.show(RecordPurchaseQuickCopy.toastMessage)
            Task { await refreshAfterPurchase(item) }
        case .checkItem:
            Task { await refreshAfterPurchase(item) }
        case .itemGone:
            Task { await refetchItems() }
        case .cancelled:
            break
        }
    }

    /// Runs the purchase refresh plan in order, then the budget (spending was marked stale; the load is forced
    /// like a pull so the limit state is current). A failed refresh never turns the recorded purchase into an
    /// error: the screen's own banners apply.
    private func refreshAfterPurchase(_ item: ListItem) async {
        let runner = PurchaseRefreshRunner(
            itemService: itemService,
            listService: listService,
            spendingCaches: spendingCacheInvalidator
        )
        await runner.runAfterPurchase(itemId: item.id, listId: item.listId)
        await loadBudget(reason: .pull)
    }
}
