//
//  ListDetailSheetsScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9: the SCREENSHOT PACK of the list detail sheets (see `ListDetailScreenshotPackCase` for how the packs
//  work; NOT a regression test, skipped in Full, run only in the Screenshots plan). Scenarios, each in four modes:
//  the List actions sheet per persona (owner, member, viewer, co-owner), the archive and leave confirmation
//  sheets, the Members sheet as owner and as co-owner, and the Edit list sheet.
//  Names: `listDetailSheets-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class ListDetailSheetsScreenshotPackUITests: ListDetailScreenshotPackCase {

    private let pack = "listDetailSheets"

    @MainActor
    private func actions(scenario: String, list: String, fixture: String) {
        capture(pack: pack, scenario: scenario) { mode in
            let detail = open(list, fixture: fixture, mode: mode)
            openActions(detail)
            return detail.app
        }
    }

    @MainActor func testScreenshotPack_actionsOwner() { actions(scenario: "actionsOwner", list: "mock-list-child", fixture: "standard") }
    @MainActor func testScreenshotPack_actionsMember() { actions(scenario: "actionsMember", list: "mock-list-member", fixture: "standard") }
    @MainActor func testScreenshotPack_actionsViewer() { actions(scenario: "actionsViewer", list: "mock-list-viewer", fixture: "allListScenarios") }
    @MainActor func testScreenshotPack_actionsCoOwner() { actions(scenario: "actionsCoOwner", list: "mock-list-coowner", fixture: "allListScenarios") }

    @MainActor
    func testScreenshotPack_archiveConfirmation() {
        capture(pack: pack, scenario: "archiveConfirmation") { mode in
            let detail = open("mock-list-child", fixture: "standard", mode: mode)
            openActions(detail)
            detail.app.buttons[UITestIdentifiers.ListBody.menuArchive].tap()
            XCTAssertTrue(detail.sheetElement(UITestIdentifiers.Sheets.archiveTitle).waitForExistence(timeout: 10))
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_leaveConfirmation() {
        capture(pack: pack, scenario: "leaveConfirmation") { mode in
            let detail = open("mock-list-member", fixture: "standard", mode: mode)
            openActions(detail)
            detail.app.buttons[UITestIdentifiers.ListBody.menuLeave].tap()
            XCTAssertTrue(detail.sheetElement(UITestIdentifiers.Sheets.leaveTitle).waitForExistence(timeout: 10))
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_membersOwner() {
        capture(pack: pack, scenario: "membersOwner") { mode in
            let detail = open("mock-list-shared", fixture: "listMembers", mode: mode)
            openMembers(detail)
            return detail.app
        }
    }

    /// POLISH5-4 (F1, task 2): the Members sheet of the owner list at accessibility5 only (light and dark with the full
    /// matrix, light otherwise), with the rows of Casey and Jordan. Names: `listDetailSheets-membersLarge-<mode>-<nn>`.
    @MainActor
    func testScreenshotPack_membersLarge() {
        let large = Self.modes.filter { $0.dynamicType == "accessibility5" }
        let modes = large.isEmpty
            ? [Mode(name: "accessibility5", appearance: "light", dynamicType: "accessibility5")] : large
        for mode in modes {
            let detail = open("mock-list-shared", fixture: "listMembers", mode: mode)
            openMembers(detail)
            XCTAssertTrue(detail.app.buttons[UITestIdentifiers.Sheets.membersRemove].firstMatch.waitForExistence(timeout: 10))
            var previous = detail.app.screenshot()
            var shot = 1
            attach(previous, name: "\(pack)-membersLarge-\(mode.name)-01")
            for _ in 0..<Self.maxSwipes {
                detail.app.swipeUp()
                let next = detail.app.screenshot()
                if next.pngRepresentation == previous.pngRepresentation { break }
                shot += 1
                attach(next, name: "\(pack)-membersLarge-\(mode.name)-\(String(format: "%02d", shot))")
                previous = next
            }
            detail.app.terminate()
        }
    }

    @MainActor
    func testScreenshotPack_membersCoOwner() {
        capture(pack: pack, scenario: "membersCoOwner") { mode in
            let detail = open("mock-list-coowner", fixture: "allListScenarios", mode: mode)
            openMembers(detail)
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_editList() {
        capture(pack: pack, scenario: "editList") { mode in
            let detail = open("mock-list-child", fixture: "standard", mode: mode)
            openActions(detail)
            detail.app.buttons[UITestIdentifiers.ListBody.menuEdit].tap()
            XCTAssertTrue(detail.app.navigationBars["Edit List"].waitForExistence(timeout: 10))
            return detail.app
        }
    }
}
