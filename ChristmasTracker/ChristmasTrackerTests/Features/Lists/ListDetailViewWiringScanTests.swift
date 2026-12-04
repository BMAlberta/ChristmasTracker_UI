//
//  ListDetailViewWiringScanTests.swift
//  ChristmasTrackerTests
//
//  LST1-6c: source scans of the wired list detail screen (`ListDetailView`) and its temporary menu sheet.
//  The screen renders the body from the content model, hides the system navigation bar (the header has its own
//  back), has no navigation title, takes the item view from the environment store (injected by the app),
//  reaches the budget through the stats service, keeps a toast presenter ready for LST1-8, shows the stale
//  banner in the body's banner slot with its identifiers, and offers only the menu rows the view state gives.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail view wiring scan Tests")
struct ListDetailViewWiringScanTests {

    private let screen = "Features/Lists/Views/ListDetailView.swift"
    // LST1-7: the temporary ListDetailMenuSheet became ListActionsSheet; the members sheet is its own view.
    private let menu = "Features/Lists/Views/ListActionsSheet.swift"
    private let membersSheetFile = "Features/Lists/Views/ListMembersSheet.swift"
    private let banners = "Features/Lists/Views/ListDetailBannersView.swift"
    private let app = "ChristmasTrackerApp.swift"

