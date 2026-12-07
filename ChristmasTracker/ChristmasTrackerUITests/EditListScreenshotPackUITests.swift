//
//  EditListScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-6: the SCREENSHOT PACK of the Edit list form (see `FormsScreenshotPackCase`; NOT a regression test, skipped in
//  Full, run only in the Screenshots plan). Spec 04 section 9 ids: le1 (FRM-7, owner with a co-owner:
//  `mock-list-shared`, `listMembers`), le2 (FRM-8, owner without a co-owner: `mock-list-child`, `standard`) and le3
//  (FRM-9, the co-owner editing: `mock-list-coowner`, `allListScenarios`).
//  Names: `editList-<le1..le3>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class EditListScreenshotPackUITests: FormsScreenshotPackCase {

    private let pack = "editList"

    @MainActor
    func testScreenshotPack_le1_ownerWithCoOwner() {
        capture(pack: pack, scenario: "le1") { mode in
            openEditList("mock-list-shared", fixture: "listMembers", mode: mode).app
        }
    }

    @MainActor
    func testScreenshotPack_le2_ownerWithoutCoOwner() {
        capture(pack: pack, scenario: "le2") { mode in
            openEditList("mock-list-child", fixture: "standard", mode: mode).app
        }
    }

    @MainActor
    func testScreenshotPack_le3_coOwnerEditing() {
        capture(pack: pack, scenario: "le3") { mode in
            openEditList("mock-list-coowner", fixture: "allListScenarios", mode: mode).app
        }
    }
}
