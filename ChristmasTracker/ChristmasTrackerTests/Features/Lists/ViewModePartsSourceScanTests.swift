//
//  ViewModePartsSourceScanTests.swift
//  ChristmasTrackerTests
//
//  LST1-5c: source scans for the view mode switch, the list detail skeletons and the gallery rule: tokens only,
//  no truncation, no GCD or Combine, 44pt targets, a labelled group, static skeletons under Reduce Motion, and
//  previews for light, dark and the largest text.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("View mode parts source scan Tests")
struct ViewModePartsSourceScanTests {

    private let switchView = "DesignSystem/Components/ViewModeSwitch.swift"
    private let dashboardSwitch = "Features/Dashboard/Components/DashboardViewSwitch.swift"
    private let listSwitch = "Features/Lists/Components/ListItemViewSwitch.swift"
    private let skeleton = "Features/Lists/Components/ListDetailSkeleton.swift"

    // Built from parts so the repo's prohibited-framework check does not match this scan itself.
    private let forbiddenGCD = "Dispatch" + "Queue"
    private let forbiddenCombine = "import " + "Combine"

    private var viewFiles: [String] { [switchView, dashboardSwitch, listSwitch, skeleton] }

    private let stateFiles = [
        "DesignSystem/Components/ViewModeSwitchState.swift",
        "Features/Lists/ViewState/ListItemViewMode.swift",
        "Features/Lists/ViewState/GalleryLayout.swift",
        "Features/Lists/ViewState/ListDetailSkeletonSpec.swift"
    ]

