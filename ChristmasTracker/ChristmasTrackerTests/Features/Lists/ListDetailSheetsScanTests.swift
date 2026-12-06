//
//  ListDetailSheetsScanTests.swift
//  ChristmasTrackerTests
//
//  Story LST1-7: source scans of the List actions sheet, the Members sheet and the destructive confirmation
//  sheet. Tokens only (no raw colours, spacing or fonts), the identifiers, the cranberry FILL only in the
//  destructive sheet, no Leave in the members sheet, the retired files are gone and the size limits hold
//  (files under 400 lines, bodies under 40). Comments are stripped before matching.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail sheets scan Tests")
struct ListDetailSheetsScanTests {

    private let actionsSheet = "Features/Lists/Views/ListActionsSheet.swift"
    private let membersSheet = "Features/Lists/Views/ListMembersSheet.swift"
    private let confirmSheet = "DesignSystem/Components/DestructiveConfirmationSheet.swift"
    private let chrome = "DesignSystem/Components/SheetChrome.swift"
    private let sheetsExtension = "Features/Lists/Views/ListDetailView+Sheets.swift"

    private var newFiles: [String] { [actionsSheet, membersSheet, confirmSheet, chrome] }

    private func tree() throws -> ItemSourceTree {
        try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
    }

    private func code(_ path: String) throws -> String {
        let source = try #require(try tree().source(path), "missing \(path)")
        return ItemSourceScan.codeOnly(source)
    }

    // MARK: Tokens only

