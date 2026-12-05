//
//  RecordPurchaseQuickSheetScanTests.swift
//  ChristmasTrackerTests
//
//  LST1-8: text-scan evidence over the quick record-purchase sheet (RecordPurchaseQuickSheet, its form and its
//  budget block): tokens only, the nine identifiers, no floating point on money, no log call or confirmation-answer
//  reference, no dialog, the cranberry fill only in the sheet file (the named exception), the lost-response and
//  expiry wiring carried over from the old form, the size limits, and that Item detail and Add item still present
//  the old RecordPurchaseView. Comments are stripped; string contents are blanked for the "bare" rules.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Record purchase quick sheet scan Tests")
struct RecordPurchaseQuickSheetScanTests {

    private typealias Rules = RecordPurchaseViewRules
    private typealias Scan = PurchaseScreenScan

    private static let sheetPath = "Features/Purchases/Views/RecordPurchaseQuickSheet.swift"
    private static let formPath = "Features/Purchases/Views/RecordPurchaseQuickForm.swift"
    private static let blockPath = "Features/Purchases/Views/RecordPurchaseQuickBudgetBlock.swift"
    private static let viewPaths = [sheetPath, formPath, blockPath]
    private static let copyPaths = [
        "Features/Purchases/ViewState/RecordPurchaseQuickCopy.swift",
        "Features/Purchases/ViewState/QuickBudgetCheckCopy.swift"
    ]

    private func tree(file: String = #filePath) throws -> ItemSourceTree {
        try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
    }

    private func source(_ path: String, file: String = #filePath) throws -> ScreenSource {
        try #require(Scan.load(path, tree: try tree(file: file)), "\(path) is missing")
    }

    private func sources(_ paths: [String]) throws -> [ScreenSource] {
        try paths.map { try source($0) }
    }

    private func describe(_ found: [(String, [String])]) -> String {
        found.map { "\($0.0): \($0.1.joined(separator: ", "))" }.joined(separator: "\n")
    }

    // MARK: Tokens, money, safety

    @Test("The quick sheet files use the DesignSystem tokens: no raw colors, system fonts or numeric spacing")
    func tokensOnly() throws {
        let found = try sources(Self.viewPaths).map { ($0.path, Rules.rawStyleViolations(inBare: $0.bare)) }.filter { !$0.1.isEmpty }
        #expect(found.isEmpty, "\(describe(found))")
    }

    @Test("No Double, Float or String(format:) on money in the sheet, its copy or its model")
    func noFloatingPointMoney() throws {
        let all = try sources(Self.viewPaths + Self.copyPaths + ["Features/Purchases/ViewState/RecordPurchaseModel.swift"])
        let found = all.map { ($0.path, Rules.doubleViolations(inBare: $0.bare)) }.filter { !$0.1.isEmpty }
        #expect(found.isEmpty, "\(describe(found))")
    }

    @Test("No Log call, print or interpolated identifier, and no confirmation-answer reference, in the sheet files")
    func noLoggingAndNoConfirmationAnswer() throws {
        let all = try sources(Self.viewPaths)
        let logs = all.map { ($0.path, Rules.logAndIdentifierViolations(inCode: $0.code)) }.filter { !$0.1.isEmpty }
        #expect(logs.isEmpty, "\(describe(logs))")
        let tokens = all.map { ($0.path, Rules.tokenViolations(inBare: $0.bare)) }.filter { !$0.1.isEmpty }
        #expect(tokens.isEmpty, "\(describe(tokens))")
        for file in all {
            let hits = PurchaseScan.accessibilityTokenViolations(in: file.code)
            #expect(hits.isEmpty, "\(file.path): \(hits)")
        }
    }

    @Test("No Combine, GCD, force unwrap, myRole or legacy purchase name in the sheet files")
    func concurrencyAndSafety() throws {
        for file in try sources(Self.viewPaths) {
            #expect(Rules.combineAndDispatchViolations(inBare: file.bare).isEmpty, "\(file.path)")
            #expect(Rules.forceUnwrapViolations(inBare: file.bare).isEmpty, "\(file.path)")
            #expect(Rules.legacyNameViolations(inBare: file.bare).isEmpty, "\(file.path)")
            #expect(!file.bare.contains("myRole"), "\(file.path)")
        }
    }

