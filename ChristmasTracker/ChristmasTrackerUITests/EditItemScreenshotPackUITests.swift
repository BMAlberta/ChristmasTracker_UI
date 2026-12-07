//
//  EditItemScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  FRM1-6: the SCREENSHOT PACK of the Edit item form (see `FormsScreenshotPackCase`; NOT a regression test, skipped in
//  Full, run only in the Screenshots plan). Spec 04 section 9 ids: ie1 (FRM-21: Blue Mug, stored priority 4, opened
//  untouched: `mock-list-priority`, `listScenarios`) and ie2 (FRM-22: your own surprise as a member:
//  `mock-item-member-3` on `mock-list-member`, `standard`).
//  Names: `editItem-<ie1|ie2>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class EditItemScreenshotPackUITests: FormsScreenshotPackCase {

    private let pack = "editItem"

    @MainActor
    func testScreenshotPack_ie1_storedFourOpensOnMedium() {
        capture(pack: pack, scenario: "ie1") { mode in
            openEdit(list: "mock-list-priority", item: "mock-item-prio-2", fixture: "listScenarios", mode: mode).detail.app
        }
    }

    @MainActor
    func testScreenshotPack_ie2_ownSurpriseAsAMember() {
        capture(pack: pack, scenario: "ie2") { mode in
            openEdit(list: "mock-list-member", item: "mock-item-member-3", fixture: "standard", mode: mode).detail.app
        }
    }
}
