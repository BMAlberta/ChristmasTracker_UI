//
//  ListDetailView.swift
//  ChristmasTracker
//
//  Created by Brian Alberta on 2/13/26.
//
//  LST1-6c / spec 02: the list detail screen. It loads the detail and the items (the load policy, the
//  stale and action banners and the dismissal when the list is gone are unchanged), composes the screen
//  content model and renders `ListDetailBody`. The system navigation bar is hidden: the header has its own
//  back button. The menu and the Buy button reach the existing edit, members, archive, leave and record
//  purchase flows (the Buy button opens the quick record-purchase sheet, LST1-8). The actions
//  and the purchase refresh are in ListDetailView+Actions.swift, the sheets in ListDetailView+Sheets.swift.
//

import SwiftUI

struct ListDetailView: View {
    let listId: String
    @Environment(\.listService) var listService
    @Environment(\.dismiss) var dismiss
    @Environment(\.itemService) var itemService
    @Environment(\.statsService) var statsService
    @Environment(\.spendingCacheInvalidator) var spendingCacheInvalidator
    @Environment(\.authenticationService) var authenticationService
    @Environment(\.dateProvider) var dateProvider
    @Environment(\.personHueAssigner) var hueAssigner
    @Environment(\.listItemViewModeStore) var viewModeStore

    @State var sheet: ListSheet?
    @State var selectedItemId: String?
    @State var actionBanner: InlineErrorBannerState?
    @State var failedAction: FailedAction?
    @State var showsAddMember = false
    @State var membersDialog = ConfirmationPresentation<MembersDialogTarget>.idle
    @State var refreshFailure: ListError?
    @State var dismissed = DismissedLoads()
    @State var budget: ListDetailBudget?
    @State var chosenViewMode: ListItemViewMode?
    @State var itemsSettled = false
    /// LST1-8: shows "Purchase recorded" after the quick sheet records (success only; errors stay in the sheet).
    @State var toast = ToastPresenter()

    /// The action whose failure is shown in the banner, so Try Again repeats that action.
    enum FailedAction {
        case archiveList
        case leaveList
        case removeMember(userId: String)
        case removeCoOwner
    }

    /// The one sheet of this screen. The actions, members, edit and confirmation sheets replace each other in
    /// place: a sheet never presents another sheet to hand over.
    enum ListSheet: Identifiable, Equatable {
        case menu
        case edit
        case members
        case archiveConfirmation
        case leaveConfirmation
        case addItem
        case buy(ListItem)

        var id: String {
            switch self {
            case .menu: "menu"
            case .edit: "edit"
            case .members: "members"
            case .archiveConfirmation: "archiveConfirmation"
            case .leaveConfirmation: "leaveConfirmation"
            case .addItem: "addItem"
            case .buy(let item): "buy-" + item.id
            }
        }
    }

    /// The loaded detail, only when it belongs to this screen's list. A previous list's data
    /// is never shown while this list loads.
    var currentDetail: ListDetail? {
        guard let detail = listService.currentListDetail, detail.id == listId else { return nil }
        return detail
    }

    var body: some View {
        observing(lifecycle(navigating(content(detail: currentDetail).background(Color.backgroundPrimaryColor))))
    }

    private func navigating(_ view: some View) -> some View {
        view
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(item: $selectedItemId) { itemId in
                if let detail = currentDetail {
                    ItemDetailView(itemId: itemId, context: ItemListContext(detail: detail))
                }
            }
            .sheet(item: $sheet) { sheet in
                sheetContent(sheet)
            }
            .toast(toast)
    }

    private func observing(_ view: some View) -> some View {
        view
            .onChange(of: listService.goneListId) { _, goneId in
                // This list is gone: leave. The service has already dropped it.
                if ListScreenExit.shouldDismissDetail(goneListId: goneId, openListId: listId) {
                    resetMembersState()
                    sheet = nil
                    dismiss()
                }
            }
            .onChange(of: rosterTargets) { _, targets in
                membersDialog = membersDialog.targetsChanged(existing: targets)
            }
            .onChange(of: listService.sessionGeneration) {
                resetMembersState()
                budget = nil
            }
            .onChange(of: sheet) { old, shown in
                if shown != .members { resetMembersState() }
                // The Edit list sheet closed: the list may have changed, so read the budget again.
                if old == .edit, shown == nil { Task { await loadBudget(reason: .appear) } }
            }
            .onChange(of: loadPresentation.leavesScreen) { _, leaves in
                if leaves { dismiss() }
            }
    }