    @Test("The new sheets use tokens only: no raw colours, spacing numbers, radii or font constructors")
    func tokensOnly() throws {
        let banned: [(name: String, pattern: String)] = [
            ("Color(", #"\bColor\(\s*(red|white|black|hue|\")"#),
            ("raw system colour", #"\.(foregroundStyle|foregroundColor|tint|background)\(\s*\.?(Color\.)?(red|green|blue|orange|yellow|white|black|gray|pink|purple)\b"#),
            ("UIColor", #"\bUIColor\b"#),
            ("Font constructor", #"\.font\(\s*\.system|Font\.system|Font\.custom|\.font\(\s*\.custom"#),
            ("padding number", #"\.padding\([^)]*\b\d"#),
            ("spacing number", #"\bspacing:\s*\d"#),
            ("corner radius number", #"[cC]ornerRadius(:|\()\s*\d"#),
            ("frame number", #"\.frame\([^)]*:\s*\d"#)
        ]
        var offenders: [String] = []
        for path in newFiles {
            let source = try code(path)
            for rule in banned {
                for line in try ItemSourceScan.matchingLines(rule.pattern, in: source) {
                    offenders.append("\(path):\(line) \(rule.name)")
                }
            }
        }
        #expect(offenders.isEmpty, "\(offenders.joined(separator: "\n"))")
    }

    @Test("The sheet chrome is the design language one: 28pt corners, grab bar, content on the page background")
    func sheetChrome() throws {
        let source = try code(chrome)
        #expect(source.contains("presentationCornerRadius(AppRadius.sheet)"))
        #expect(source.contains("presentationDragIndicator(.visible)"))
        #expect(source.contains("Color.backgroundPrimaryColor"))
        #expect(try code(confirmSheet).contains(".appSheetChrome("), "\(confirmSheet) does not use the sheet chrome")
        // POLISH5-1 (F4): the actions and members sheets get the chrome through the fit-content modifier.
        for path in [actionsSheet, membersSheet] {
            #expect(try code(path).contains(".appFitContentSheet("), "\(path) does not use the sheet chrome")
        }
        #expect(try code("DesignSystem/Components/FitContentSheet.swift").contains(".appSheetChrome("))
        #expect(AppRadius.sheet == 28)
    }

    @Test("The actions sheet rows are at least 44pt targets")
    func actionRowsAre44() throws {
        let source = try code(actionsSheet)
        #expect(source.contains("minHeight: AppSize.minTarget"))
        #expect(AppSize.minTarget == 44)
    }

    // MARK: Identifiers

    @Test("The identifiers of the actions sheet, the confirmations and the members sheet")
    func identifiers() throws {
        let actions = try code(actionsSheet)
        for id in ["menu.edit", "menu.members", "menu.archive", "menu.leave"] {
            #expect(actions.contains("\"\(id)\""), "\(id) is missing from the actions sheet")
        }
        let sheets = try code(sheetsExtension)
        #expect(sheets.contains("idPrefix: \"menu.archive\""))
        #expect(sheets.contains("idPrefix: \"menu.leave\""))
        let confirm = try code(confirmSheet)
        for part in ["title", "message", "confirm", "cancel"] {
            #expect(confirm.contains("identifier(\"\(part)\")"), "the confirmation sheet has no .\(part) identifier")
        }
        let members = try code(membersSheet)
        for id in ["members.remove", "members.add", "members.close", "members.actionBanner"] {
            #expect(members.contains("\"\(id)\""), "\(id) is missing from the members sheet")
        }
        #expect(members.contains("AccessibilityID.make(\"members.row\", id: row.id)"))
    }

    @Test("The Remove buttons read their accessibility labels from the content model, never from the role")
    func removeLabelsFromContent() throws {
        let members = try code(membersSheet)
        #expect(members.contains(".accessibilityLabel(remove.accessibilityLabel)"))
        #expect(!members.contains("myRole"))
        for path in newFiles + [sheetsExtension] {
            #expect(!(try code(path)).contains("myRole"), "\(path) reads myRole")
        }
    }

    // MARK: Cranberry fill

    /// POLISH1-5 (B2): the quick record-purchase sheet's "Record anyway" is no longer a one-file exemption. It uses a
    /// NAMED variant of the shared button style, defined in the design system's component layer; no file under
    /// Features/ or App/ paints a cranberry fill.
    private let quickSheet = "Features/Purchases/Views/RecordPurchaseQuickSheet.swift"

    @Test("The cranberry FILL exists only in the destructive confirmation sheet and the design system's named variant")
    func fillOnlyInTheDestructiveSheet() throws {
        let tree = try tree()
        var fills: [String] = []
        for url in tree.all {
            let path = tree.relativePath(url)
            guard path.hasPrefix("Features/") || path.hasPrefix("DesignSystem/") || path.hasPrefix("App/") else { continue }
            let source = ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
            if Self.fillsWithCranberry(source) { fills.append(path) }
        }
        #expect(fills.contains(confirmSheet), "the destructive sheet lost its fill: \(fills)")
        #expect(!fills.contains(quickSheet), "the quick sheet still paints or references a cranberry fill itself: \(fills)")
        let outside = fills.filter { $0 != confirmSheet && !$0.hasPrefix("DesignSystem/Components/") }
        #expect(outside.isEmpty, "cranberry fill outside the destructive sheet and the design system's variant: \(outside)")
        #expect(fills.count <= 2, "expected the destructive sheet and at most the one named variant file: \(fills)")
        #expect(try code(confirmSheet).contains(".background(Color.destructiveColor, in: Capsule())"))
    }

    /// Every way the app could paint a cranberry fill: `.background(` or `.background {` or `.fill(` with the
    /// destructive colour (not its `.opacity` tint), a prominent button with the destructive tint, or the fill style
    /// referenced at all (with or without parentheses).
    static func fillsWithCranberry(_ source: String) -> Bool {
        let patterns = [
            #"\.background\(\s*(Color)?\.destructiveColor(?!\.opacity)"#,
            #"\.fill\(\s*(Color)?\.destructiveColor(?!\.opacity)"#,
            #"\.background\s*\{[^}]*destructiveColor(?!\.opacity)"#,
            #"\bCapsule\(\)\s*\.fill\("#
        ]
        for pattern in patterns {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else { continue }
            let range = NSRange(source.startIndex..., in: source)
            if regex.firstMatch(in: source, range: range) != nil {
                // Capsule().fill( is only a fill when it paints the destructive colour.
                if pattern.hasPrefix(#"\bCapsule"#), !source.contains("destructiveColor") { continue }
                return true
            }
        }
        if source.contains(".borderedProminent"), source.contains("destructiveTint") || source.contains("destructiveColor") {
            return true
        }
        return source.contains("DestructiveFillButtonStyle")
    }

    @Test("The cranberry-fill detector catches each way of painting a fill and leaves tints alone")
    func fillDetectorSelfCheck() {
        let fills = [
            ".background(Color.destructiveColor, in: Capsule())", ".background(.destructiveColor)",
            "Capsule().fill(Color.destructiveColor)", ".fill(Color.destructiveColor)",
            ".background {\n Color.destructiveColor\n }", ".buttonStyle(.borderedProminent)\n .destructiveTint()",
            ".buttonStyle(DestructiveFillButtonStyle)", ".buttonStyle(DestructiveFillButtonStyle())"
        ]
        for source in fills { #expect(Self.fillsWithCranberry(source), "missed: \(source)") }
        let tints = [
            ".background(Color.destructiveColor.opacity(0.12), in: shape)", ".foregroundStyle(Color.destructiveColor)",
            ".buttonStyle(.bordered)\n .destructiveTint()", ".fill(Color.destructiveColor.opacity(0.1))"
        ]
        for source in tints { #expect(!Self.fillsWithCranberry(source), "false hit: \(source)") }
    }

    @Test("The confirm path reads the same roster content as the sheet, and every members reset closes Add a member")
    func oneRosterSourceAndOneReset() throws {
        let screen = try code("Features/Lists/Views/ListDetailView.swift")
        let sheets = try code(sheetsExtension)
        #expect(screen.contains("func membersContent(detail: ListDetail)"))
        #expect(sheets.contains("content: membersContent(detail: detail)"))
        #expect(screen.contains("content.removableMemberIDs"))
        #expect(screen.contains("content.hasCoOwnerRemove"))
        #expect(screen.contains("rosterTargets.contains(target)"))
        #expect(!screen.contains("MembersSectionState("), "the confirm path reads another roster source")
        // No direct dialog reset is left: every reset goes through resetMembersState(), which also closes Add a member.
        let direct = screen.components(separatedBy: "membersDialog = membersDialog.reset()").count - 1
        #expect(direct == 2, "expected the helper and the stale-target guard only, found \(direct)")
        let helper = screen.components(separatedBy: "private func resetMembersState()").last ?? ""
        #expect(helper.prefix(200).contains("showsAddMember = false"))
        #expect(screen.components(separatedBy: "resetMembersState()").count - 1 >= 5, "gone list, sheet, session, disappear")
    }

    @Test("The confirm button runs its handler once (latch) and is disabled after the first tap")
    func confirmLatch() throws {
        let source = try code(confirmSheet)
        #expect(source.contains("@State private var latch = ConfirmOnce()"))
        #expect(source.contains("if latch.claim() { onConfirm() }"))
        #expect(source.contains("latch.isUsed"))
    }

    @Test("The Archive and Leave rows of the actions sheet are plain text, not filled or bordered")
    func actionRowsArePlain() throws {
        let source = try code(actionsSheet)
        #expect(!source.contains("DestructiveFillButtonStyle"))
        #expect(!source.contains(".bordered"))
        #expect(!source.contains(".background("))
        #expect(source.contains("Color.destructiveColor"))
    }

    // MARK: No Leave in the members sheet, retired files

    @Test("The members sheet has no Leave button and no leave dialog")
    func noLeaveInTheMembersSheet() throws {
        let members = try code(membersSheet).lowercased()
        #expect(!members.contains("leave"), "the members sheet mentions leave")
        #expect(!members.contains("rectangle.portrait"))
        let tree = try tree()
        for url in tree.all where tree.relativePath(url).hasPrefix("Features/Lists/") {
            let source = ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
            #expect(!source.contains("listDetail.leaveButton"), "\(tree.relativePath(url)) still has the old Leave identifier")
        }
    }

    @Test("The temporary menu sheet and the old members section view are gone")
    func retiredFilesAreGone() throws {
        let tree = try tree()
        #expect(tree.source("Features/Lists/Views/ListDetailMenuSheet.swift") == nil)
        #expect(tree.source("Features/Lists/Views/MembersSectionView.swift") == nil)
        #expect(!(try code(sheetsExtension)).contains("ListDetailMenuSheet"))
    }

    @Test("The confirmations hand over through the one sheet enum, never a sheet from a sheet")
    func handOverThroughTheEnum() throws {
        let actions = try code(actionsSheet)
        #expect(!actions.contains(".sheet("))
        #expect(!actions.contains(".confirmationDialog("))
        #expect(!actions.contains(".fullScreenCover("))
        let sheets = try code(sheetsExtension)
        #expect(sheets.contains("onArchive: { sheet = .archiveConfirmation }"))
        #expect(sheets.contains("onLeave: { sheet = .leaveConfirmation }"))
    }

    // MARK: Size limits

    @Test("The new files are under 400 lines")
    func fileSizes() throws {
        let tree = try tree()
        for path in newFiles + [sheetsExtension] {
            let text = try #require(tree.source(path), "missing \(path)")
            let lines = text.split(separator: "\n", omittingEmptySubsequences: false).count
            #expect(lines < 400, "\(path) has \(lines) lines")
        }
    }

    @Test("Every function and every body in the new files is under 40 lines")
    func bodySizes() throws {
        for path in newFiles + [sheetsExtension] {
            let lines = try #require(try tree().source(path), "missing \(path)").components(separatedBy: "\n")
            var index = 0
            while index < lines.count {
                let line = lines[index].trimmingCharacters(in: .whitespaces)
                let opensBody = line.contains("func ") || line.hasPrefix("var body") || line.contains("var body:")
                if opensBody, line.hasSuffix("{") || line.contains("{") {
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
                    let length = end - index + 1
                    #expect(length < 40, "\(path):\(index + 1) has a body of \(length) lines")
                }
                index += 1
            }
        }
    }
}
