//
//  QuickSheetRecordAnywayScanTests.swift
//  ChristmasTrackerTests
//
//  POLISH1-5: text-scan evidence over the quick record-purchase sheet.
//  B2 (criterion 5): buy.warn.confirm is a plain Button (no destructive role), styled by a NAMED variant of the shared
//  button style defined in DesignSystem/Components (not the destructive fill, not a one-file exemption), and carries
//  QuickBudgetCheckCopy.confirmHint as its accessibility hint; buy.warn.change and the label are unchanged.
//  B3: the inline cost error (buy.cost.error) exists only for a revealed issue, uses tokens and the text colour,
//  and the submit button stays in the sheet and reports a tap while invalid to the model. Comments are stripped.
//
//  The variant's name is the implementer's choice, so the scan finds it from the button instead of hard-coding it.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Quick sheet Record anyway and cost error scan Tests")
struct QuickSheetRecordAnywayScanTests {

    private static let viewPaths = [
        "Features/Purchases/Views/RecordPurchaseQuickSheet.swift",
        "Features/Purchases/Views/RecordPurchaseQuickForm.swift",
        "Features/Purchases/Views/RecordPurchaseQuickBudgetBlock.swift"
    ]
    private static let styleFile = "DesignSystem/Components/AppButtonStyles.swift"

    private func tree(file: String = #filePath) throws -> ItemSourceTree {
        try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
    }

    private func code(_ path: String) throws -> String {
        let text = try #require(try tree().source(path), "\(path) is missing")
        return ItemSourceScan.codeOnly(text)
    }

    private func allViews() throws -> String {
        try Self.viewPaths.map { try code($0) }.joined(separator: "\n")
    }

    /// The source of the button that carries `identifier`: from the last `Button` before the identifier to it,
    /// plus the modifiers that follow on the same chain (up to the next `Button`).
    private func buttonSegment(_ identifier: String) throws -> String {
        let source = try allViews()
        let marker = try #require(source.range(of: "\"\(identifier)\""), "\(identifier) is missing")
        let head = source[..<marker.lowerBound]
        let buttonRange = try #require(head.range(of: "Button", options: .backwards), "no Button before \(identifier)")
        let start = buttonRange.lowerBound
        return String(source[start..<marker.upperBound])
    }

    // MARK: B2

    @Test("Record anyway is a plain Button: no destructive role anywhere in the quick sheet files")
    func noDestructiveRole() throws {
        let segment = try buttonSegment("buy.warn.confirm")
        #expect(!segment.contains("role: .destructive"), "Record anyway carries the destructive role")
        #expect(!(try allViews()).contains("role: .destructive"))
        #expect(!(try allViews()).contains("destructiveTint()"), "nothing is deleted, so no destructive tint")
    }

    @Test("Record anyway does not use the destructive fill or any inline cranberry background")
    func noInlineFill() throws {
        let segment = try buttonSegment("buy.warn.confirm")
        #expect(!segment.contains("DestructiveFillButtonStyle"))
        #expect(!segment.contains(".background(Color.destructiveColor"))
        #expect(!segment.contains(".borderedProminent"))
        #expect(!ListDetailSheetsScanTests.fillsWithCranberry(try allViews()))
    }