    // MARK: Identifiers and behaviour

    @Test("The sheet declares the nine identifiers and the cost error (POLISH1-5)")
    func identifiers() throws {
        let combined = try sources(Self.viewPaths).map(\.code).joined(separator: "\n")
        for id in ["buy.sheet", "buy.quantity", "buy.cost", "buy.more", "buy.submit", "buy.cancel",
                   "buy.warn.confirm", "buy.warn.change", "buy.banner", "buy.cost.error"] {
            #expect(combined.contains("\"\(id)\""), "\(id) is missing")
        }
    }

    @Test("The sheet drives the model in quick mode, titles the primary button from the copy and shows no dialog")
    func quickModeAndCopy() throws {
        let sheet = try source(Self.sheetPath)
        #expect(sheet.bare.contains("asksBeforeOverPurchase: false"), "the sheet must use the model's quick mode")
        #expect(sheet.bare.contains("RecordPurchaseQuickCopy.primaryTitle(canRecord:"))
        #expect(sheet.bare.contains("QuickBudgetCheckCopy("))
        #expect(sheet.bare.contains("appSheetChrome("))
        for file in try sources(Self.viewPaths) {
            #expect(Rules.confirmationDialogCount(inBare: file.bare) == 0, "\(file.path) has a confirmationDialog")
            #expect(Rules.alertViolations(inBare: file.bare).isEmpty, "\(file.path) has an alert")
            #expect(!file.bare.contains("isShowingOverPurchasePrompt"), "\(file.path) uses the dialog state")
            #expect(!file.bare.contains("confirmOverPurchase"), "\(file.path) confirms the dialog")
        }
    }

    @Test("The old form does not use the quick mode, so Item detail and Add item keep the dialog")
    func oldFormKeepsTheDialog() throws {
        let old = try source("Features/Purchases/Views/RecordPurchaseView.swift")
        #expect(!old.bare.contains("asksBeforeOverPurchase"))
        #expect(old.bare.contains("RecordPurchaseModel(item: item, context: context, service: service)"))
    }