    private func lifecycle(_ view: some View) -> some View {
        view
            .refreshable {
                // SwiftUI cancels a pull's task when the screen re-renders while it runs, and the cancelled
                // fetches then report nothing (found in the LST1-6c fix round: no stale banner after a failed
                // pull). The fetches run in an unstructured task so the pull always finishes.
                await Task { await refresh() }.value
            }
            .task {
                await load()
            }
            .onDisappear {
                resetMembersState()
                refreshFailure = nil
                dismissed.reset()
                actionBanner = nil
                failedAction = nil
                itemsSettled = false
                listService.clearDetailLoadFailure(forListId: listId)
                itemService.clearListLoadError()
            }
    }

    // MARK: - Content

    /// ONE policy call for the detail load, the detail refresh and the items load of this screen.
    var loadPresentation: ScreenLoadPresentation {
        ListDetailLoadState.make(
            hasDetail: currentDetail != nil,
            detailFailure: listService.detailLoadFailure(forListId: listId),
            refreshFailure: refreshFailure,
            itemsFailure: itemService.listLoadError,
            dismissed: dismissed
        )
    }

    /// Items render only under the list they were loaded for.
    var scopedItems: [ListItem] {
        ListItemsScope.itemsToShow(itemService.items, currentListId: itemService.currentListId, listId: listId)
    }

    /// True until the first items load of this visit has ended, so an empty list is not flashed first.
    private var itemsPending: Bool {
        !itemsSettled && scopedItems.isEmpty && itemService.listLoadError == nil
    }

    /// F1: a failed items load with nothing cached must not read as an empty list.
    private var itemsAvailability: ListDetailItemsAvailability {
        ListDetailItemsAvailability.make(itemsLoadFailed: itemService.listLoadError != nil, hasItems: !scopedItems.isEmpty)
    }

    private var viewMode: ListItemViewMode {
        chosenViewMode ?? viewModeStore.mode
    }

    @ViewBuilder
    private func content(detail: ListDetail?) -> some View {
        if let detail, !itemsPending {
            detailContent(detail: detail)
        } else if detail == nil, !listService.isLoadingDetail, let fullError = loadPresentation.fullError {
            FullErrorStateView(
                state: FullErrorState(what: "this list", banner: fullError),
                onRetry: { Task { await retry(fullError.retryTargets) } }
            )
            .safeAreaInset(edge: .top) { backRow }
        } else {
            ScrollView {
                ListDetailSkeleton()
                    .padding(.horizontal, AppSpacing.lg)
            }
            .safeAreaInset(edge: .top) { backRow }
        }
    }

    /// The way out of the loading and error states, which have no header of their own.
    private var backRow: some View {
        HStack {
            CircleIconButton(iconName: AppIcons.back, label: "Back to Lists") { dismiss() }
                .accessibilityIdentifier("list.back")
            Spacer()
        }
        .padding(.horizontal, AppSpacing.lg)
        .padding(.vertical, AppSpacing.sm)
    }

    private func detailContent(detail: ListDetail) -> some View {
        ListDetailBody(
            content: screenContent(detail: detail),
            recipientName: detail.recipient.displayName,
            hue: hueAssigner.hue(forPersonID: detail.recipient.id),
            viewMode: viewMode,
            onSelectViewMode: { mode in
                chosenViewMode = mode
                viewModeStore.set(mode)
            },
            onBack: { dismiss() },
            onMenu: { sheet = .menu },
            onAdd: { sheet = .addItem },
            onOpenItem: { selectedItemId = $0 },
            onBuy: { itemId in
                if let item = scopedItems.first(where: { $0.id == itemId }) { sheet = .buy(item) }
            },
            itemsUnavailable: itemsAvailability == .unavailable,
            banner: { banners }
        )
    }

    /// The load banners (stale data with Retry, merged Try Again) and this screen's action banner.
    var banners: some View {
        ListDetailBannersView(
            loadBanners: loadPresentation.banners,
            itemsAvailability: itemsAvailability,
            actionBanner: actionBanner,
            onRetryLoad: { targets in Task { await retry(targets) } },
            onDismissLoad: { targets in dismissed.dismiss(targets) },
            onRetryAction: { Task { await retryFailedAction() } },
            onDismissAction: { actionBanner = nil; failedAction = nil }
        )
    }

    func screenContent(detail: ListDetail) -> ListDetailScreenContent {
        ListDetailScreenContent(
            detail: detail,
            items: scopedItems,
            budget: budget,
            currentUserID: authenticationService.currentUser?.id,
            currentYear: dateProvider.calendar.component(.year, from: dateProvider.now),
            currencyCode: DashboardDefaults.currencyCode,
            locale: .current
        )
    }