    @Test("Record anyway is styled by a named variant of the shared button style that lives in the design system")
    func usesTheNamedVariant() throws {
        let segment = try buttonSegment("buy.warn.confirm")
        let styleRange = try #require(segment.range(of: ".buttonStyle("), "Record anyway has no button style")
        let rest = String(segment[styleRange.upperBound...])
        let style = try #require(rest.split(separator: "\n", maxSplits: 1).first.map(String.init), "no style argument")
        #expect(!style.hasPrefix("DestructiveFillButtonStyle"), "\(style)")
        #expect(!style.hasPrefix(".bordered"), "\(style)")
        #expect(!style.hasPrefix(".plain"), "\(style)")
        #expect(style != "PrimaryButtonStyle())", "the plain primary style is not the named variant: \(style)")

        // The variant is found by name in the component layer: a sibling style struct, or a member of the shared style.
        let tree = try tree()
        var definitions = ""
        for url in tree.all where tree.relativePath(url).hasPrefix("DesignSystem/Components/") {
            definitions += ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8)) + "\n"
        }
        let nameRange = try #require(
            style.range(of: #"^\.?[A-Za-z]+"#, options: .regularExpression),
            "could not read the style name from \(style)"
        )
        let name = String(style[nameRange]).replacingOccurrences(of: ".", with: "")
        #expect(definitions.contains(name), "\(name) is not defined in DesignSystem/Components")
        #expect(try code(Self.styleFile).count > 0)
    }

    @Test("The design system's style file defines the variant with theme tokens, not raw colours")
    func variantUsesTokens() throws {
        let styles = try code(Self.styleFile)
        #expect(styles.contains("struct PrimaryButtonStyle: ButtonStyle"))
        let raw = try ItemSourceScan.matchingLines(#"\.white\b|Color\(red:|Color\(\.sRGB|UIColor\("#, in: styles)
        #expect(raw.isEmpty, "raw colours at lines \(raw)")
    }

    @Test("Record anyway carries QuickBudgetCheckCopy.confirmHint as its accessibility hint")
    func carriesTheHint() throws {
        let views = try allViews()
        let sheet = try code(Self.viewPaths[0])
        #expect(views.contains("confirmHint(overBy:"), "the recipient-level hint is not used")
        #expect(views.contains("confirmHint(overTotalBy:"), "the total-level hint is not used")
        let segment = try buttonSegment("buy.warn.confirm")
        let idStart = sheet.range(of: "\"buy.warn.confirm\"")?.lowerBound ?? sheet.startIndex
        let afterButton = String(sheet[idStart...].prefix(400))
        #expect(
            segment.contains(".accessibilityHint(") || afterButton.contains(".accessibilityHint("),
            "buy.warn.confirm has no accessibilityHint"
        )
    }

    @Test("The label, the change button and their identifiers are unchanged")
    func labelsUnchanged() throws {
        let views = try allViews()
        #expect(views.contains("copy.confirmTitle") || views.contains("\"Record anyway\""))
        #expect(views.contains("\"buy.warn.confirm\""))
        #expect(views.contains("\"buy.warn.change\""))
        let copy = QuickBudgetCheckCopy(
            warnings: [], recipientName: "", currencyCode: "USD", locale: Locale(identifier: "en_US")
        )
        #expect(copy.confirmTitle == "Record anyway")
    }

    @Test("The destructive confirmation sheet keeps its own destructive style")
    func destructiveSheetUnchanged() throws {
        let sheet = try code("DesignSystem/Components/DestructiveConfirmationSheet.swift")
        #expect(sheet.contains("struct DestructiveFillButtonStyle: ButtonStyle"))
        #expect(sheet.contains("Button(confirmTitle, role: .destructive)"))
        #expect(sheet.contains(".buttonStyle(DestructiveFillButtonStyle())"))
    }

    // MARK: B3

    @Test("The inline cost error exists only while an issue is revealed, with an icon and the error text")
    func costErrorView() throws {
        let views = try allViews()
        #expect(views.contains("\"buy.cost.error\""), "buy.cost.error is missing")
        #expect(views.contains("revealedCostIssue"), "the view does not read the revealed issue")
        #expect(views.contains("costErrorText(for:"), "the view does not use the copy")
        let marker = try #require(views.range(of: "\"buy.cost.error\""))
        let windowStart = views.index(marker.lowerBound, offsetBy: -900, limitedBy: views.startIndex)
            ?? views.startIndex
        let window = String(views[windowStart..<marker.upperBound])
        #expect(window.contains("Image(") || window.contains("Label("), "the error has no icon")
        #expect(window.contains("Color.textPrimaryColor"), "the error text is not in the text colour")
        #expect(!window.contains("destructiveColor"), "the error text must not be the cranberry colour")
    }

    @Test("The submit button stays in the sheet and reports a tap while invalid to the model")
    func submitStaysAndReports() throws {
        let views = try allViews()
        #expect(views.contains("\"buy.submit\""), "buy.submit was removed")
        #expect(views.contains("recordTappedWhileDisabled()"), "the invalid tap is not reported")
        #expect(views.contains("costFieldDidLoseFocus()"), "the blur is not reported")
    }

    @Test("The sheet still words its button from the cost-and-quantity validity")
    func titleRuleUnchanged() throws {
        let sheet = try code(Self.viewPaths[0])
        let call = "RecordPurchaseQuickCopy.primaryTitle(canRecord: model.formState.costAndQuantityAreValid)"
        #expect(sheet.contains(call))
    }

    @Test("The full Record purchase form keeps its own hint and is not touched")
    func fullFormUntouched() throws {
        let fields = try code("Features/Purchases/Views/RecordPurchaseFormFields.swift")
        #expect(!fields.contains("revealedCostIssue"))
        #expect(!fields.contains("costErrorText"))
    }
}
