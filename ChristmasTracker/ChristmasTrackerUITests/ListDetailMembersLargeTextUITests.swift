//
//  ListDetailMembersLargeTextUITests.swift
//  ChristmasTrackerUITests
//
//  POLISH5-1 (F1, mock lane): the Members sheet of `mock-list-shared` (`listMembers` fixture: owner, co-owner Pat
//  Sample, members Casey Member and Jordan Sample) at accessibility 5. The row stacks: the name element takes at
//  least 60% of the row width (it used to be squeezed between the avatar and the Remove icon and broke "Membe / r"),
//  and Remove is a full-width text button below the person, "Remove NAME" (co-owner: "Remove NAME as co-owner").
//

import XCTest

final class ListDetailMembersLargeTextUITests: ListDetailUITestCase {

    private let ids = UITestIdentifiers.Sheets.self

    @MainActor
    private func openLargestMembers() -> ListDetailScreen {
        let (_, detail) = openList("mock-list-shared", fixture: "listMembers", dynamicType: "accessibility5")
        openMembers(detail)
        return detail
    }

    @MainActor
    func testMembers_accessibility5_nameTakesAtLeastSixtyPercentOfTheRow() throws {
        let detail = openLargestMembers()
        let row = detail.sheetElement(ids.membersRow(id: "mock-user-casey"))
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Casey Member row is missing")
        let name = row.descendants(matching: .any).matching(identifier: ids.membersName).firstMatch
        XCTAssertTrue(name.exists, "the name element of the row is missing")
        XCTAssertGreaterThanOrEqual(
            name.frame.width, row.frame.width * 0.6,
            "the name is \(name.frame.width)pt wide in a row of \(row.frame.width)pt"
        )
    }

    @MainActor
    func testMembers_accessibility5_removeIsAFullWidthTextButtonBelowTheName() throws {
        let detail = openLargestMembers()
        let row = detail.sheetElement(ids.membersRow(id: "mock-user-casey"))
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Casey Member row is missing")
        let name = row.descendants(matching: .any).matching(identifier: ids.membersName).firstMatch
        let remove = detail.app.buttons["Remove Casey Member"]
        XCTAssertTrue(remove.exists, "Remove Casey Member is missing")
        XCTAssertGreaterThanOrEqual(remove.frame.width, row.frame.width * 0.9, "Remove is not full width")
        XCTAssertGreaterThanOrEqual(remove.frame.minY, name.frame.maxY - 1, "Remove is not below the name")
        XCTAssertTrue(detail.app.buttons["Remove Pat Sample as co-owner"].exists, "the co-owner Remove is missing")
    }

    /// POLISH6-2 (F11): the avatar's top lines up with the top of the name block (not centred on it).
    @MainActor
    func testMembers_accessibility5_avatarTopAlignsWithTheNameBlock() throws {
        let detail = openLargestMembers()
        let row = detail.sheetElement(ids.membersRow(id: "mock-user-casey"))
        XCTAssertTrue(row.waitForExistence(timeout: 10), "the Casey Member row is missing")
        let name = row.descendants(matching: .any).matching(identifier: ids.membersName).firstMatch
        let avatar = row.descendants(matching: .any).matching(identifier: ids.membersAvatar).firstMatch
        XCTAssertTrue(name.exists, "the name element of the row is missing")
        XCTAssertTrue(avatar.exists, "the avatar of the row is missing")
        // The name block (name and role) wraps over several lines here; a centred avatar would sit well below its top.
        XCTAssertGreaterThan(name.frame.height, avatar.frame.height + 20, "the name block \(name.frame) is not taller than the avatar \(avatar.frame)")
        XCTAssertEqual(avatar.frame.minY, name.frame.minY, accuracy: 2, "avatar \(avatar.frame) vs name block \(name.frame)")
    }
}
