//
//  ViewModeSwitchOptionsTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c: the generic view mode switch takes its icons, labels and identifiers from the caller. The
//  Dashboard instance keeps exactly what DashboardViewSwitch had (pinned here from the old values); the list
//  instance uses the spec 02 identifiers and the group label "Item view".
//

import Testing
import UIKit
@testable import ChristmasTracker

@Suite("View mode switch options Tests")
struct ViewModeSwitchOptionsTests {

    @Test("the Dashboard options keep the old order, icons, labels and identifiers")
    func dashboardOptions() {
        let options = DashboardViewMode.switchOptions
        #expect(options.map(\.mode) == [.detailed, .compact, .rows])
        #expect(options.map(\.iconName) == ["rectangle.grid.1x2", "list.bullet.rectangle", "list.bullet"])
        #expect(options.map(\.label) == ["Detailed cards", "Compact cards", "Rows"])
        #expect(options.map(\.identifier) == [
            "dashboard.viewSwitchDetailed", "dashboard.viewSwitchCompact", "dashboard.viewSwitchRows"
        ])
    }

    @Test("the Dashboard switch has no group label, as before")
    func dashboardGroupLabel() {
        #expect(DashboardViewMode.switchGroupLabel == nil)
    }

    @Test("the list options are detailed, compact, gallery with the spec identifiers")
    func listOptions() {
        let options = ListItemViewMode.switchOptions
        #expect(options.map(\.mode) == [.detailed, .compact, .gallery])
        #expect(options.map(\.identifier) == [
            "list.itemView.detailed", "list.itemView.compact", "list.itemView.gallery"
        ])
    }

    @Test("the list options use the spec icons and say what each view is")
    func listIconsAndLabels() {
        let options = ListItemViewMode.switchOptions
        // POLISH1 B9: Detailed rectangle.grid.1x2, Compact list.bullet, Gallery square.grid.2x2.
        #expect(options.map(\.iconName) == [AppIcons.viewDetailed, AppIcons.viewRows, AppIcons.gallery])
        #expect(options.map(\.iconName) == ["rectangle.grid.1x2", "list.bullet", "square.grid.2x2"])
        #expect(options.map(\.label) == ["Detailed", "Compact, in store", "Gallery, images"])
        #expect(Set(options.map(\.label)).count == 3)
    }

    @Test("the list group label is Item view")
    func listGroupLabel() {
        #expect(ListItemViewMode.switchGroupLabel == "Item view")
    }

    @Test("every option names a real SF Symbol, and identifiers are unique across both switches")
    func symbolsAndIdentifiers() {
        let dashboard = DashboardViewMode.switchOptions.map { ($0.iconName, $0.identifier) }
        let list = ListItemViewMode.switchOptions.map { ($0.iconName, $0.identifier) }
        for (icon, _) in dashboard + list {
            #expect(UIImage(systemName: icon) != nil, "\(icon)")
        }
        let identifiers = (dashboard + list).map(\.1)
        #expect(Set(identifiers).count == identifiers.count)
    }
}
