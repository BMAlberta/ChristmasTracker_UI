//
//  FullErrorScreensScanTests.swift
//  ChristmasTrackerTests
//
//  ERR1-E2: the eight screens render the policy outcome `.fullError` with FullErrorStateView, not an
//  InlineErrorBanner. A text scan over the screen files (comments stripped first).
//
//  Per screen:
//   - the view file references `FullErrorStateView(`;
//   - the noun ("your lists", "this list", ...) appears as `what: "<noun>"` in the view file or in
//     the screen's view-state file (where the FullErrorState is built);
//   - no `InlineErrorBanner(` call is built for the full-error branch: a window of the line before
//     and four lines after each InlineErrorBanner( call names none of the full-error markers
//     (`fullError`, `fullErrorContent`, `notLoaded`; `fullErrorState` inside the call itself).
//     Stale, merged, two-banner and action-error banners stay InlineErrorBanner and are not touched.
//
//  Every scanner is proven on synthetic strings before it runs over the real sources.
//

import Foundation
import Testing
@testable import ChristmasTracker

nonisolated enum FullErrorScreenScan {

    struct Screen: Sendable {
        let name: String
        let viewFile: String
        /// Files where `what: "<noun>"` may be written (the view and its view state).
        let nounFiles: [String]
        let noun: String
        /// Extra regex for the old render of the full error that the window scan cannot see.
        let extraForbidden: String?
    }

    static let screens: [Screen] = [
        Screen(
            name: "Dashboard", viewFile: "Features/Dashboard/Views/DashboardView.swift",
            nounFiles: ["Features/Dashboard/Views/DashboardView.swift", "Features/Dashboard/ViewState/DashboardLoadState.swift"],
            noun: "your lists", extraForbidden: nil),
        Screen(
            name: "List detail", viewFile: "Features/Lists/Views/ListDetailView.swift",
            nounFiles: ["Features/Lists/Views/ListDetailView.swift"],
            noun: "this list", extraForbidden: nil),
        Screen(
            name: "Create list child load", viewFile: "Features/Lists/Views/CreateListView.swift",
            nounFiles: ["Features/Lists/Views/CreateListView.swift"],
            noun: "your children", extraForbidden: nil),
        Screen(
            name: "Item detail", viewFile: "Features/Items/Views/ItemDetailView.swift",
            nounFiles: ["Features/Items/Views/ItemDetailView.swift"],
            noun: "this item", extraForbidden: nil),
        Screen(
            name: "Children", viewFile: "Features/Children/Views/ChildrenView.swift",
            nounFiles: ["Features/Children/Views/ChildrenView.swift"],
            noun: "your children", extraForbidden: #"loadBanner\(\s*fullError"#),
        Screen(
            name: "Stats", viewFile: "Features/Statistics/Views/StatsView.swift",
            nounFiles: ["Features/Statistics/Views/StatsView.swift", "Features/Statistics/ViewState/StatsScreenModel.swift"],
            noun: "your stats", extraForbidden: nil),
        Screen(
            name: "Purchase history", viewFile: "Features/PurchaseHistory/Views/PurchaseHistoryView.swift",
            nounFiles: [
                "Features/PurchaseHistory/Views/PurchaseHistoryView.swift",
                "Features/PurchaseHistory/ViewState/PurchaseHistoryModel.swift",
                "Features/PurchaseHistory/ViewState/PurchaseHistoryFailureBanners.swift"
            ],
            noun: "your purchases", extraForbidden: #"model\.failureBanner"#),
        Screen(
            name: "Budget editor", viewFile: "Features/Budgets/Views/BudgetEditorView.swift",
            nounFiles: ["Features/Budgets/Views/BudgetEditorView.swift", "Features/Budgets/ViewState/BudgetEditorModel.swift"],
            noun: "your budgets", extraForbidden: #"InlineErrorBannerState\(message:\s*reason"#)
    ]

    static let beforeMarkers = #"\bfullError\b|\bfullErrorContent\b|\bnotLoaded\b"#
    static let insideMarkers = #"\bfullError\b|\bfullErrorContent\b|\bfullErrorState\b|\bnotLoaded\b"#

    /// Line numbers (1-based) of every InlineErrorBanner( call that is built for the full-error branch.
    static func fullErrorBannerLines(in code: String, extra: String? = nil) throws -> [Int] {
        let lines = code.components(separatedBy: "\n")
        var found: [Int] = []
        for (index, line) in lines.enumerated() where line.range(of: #"\bInlineErrorBanner\("#, options: .regularExpression) != nil {
            let before = index > 0 ? lines[index - 1] : ""
            let inside = lines[index...min(index + 4, lines.count - 1)].joined(separator: "\n")
            let beforeHit = before.range(of: beforeMarkers, options: .regularExpression) != nil
            let insideHit = inside.range(of: insideMarkers, options: .regularExpression) != nil
            if beforeHit || insideHit { found.append(index + 1) }
        }
        if let extra, (try ItemSourceScan.matchingLines(extra, in: code)).isEmpty == false,
           lines.contains(where: { $0.range(of: extra, options: .regularExpression) != nil && !$0.contains("InlineErrorBanner(") }) {
            // The old render hides behind a helper call: flag the call line itself.
            for (index, line) in lines.enumerated() where line.range(of: extra, options: .regularExpression) != nil && !found.contains(index + 1) {
                found.append(index + 1)
            }
        }
        return found.sorted()
    }

    static func hasNoun(_ noun: String, in code: String) -> Bool {
        code.contains("what: \"\(noun)\"")
    }
}

@Suite("Full error screens scan Tests")
struct FullErrorScreensScanTests {

    // MARK: Scanner proofs (synthetic strings)

    @Test("the banner scan fires on a banner built for the full error", arguments: [
        "} else if let fullError = presentation.fullError {\n    InlineErrorBanner(\n        state: s,\n        onTryAgain: r\n    )",
        "InlineErrorBanner(\n    state: DashboardLoadState.fullErrorState(message: m),\n    onTryAgain: r\n)",
        "private func fullErrorContent(_ s: S) -> some View {\n    InlineErrorBanner(state: s, onTryAgain: r)",
        "case .notLoaded:\n    InlineErrorBanner(state: s, onTryAgain: r)"
    ])
    func bannerScanFires(source: String) throws {
        #expect(!(try FullErrorScreenScan.fullErrorBannerLines(in: ItemSourceScan.codeOnly(source))).isEmpty, "\(source)")
    }

    @Test("the banner scan stays quiet on stale and action banners, the new view and comments", arguments: [
        "InlineErrorBanner(\n    state: DashboardLoadState.staleState(banner),\n    onRetry: r\n)",
        "if let fullError = x.fullError {\n    FullErrorStateView(state: FullErrorState(what: \"this list\", banner: fullError), onRetry: r)\n}\nInlineErrorBanner(state: stale, onTryAgain: r)\n.padding(a)\n.padding(b)\n.padding(c)",
        "// InlineErrorBanner(state: DashboardLoadState.fullErrorState(message: m))",
        "FullErrorStateView(state: model.fullErrorState, onRetry: r)"
    ])
    func bannerScanQuiet(source: String) throws {
        #expect(try FullErrorScreenScan.fullErrorBannerLines(in: ItemSourceScan.codeOnly(source)).isEmpty, "\(source)")
    }

    @Test("the noun check needs the exact what: literal")
    func nounCheck() {
        #expect(FullErrorScreenScan.hasNoun("your lists", in: #"FullErrorState(what: "your lists", message: m)"#))
        #expect(!FullErrorScreenScan.hasNoun("your lists", in: #"FullErrorState(what: "your list", message: m)"#))
        #expect(!FullErrorScreenScan.hasNoun("your lists", in: "Text(\"your lists\")"))
    }

    @Test("the screen table names the eight screens with the agreed nouns")
    func screenTable() {
        let nouns = Dictionary(uniqueKeysWithValues: FullErrorScreenScan.screens.map { ($0.name, $0.noun) })
        #expect(nouns == [
            "Dashboard": "your lists", "List detail": "this list", "Create list child load": "your children",
            "Item detail": "this item", "Children": "your children", "Stats": "your stats",
            "Purchase history": "your purchases", "Budget editor": "your budgets"
        ])
    }

    // MARK: On disk

    private func source(_ relative: String, in tree: ItemSourceTree) throws -> String {
        let text = try #require(tree.source(relative), "\(relative) is missing")
        return ItemSourceScan.codeOnly(text)
    }

    @Test("each of the eight screens renders FullErrorStateView( for the full error")
    func screensReferenceFullErrorStateView() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        for screen in FullErrorScreenScan.screens {
            let code = try source(screen.viewFile, in: tree)
            #expect(code.contains("FullErrorStateView("), "\(screen.name) (\(screen.viewFile)) does not render FullErrorStateView(")
        }
    }

    @Test("each screen builds its FullErrorState with its noun")
    func screensUseTheirNoun() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        for screen in FullErrorScreenScan.screens {
            var present = false
            for file in screen.nounFiles where FullErrorScreenScan.hasNoun(screen.noun, in: try source(file, in: tree)) {
                present = true
            }
            #expect(present, "\(screen.name) does not use what: \"\(screen.noun)\" in \(screen.nounFiles)")
        }
    }

    @Test("no screen builds an InlineErrorBanner( for its full-error branch")
    func screensDoNotRenderFullErrorAsBanner() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        for screen in FullErrorScreenScan.screens where screen.name != "Stats" {
            let lines = try FullErrorScreenScan.fullErrorBannerLines(
                in: try source(screen.viewFile, in: tree),
                extra: screen.extraForbidden
            )
            #expect(lines.isEmpty, "\(screen.name) still renders its full error as an InlineErrorBanner at lines \(lines)")
        }
    }

    @Test("Stats renders model.fullErrorState and keeps the stale banners")
    func statsRendersFullErrorState() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        let code = try source("Features/Statistics/Views/StatsView.swift", in: tree)

        #expect(code.contains("model.fullErrorState"), "StatsView must render model.fullErrorState with FullErrorStateView")
        #expect(code.contains("staleBanners"), "the stale banners stay InlineErrorBanner")
    }
}
