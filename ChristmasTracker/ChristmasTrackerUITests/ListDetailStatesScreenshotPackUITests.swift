//
//  ListDetailStatesScreenshotPackUITests.swift
//  ChristmasTrackerUITests
//
//  LST1-9: the SCREENSHOT PACK of the list detail screen states (see `ListDetailScreenshotPackCase`; NOT a
//  regression test, skipped in Full, run only in the Screenshots plan). Scenarios, each in four modes: the loading
//  skeleton (`dashSlowLoad`), the stale banner after a failed pull to refresh (`dashStale`), items unavailable
//  (`listItemsError`) and an archived list (`dashArchivedOnly`).
//  Names: `listDetailStates-<scenario>-<light|dark|accessibility5|accessibility5-dark>-<nn>`.
//

import XCTest

final class ListDetailStatesScreenshotPackUITests: ListDetailScreenshotPackCase {

    private let pack = "listDetailStates"

    @MainActor
    func testScreenshotPack_loading() {
        capture(pack: pack, scenario: "loading") { mode in
            let home = launchWithSystemSize(fixture: "dashSlowLoad", dynamicType: mode.dynamicType, appearance: mode.appearance)
            scrollIntoView("mock-list-child", on: home).tap()
            let detail = ListDetailScreen(app: home.app)
            XCTAssertTrue(detail.loading.waitForExistence(timeout: 10))
            return home.app
        }
    }

    @MainActor
    func testScreenshotPack_staleBanner() {
        capture(pack: pack, scenario: "staleBanner") { mode in
            let detail = open("mock-list-child", fixture: "dashStale", mode: mode)
            XCTAssertTrue(detail.row(id: "mock-item-child-3").waitForExistence(timeout: 15))
            detail.pullToRefresh()
            XCTAssertTrue(detail.bannerStale.waitForExistence(timeout: 20))
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_itemsUnavailable() {
        capture(pack: pack, scenario: "itemsUnavailable") { mode in
            let detail = open("mock-list-child", fixture: "listItemsError", mode: mode)
            XCTAssertTrue(detail.itemsUnavailable.waitForExistence(timeout: 20))
            return detail.app
        }
    }

    @MainActor
    func testScreenshotPack_archived() {
        capture(pack: pack, scenario: "archived") { mode in
            let home = launchWithSystemSize(fixture: "dashArchivedOnly", dynamicType: mode.dynamicType, appearance: mode.appearance)
            XCTAssertTrue(home.reveal(home.archived))
            home.archived.tap()
            let screen = ArchivedListsScreen(app: home.app)
            XCTAssertTrue(screen.waitUntilVisible())
            let row = screen.row(id: "mock-list-archived")
            XCTAssertTrue(row.waitForExistence(timeout: 10))
            let detail = openListDetail(tapping: row, app: home.app)
            XCTAssertTrue(detail.row(id: "mock-item-archived-1").waitForExistence(timeout: 15))
            return home.app
        }
    }
}