    private func code(_ path: String) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source(path), "missing \(path)")
        return ItemSourceScan.codeOnly(source)
    }

    private func production(_ path: String) throws -> String {
        let text = try code(path)
        return text.components(separatedBy: "#Preview").first ?? text
    }

    @Test("The views use tokens only: no raw colours, fonts, symbols, truncation or numbers in layout arguments")
    func viewTokens() throws {
        let bareNumber = /\.(padding|frame|cornerRadius|opacity|offset)\([^)]*\b[0-9]/
        let namedNumber = /\b(spacing|lineWidth|cornerRadius|size|radius|height|width):\s*[0-9]/
        for path in viewFiles {
            let text = try production(path)
            #expect(!text.contains("Color(red"), "\(path)")
            #expect(!text.contains("Color(hex"), "\(path)")
            #expect(!text.contains(".font(.system"), "\(path)")
            #expect(!text.contains("lineLimit"), "\(path)")
            #expect(!text.contains("minimumScaleFactor"), "\(path)")
            #expect(!text.contains("systemImage:"), "\(path)")
            #expect(!text.contains("Image(systemName: \""), "\(path)")
            #expect(text.firstMatch(of: bareNumber) == nil, "\(path): bare number in a layout argument")
            #expect(text.firstMatch(of: namedNumber) == nil, "\(path): bare number in a named layout argument")
            for raw in ["Color.white", "Color.black", "Color.red", "Color.gray", ".white)", ".black)"] {
                #expect(!text.contains(raw), "\(path): \(raw)")
            }
        }
    }

    @Test("No GCD, no Combine, no force unwraps, no layout constants outside AppSize in the new files")
    func concurrencyAndConstants() throws {
        let constant = /static\s+let\s+\w+\s*:\s*(CGFloat|\[CGFloat\])\s*=\s*(\[\s*)?[0-9]/
        for path in viewFiles + stateFiles {
            let text = try code(path)
            #expect(!text.contains(forbiddenGCD), "\(path)")
            #expect(!text.contains(forbiddenCombine), "\(path)")
            #expect(text.firstMatch(of: /[A-Za-z0-9_\)\]]!\s*[\.\)\,\n]/) == nil, "\(path): force unwrap")
            #expect(text.firstMatch(of: constant) == nil, "\(path): a numeric layout constant")
        }
    }

    @Test("The generic switch has 44pt targets, a labelled group, the selected trait and caller identifiers")
    func switchShape() throws {
        let text = try production(switchView)
        #expect(text.contains("struct ViewModeSwitch<Mode"))
        #expect(text.contains("AppSize.minTarget"))
        #expect(text.contains(".isSelected"))
        #expect(text.contains("accessibilityElement(children: .contain)"))
        #expect(text.contains("accessibilityLabel"))
        #expect(text.contains("accessibilityIdentifier(option.identifier)"))
        #expect(text.contains("ButtonStyle"))
        #expect(text.contains("isPressed"))
        #expect(!text.contains("DashboardViewMode"))
        #expect(!text.contains("ListItemViewMode"))
    }

    @Test("The Dashboard switch is the generic switch with its own options and no group label")
    func dashboardWrapper() throws {
        let text = try production(dashboardSwitch)
        #expect(text.contains("ViewModeSwitch("))
        #expect(text.contains("DashboardViewMode.switchOptions"))
        #expect(text.contains("struct DashboardViewSwitch"))
        #expect(!text.contains("Image(systemName"))
    }

    @Test("The list switch is the generic switch with the Item view group label and a pressed state")
    func listWrapper() throws {
        let text = try production(listSwitch)
        #expect(text.contains("ViewModeSwitch("))
        #expect(text.contains("ListItemViewMode.switchOptions"))
        #expect(text.contains("ListItemViewMode.switchGroupLabel"))
        #expect(text.contains("showsPressedState: true"))
    }

    @Test("The list item view has its own environment key, separate from the Dashboard's")
    func environmentKey() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("Core/Extensions/EnvironmentValues+Lists.swift"))
        let text = ItemSourceScan.codeOnly(source)
        #expect(text.contains("ListItemViewModeStoring"))
        #expect(text.contains("UserDefaultsListItemViewModeStore()"))
        #expect(text.contains("listItemViewModeStore"))
        #expect(!text.contains("DashboardViewModeStoring"))
    }

    @Test("The launch reset removes the item view key")
    func resetHook() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = try #require(tree.source("App/UITestSupport/LaunchStateResetting.swift"))
        let text = ItemSourceScan.codeOnly(source)
        #expect(text.contains("UserDefaultsListItemViewModeStore.storageKey"))
        #expect(text.contains("UserDefaultsDashboardViewModeStore.storageKey"))
    }

    @Test("The skeletons are static: no animation of their own, built from SkeletonView, one busy element")
    func skeletonShape() throws {
        let text = try production(skeleton)
        for animated in ["withAnimation", ".animation(", "repeatForever", "TimelineView", ".transition("] {
            #expect(!text.contains(animated), "skeleton: \(animated)")
        }
        #expect(text.contains("SkeletonView("))
        #expect(text.contains("accessibilityElement(children: .ignore)"))
        #expect(text.contains("ListDetailSkeletonSpec.accessibilityLabel"))
        #expect(text.contains("ListDetailSkeletonSpec.identifier"))
        #expect(text.contains(".updatesFrequently"))
        #expect(text.contains("ListDetailSkeletonSpec.groupCount"))
    }

    @Test("POLISH1 B10: the loading skeleton has no stat cell row")
    func skeletonHasNoStatCells() throws {
        let text = try production(skeleton)
        for stat in ["StatCell", "EqualWidthRow", "list.stat", "ListDetailStatCells", "statCells"] {
            #expect(!text.contains(stat), "skeleton references \(stat)")
        }
        let spec = try code("Features/Lists/ViewState/ListDetailSkeletonSpec.swift")
        #expect(!spec.lowercased().contains("statcell"), "the skeleton spec describes a stat row")
        #expect(!spec.lowercased().contains("statrow"), "the skeleton spec describes a stat row")
    }

    @Test("The shared shimmer already stops under Reduce Motion")
    func sharedShimmerHonoursReduceMotion() throws {
        let text = try code("DesignSystem/Components/Loading/SkeletonView.swift")
        #expect(text.contains("accessibilityReduceMotion"))
        #expect(text.contains("!reduceMotion"))
    }

    @Test("Every new view has a light, a dark and a largest text preview")
    func previews() throws {
        for path in [switchView, listSwitch, skeleton] {
            let text = try code(path)
            let count = text.components(separatedBy: "#Preview").count - 1
            #expect(count >= 3, "\(path): \(count) previews")
            #expect(text.contains(".preferredColorScheme(.dark)"), "\(path)")
            #expect(text.contains(".dynamicTypeSize(.accessibility5)"), "\(path)")
        }
    }

    @Test("The skeleton preview draws the whole loading state and the switch preview draws every list mode")
    func previewContent() throws {
        let skeletonPreview = try code(skeleton).components(separatedBy: "#Preview").dropFirst().joined()
        #expect(skeletonPreview.contains("ListDetailSkeleton"))
        let switchPreview = try code(listSwitch).components(separatedBy: "#Preview").dropFirst().joined()
        #expect(switchPreview.contains("ListItemViewMode.allCases"))
    }
}
