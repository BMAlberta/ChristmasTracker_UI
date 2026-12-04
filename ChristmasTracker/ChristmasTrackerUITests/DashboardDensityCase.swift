//
//  DashboardDensityCase.swift
//  ChristmasTrackerUITests
//
//  ui-test-speed-b S1: shared base of the three density classes (no tests of its own). DashboardDensityUITests was
//  one class of 223 s; Xcode distributes parallel work per class, so its ten tests are now spread over
//  `DashboardDensityUITests` (switch and persistence), `DashboardDensityEntriesUITests` (entries and tags) and
//  `DashboardDensitySizesUITests` (limit tags, sizes, grouped rows). Test names and bodies are unchanged; see
//  DashboardDensityUITests.swift for the contract the tests use. Fixture `dashStress` has every section.
//

import XCTest

class DashboardDensityCase: DashboardUITestCase {

    let shopping = ["mock-list-child", "mock-list-member"]
    let done = ["mock-list-done"]
    let own = ["mock-list-self"]
    let following = ["mock-list-viewer", "mock-list-coowner"]
    var everyID: [String] { shopping + done + own + following }
    var numberFreeIDs: [String] { own + following }
}