    @Test("The budget step is the model's panel (the server's answer), not client arithmetic")
    func budgetStepFromTheServer() throws {
        let sheet = try source(Self.sheetPath)
        #expect(sheet.bare.contains("model.panel"))
        #expect(sheet.bare.contains("model.pendingWarnings"))
        #expect(sheet.bare.contains("model.confirmBudget()"))
        #expect(sheet.bare.contains("model.editDetails()"))
        for file in try sources(Self.viewPaths) {
            #expect(file.bare.range(of: #"\boverage\s*[-+*/<>]|\bbudgetLimit\s*[-+*/<>]|currentSpent\s*[-+*/<>]"#, options: .regularExpression) == nil,
                    "\(file.path) computes budget arithmetic")
        }
    }

    @Test("The lost-response and expired-confirmation wiring of the old form is carried over")
    func lostResponseAndExpiry() throws {
        let combined = try sources(Self.viewPaths).map(\.bare).joined(separator: "\n")
        #expect(combined.contains("onCheckItem"))
        #expect(combined.contains("onRecordAgain"))
        #expect(combined.contains("checkItem()"))
        #expect(combined.contains("await model.recordAgain()"))
        #expect(combined.contains("await model.retry()"))
        #expect(combined.contains("RecordPurchaseExpiredNotice("))
        #expect(combined.contains("model.expiryReached()"))
        #expect(combined.contains("model.expiryDelay"))
        let automatic = (try? ItemSourceScan.matchingLines(#"\.(onChange|onAppear)\([^\n]*(retry|recordAgain)"#, in: combined)) ?? [-1]
        #expect(automatic.isEmpty, "found an automatic retry at \(automatic)")
    }

    @Test("The banner is the standard InlineErrorBanner in the sheet and no toast is shown from the sheet files")
    func errorsInTheBannerNeverAToast() throws {
        let sheet = try source(Self.sheetPath)
        #expect(sheet.bare.contains("InlineErrorBanner("))
        for file in try sources(Self.viewPaths) {
            #expect(!file.bare.contains("toast"), "\(file.path) mentions a toast")
        }
    }

    @Test("The quantity stepper has a minimum of 1 and is announced")
    func quantityStepper() throws {
        let form = try source(Self.formPath)
        #expect(form.bare.contains("in: 1...Int.max"))
        #expect(form.bare.contains("accessibilityValue("))
        #expect(form.bare.contains("AccessibilityNotification.Announcement("))
        #expect(form.bare.contains(".keyboardType(.decimalPad)"))
    }

    // MARK: The cranberry fill

    // POLISH1-5 (B2): the one-file cranberry exemption is gone. Record anyway uses a named variant of the shared
    // button style from the design system and is a plain Button (nothing is deleted). The detail pins of that
    // button live in QuickSheetRecordAnywayScanTests.
    @Test("No file under Features or App paints the cranberry fill, and the quick sheet no longer references the destructive fill")
    func noFillInTheSheetFile() throws {
        let tree = try tree()
        let sheet = try source(Self.sheetPath)
        #expect(!sheet.bare.contains("DestructiveFillButtonStyle"), "the sheet still uses the destructive fill style")
        #expect(!sheet.bare.contains("role: .destructive"), "Record anyway must not carry the destructive role")
        for path in [Self.formPath, Self.blockPath] {
            let file = try source(path)
            #expect(!ListDetailSheetsScanTests.fillsWithCranberry(file.code), "\(path) fills with cranberry")
        }
        var fills: [String] = []
        for url in tree.all {
            let path = tree.relativePath(url)
            guard path.hasPrefix("Features/") || path.hasPrefix("DesignSystem/") || path.hasPrefix("App/") else { continue }
            let text = ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
            if ListDetailSheetsScanTests.fillsWithCranberry(text) { fills.append(path) }
        }
        #expect(!fills.contains(Self.sheetPath), "\(fills)")
        #expect(fills.contains("DesignSystem/Components/DestructiveConfirmationSheet.swift"), "\(fills)")
        let outside = fills.filter {
            $0 != "DesignSystem/Components/DestructiveConfirmationSheet.swift" && !$0.hasPrefix("DesignSystem/Components/")
        }
        #expect(outside.isEmpty, "\(outside)")
    }

    // MARK: Size limits

    @Test("The sheet files are under 400 lines and every function and body is under 40")
    func sizes() throws {
        let tree = try tree()
        for path in Self.viewPaths + Self.copyPaths {
            let text = try #require(tree.source(path), "missing \(path)")
            let lines = text.components(separatedBy: "\n")
            #expect(lines.count < 400, "\(path) has \(lines.count) lines")
            var index = 0
            while index < lines.count {
                let line = lines[index].trimmingCharacters(in: .whitespaces)
                let opensBody = line.contains("func ") || line.hasPrefix("var body") || line.contains("var body:")
                if opensBody, line.contains("{") {
                    var depth = 0
                    var end = index
                    scan: for current in index..<lines.count {
                        for character in lines[current] {
                            if character == "{" { depth += 1 }
                            if character == "}" {
                                depth -= 1
                                if depth == 0 { end = current; break scan }
                            }
                        }
                    }
                    #expect(end - index + 1 < 40, "\(path):\(index + 1) has a body of \(end - index + 1) lines")
                    index = end
                }
                index += 1
            }
        }
    }

    // MARK: Item detail and Add item are untouched

    @Test("Item detail and Add item still present the old record purchase form, not the quick sheet")
    func otherScreensKeepTheOldForm() throws {
        let detail = try source("Features/Items/Views/ItemDetailView.swift")
        #expect(detail.bare.contains("RecordPurchaseView("))
        #expect(!detail.bare.contains("RecordPurchaseQuick"))
        let add = try source("Features/Items/Views/AddItemView.swift")
        #expect(add.bare.contains("RecordPurchaseContent("))
        #expect(!add.bare.contains("RecordPurchaseQuick"))
    }

    @Test("The list screen presents the quick sheet and no other file under Lists presents the old form")
    func listScreenPresentsTheQuickSheet() throws {
        let tree = try tree()
        for url in tree.all where tree.relativePath(url).hasPrefix("Features/Lists/") {
            let text = ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
            #expect(!text.contains("RecordPurchaseView("), "\(tree.relativePath(url)) presents the old form")
        }
        let sheets = try source("Features/Lists/Views/ListDetailView+Sheets.swift")
        #expect(sheets.bare.contains("RecordPurchaseQuickSheet("))
    }
}