    private func code(_ path: String) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source(path), "missing \(path)")
        return ItemSourceScan.codeOnly(source)
    }

    @Test("The screen renders ListDetailBody from ListDetailScreenContent and replaces the old cards")
    func rendersTheBody() throws {
        let source = try code(screen)
        #expect(source.contains("ListDetailBody("))
        #expect(source.contains("ListDetailScreenContent("))
        #expect(source.contains("ListDetailSkeleton()"))
        #expect(!source.contains("LoadingView("), "the loading skeleton replaces LoadingView")
        for retired in ["ListCountsView", "ListBadge", "ItemsSectionView", "ListDetailState(", "headerCard", "statsCard"] {
            #expect(!source.contains(retired), "the old screen's \(retired) is still used")
        }
    }

    @Test("The system navigation bar is hidden and there is no navigation title")
    func hidesTheNavigationBar() throws {
        let source = try code(screen)
        #expect(source.contains(".toolbar(.hidden, for: .navigationBar)"))
        // The members sheet has its own navigation stack and title; the main screen must not.
        let mainScreen = source.components(separatedBy: "private func membersSheet").first ?? source
        #expect(!mainScreen.contains(".navigationTitle("))
        #expect(!mainScreen.contains(".navigationBarTitleDisplayMode"))
    }

    @Test("The item view comes from the environment store and is saved through it")
    func itemViewStore() throws {
        let source = try code(screen)
        #expect(source.contains("@Environment(\\.listItemViewModeStore)"))
        #expect(source.contains("viewModeStore.set("))
        #expect(!source.contains("UserDefaults"))
        let appSource = try code(app)
        #expect(appSource.contains("UserDefaultsListItemViewModeStore()"))
        #expect(appSource.contains(".environment(\\.listItemViewModeStore, listItemViewModeStore)"))
    }

    @Test("The budget comes from the stats service for the sighted view only and a toast presenter is ready")
    func budgetAndToast() throws {
        let source = try code(screen)
        #expect(source.contains("statsService.listDetailBudget(for: detail"))
        #expect(source.contains("ToastPresenter()"))
        #expect(source.contains(".toast(toast)"))
    }

    @Test("The stale banner and its Retry carry the list identifiers, in the body's banner slot")
    func staleBanner() throws {
        let banner = try code(banners)
        #expect(banner.contains("\"list.banner.stale\""))
        #expect(banner.contains("\"list.banner.retry\""))
        let source = try code(screen)
        #expect(source.contains("banner: {"))
        #expect(source.contains("ListDetailBannersView("))
    }

    // LST1-6c fix round: ListDetailView.swift was split (W1) into the screen, +Actions and +Sheets.
    private let actions = "Features/Lists/Views/ListDetailView+Actions.swift"
    private let sheets = "Features/Lists/Views/ListDetailView+Sheets.swift"

    @Test("The split screen files stay under the size limits")
    func fileSizes() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        for path in [screen, actions, sheets, menu, membersSheetFile] {
            let lines = try #require(tree.source(path), "missing \(path)").split(separator: "\n", omittingEmptySubsequences: false).count
            #expect(lines < 400, "\(path) has \(lines) lines")
        }
    }

    @Test("The members sheet repeats the screen's action banner so a failed remove or leave is seen (F2)")
    func membersSheetShowsTheActionBanner() throws {
        // LST1-7: the banner is drawn by ListMembersSheet, fed by the screen's own action banner state.
        let source = try code(sheets)
        let region = source.components(separatedBy: "func membersSheet").last ?? ""
        #expect(region.contains("actionBanner: actionBanner"))
        #expect(region.contains("retryFailedAction()"))
        let sheet = try code(membersSheetFile)
        #expect(sheet.contains("if let actionBanner"))
        #expect(sheet.contains("InlineErrorBanner("))
        #expect(sheet.contains("\"members.actionBanner\""))
        #expect(try code(screen).contains("actionBanner: actionBanner"), "the screen keeps its own banner")
    }

    @Test("Items that failed to load with nothing cached are unavailable, not empty (F1)")
    func itemsUnavailableIsWired() throws {
        let source = try code(screen)
        #expect(source.contains("ListDetailItemsAvailability.make("))
        #expect(source.contains("itemsUnavailable: itemsAvailability == .unavailable"))
    }

    @Test("Pull to refresh forces the budget and a session change clears it (F5, W5)")
    func pullAndSessionBudget() throws {
        let source = try code(screen)
        #expect(source.contains("loadBudget(reason: .pull)"))
        #expect(source.contains("budget = nil"))
        #expect(source.contains("old == .edit"))
        let service = try code("Features/Statistics/Services/StatsService+ListDetailBudget.swift")
        #expect(service.contains("reason == .pull"))
        #expect(service.contains("refresh(year: detail.year"))
        #expect(service.contains("restoreLoadFailure("))
    }

    // LST1-7: the old test pinned the two confirmationDialog calls attached to the menu's triggers
    // (ListArchiveConfirmation, LeaveListConfirmation). Now the actions sheet only hands over: the confirmations
    // are sheets of the one sheet enum with the ListDestructiveCopy texts, and the members sheet has no Leave.
    @Test("The actions sheet offers only the rows of the view state and hands over to confirmation sheets")
    func menuRows() throws {
        let source = try code(sheets)
        #expect(source.contains("actions.menuRows"))
        let menuSource = try code(menu)
        for row in [".editList", ".members", ".archive", ".leave"] {
            #expect(menuSource.contains("case \(row)"), "the menu does not handle \(row)")
        }
        #expect(!menuSource.contains(".confirmationDialog("), "the actions sheet must not present a dialog itself")
        #expect(!menuSource.contains(".sheet("), "the actions sheet must not present a sheet itself")
        #expect(source.contains("ListDestructiveCopy.archive(listName:"))
        #expect(source.contains("ListDestructiveCopy.leave(listName:"))
        #expect(source.contains("sheet = .archiveConfirmation"))
        #expect(source.contains("sheet = .leaveConfirmation"))
        #expect(source.contains("DestructiveConfirmationSheet("))
        #expect(!menuSource.contains("myRole"))
        let screenSource = try code(screen)
        #expect(screenSource.contains("case archiveConfirmation"))
        #expect(screenSource.contains("case leaveConfirmation"))
    }

    // LST1-8: the old test pinned `RecordPurchaseView(item: item` on the list screen. Buy now presents the quick
    // sheet (the old view stays for Item detail and Add item, pinned by RecordPurchaseQuickSheetScanTests) and the
    // refresh, the budget reload and the toast all run on `.recorded`.
    @Test("Buy presents the quick record purchase sheet and refreshes through the purchase refresh runner")
    func buyUsesTheQuickSheet() throws {
        let sheetSource = try code(sheets)
        #expect(sheetSource.contains("RecordPurchaseQuickSheet("))
        #expect(!sheetSource.contains("RecordPurchaseView("), "the list screen still presents the old form")
        #expect(sheetSource.contains("handleRecordPurchaseFinish(finish, item: item)"))
        let source = try code(actions)
        #expect(source.contains("PurchaseRefreshRunner("))
        #expect(source.contains("runAfterPurchase("))
    }

    @Test("A recorded purchase shows the toast once, forces the budget reload, and only success shows a toast")
    func recordedShowsTheToastAndReloadsTheBudget() throws {
        let source = try code(actions)
        let finish = try #require(ItemSourceScan.braceBody(after: "func handleRecordPurchaseFinish", in: source))
        #expect(finish.components(separatedBy: "toast.show(").count - 1 == 1, "exactly one toast, on .recorded")
        let recorded = try #require(finish.range(of: "case .recorded:"), "no .recorded case")
        let toast = try #require(finish.range(of: "toast.show(RecordPurchaseQuickCopy.toastMessage)"))
        let itemGone = try #require(finish.range(of: "case .itemGone:"))
        #expect(recorded.lowerBound < toast.lowerBound && toast.lowerBound < itemGone.lowerBound)
        let refresh = try #require(ItemSourceScan.braceBody(after: "func refreshAfterPurchase", in: source))
        #expect(refresh.contains("loadBudget(reason: .pull)"), "the budget reload is forced, as the pull does")
        #expect(!source.contains("logError") && !source.contains("LogError"))
    }
}