    // MARK: - Loading

    private func load() async {
        actionBanner = nil
        refreshFailure = nil
        dismissed.reset()
        await listService.loadListDetail(id: listId, reason: .appear)
        await itemService.loadItems(listId: listId, reason: .appear)
        itemsSettled = true
        await loadBudget(reason: .appear)
    }

    /// Pull to refresh: always fetches the detail and the items, and forces the budget for a sighted list.
    private func refresh() async {
        dismissed.reset()
        refreshFailure = nil
        listService.clearDetailLoadFailure(forListId: listId)
        refreshFailure = await listService.refreshListDetail(id: listId, reason: .pull)
        switch ListDetailRefresh.itemsStep(currentItemsListId: itemService.currentListId, listId: listId) {
        case .refresh: await itemService.refreshItems(reason: .pull)
        case .load: await itemService.loadItems(listId: listId, reason: .pull)
        }
        await loadBudget(reason: .pull)
    }

    /// The list's budget for the limit state; nil (no limit state) for a blind view or when stats fail.
    func loadBudget(reason: RefreshReason) async {
        guard let detail = currentDetail else { return }
        budget = await statsService.listDetailBudget(for: detail, reason: reason)
    }

    /// Try Again of a load banner: the forced fetch of every source the banner names.
    private func retry(_ targets: [LoadSource]) async {
        dismissed.reset(targets)
        if targets.contains(.listDetail) { await refetchDetail() }
        if targets.contains(.items) { await refetchItems() }
    }

    /// A forced fetch of the detail; a first load when nothing is cached yet.
    private func refetchDetail() async {
        refreshFailure = nil
        listService.clearDetailLoadFailure(forListId: listId)
        if currentDetail == nil {
            await listService.loadListDetail(id: listId)
        } else {
            refreshFailure = await listService.refreshListDetail(id: listId)
        }
    }

    /// A forced fetch of the items; a first load when the item service does not hold this list.
    func refetchItems() async {
        switch ListDetailRefresh.itemsStep(currentItemsListId: itemService.currentListId, listId: listId) {
        case .refresh: await itemService.refreshItems()
        case .load: await itemService.loadItems(listId: listId)
        }
    }

    // MARK: - Members

    /// The ONE roster source of the members sheet: the sheet draws it, the dialog targets and the confirm path
    /// read it, so a Remove shown in the sheet can never confirm into nothing.
    func membersContent(detail: ListDetail) -> ListMembersSheetContent {
        ListMembersSheetContent(detail: detail, currentUserID: authenticationService.currentUser?.id)
    }

    /// The dialog targets that still exist: the Removes the sheet draws (one per removable member, the co-owner's).
    private var rosterTargets: Set<MembersDialogTarget> {
        guard let detail = currentDetail else { return [] }
        let content = membersContent(detail: detail)
        var targets = Set(content.removableMemberIDs.map { MembersDialogTarget.removeMember(userId: $0) })
        if content.hasCoOwnerRemove { targets.insert(.removeCoOwner) }
        return targets
    }

    /// Closes the members dialog and the Add a member sheet together (the sheet left, the list is gone, the session changed).
    private func resetMembersState() {
        membersDialog = membersDialog.reset()
        showsAddMember = false
    }

    /// Runs the confirmed removal of the members sheet (a member or the co-owner).
    func confirmMembersDialog(_ target: MembersDialogTarget) {
        guard rosterTargets.contains(target) else {
            membersDialog = membersDialog.reset()
            return
        }
        let result = membersDialog.confirmed(target)
        membersDialog = result.presentation
        switch result.run {
        case .removeMember(let userId):
            Task { await removeMember(userId: userId) }
        case .removeCoOwner:
            Task { await removeCoOwner() }
        case nil:
            break
        }
    }
}

#Preview("Owner of a child list") {
    NavigationStack {
        ListDetailView(listId: MockListData.ownerOfChildList.id)
            .environment(\.listService, ListService(
                repository: MockListRepository(),
                dataStore: ListDataStore()
            ))
    }
}

#Preview("Archived list") {
    NavigationStack {
        ListDetailView(listId: MockListData.archivedList.id)
            .environment(\.listService, ListService(
                repository: MockListRepository(includeAllScenarios: true),
                dataStore: ListDataStore()
            ))
    }
}

#Preview("Owner of a self list") {
    NavigationStack {
        ListDetailView(listId: MockListData.blindOwnerOfSelfList.id)
            .environment(\.listService, ListService(
                repository: MockListRepository(),
                dataStore: ListDataStore()
            ))
    }
}
