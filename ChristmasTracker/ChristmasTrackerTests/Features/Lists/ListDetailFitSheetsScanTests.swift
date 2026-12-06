//
//  ListDetailFitSheetsScanTests.swift
//  ChristmasTrackerTests
//
//  POLISH5-1 (F1, F4): source scans. The List actions, Members and Edit list sheets size to their content through
//  the shared fit-content modifier (Leave and Archive already do, through the destructive sheet); none of them
//  pins the full-height detent. The Members row decides stacked or inline through MembersRowLayout and keeps its
//  identifiers. Comments are stripped before matching.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail fit sheets scan Tests")
struct ListDetailFitSheetsScanTests {

    private let actions = "Features/Lists/Views/ListActionsSheet.swift"
    private let members = "Features/Lists/Views/ListMembersSheet.swift"
    private let edit = "Features/Lists/Views/EditListView.swift"
    private let modifier = "DesignSystem/Components/FitContentSheet.swift"

    private func code(_ path: String) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath), "Could not find the app source folder")
        return ItemSourceScan.codeOnly(try #require(tree.source(path), "missing \(path)"))
    }

    @Test("The actions, members and edit sheets use the fit-content modifier")
    func sheetsFitTheirContent() throws {
        for path in [actions, members, edit] {
            #expect(try code(path).contains(".appFitContentSheet("), "\(path) does not fit its content")
        }
    }

    @Test("The members sheet no longer pins the large detent, and the actions sheet no longer takes the default")
    func noPinnedDetents() throws {
        #expect(!(try code(members)).contains("detents: [.large]"))
        #expect(!(try code(actions)).contains(".appSheetChrome("))
    }

    @Test("The fit-content modifier measures the scroll content and decides through SheetFitDetents")
    func modifierUsesThePureDecision() throws {
        let source = try code(modifier)
        #expect(source.contains("SheetFitDetents.detents("))
        #expect(source.contains("isAccessibilitySize"))
        #expect(source.contains(".appSheetChrome(detents:"))
    }

    @Test("The members row decides its layout through MembersRowLayout and keeps its identifiers")
    func membersRowLayout() throws {
        let source = try code(members)
        #expect(source.contains("MembersRowLayout("))
        #expect(source.contains("\"members.remove\""))
        #expect(source.contains("AccessibilityID.make(\"members.row\", id: row.id)"))
        #expect(source.contains(".accessibilityLabel(remove.accessibilityLabel)"))
    }
}
