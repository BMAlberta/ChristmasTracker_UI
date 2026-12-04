//
//  ItemPartsSourceScanTests.swift
//  ChristmasTrackerTests
//
//  LST1-5b: source scans for the item parts: tokens only, no truncation, no raw values, no GCD or Combine,
//  Reduce Motion and heading traits present, previews for light, dark and the largest text.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Item parts source scan Tests")
struct ItemPartsSourceScanTests {

    // Built from parts so the repo's prohibited-framework check does not match this scan itself.
    private let forbiddenGCD = "Dispatch" + "Queue"
    private let forbiddenCombine = "import " + "Combine"

    private let viewFiles = [
        "Features/Lists/Components/ItemStatePill.swift",
        "Features/Lists/Components/PriorityBars.swift",
        "Features/Lists/Components/ListGroupHeader.swift",
        "DesignSystem/Components/ToastView.swift"
    ]

    private let stateFiles = [
        "Features/Lists/ViewState/ItemStatePillState.swift",
        "Features/Lists/ViewState/PriorityBarsState.swift",
        "Features/Lists/ViewState/ListGroupHeaderState.swift",
        "DesignSystem/Components/ToastState.swift"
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
        let namedNumber = /\b(spacing|lineWidth|cornerRadius|size|radius):\s*[0-9]/
        for path in viewFiles {
            let text = try production(path)
            #expect(!text.contains("Color(red"), "\(path)")
            #expect(!text.contains("Color(hex"), "\(path)")
            #expect(!text.contains("Color(uiColor"), "\(path)")
            #expect(!text.contains(".font(.system"), "\(path)")
            #expect(!text.contains("Font.system"), "\(path)")
            #expect(!text.contains("lineLimit"), "\(path)")
            #expect(!text.contains("minimumScaleFactor"), "\(path)")
            #expect(!text.contains("systemImage:"), "\(path)")
            #expect(!text.contains("Image(systemName: \""), "\(path)")
            #expect(text.firstMatch(of: bareNumber) == nil, "\(path): bare number in a layout argument")
            #expect(text.firstMatch(of: namedNumber) == nil, "\(path): bare number in a named layout argument")
            for raw in ["Color.white", "Color.black", "Color.red", "Color.green", "Color.blue", "Color.gray", ".white)", ".black)"] {
                #expect(!text.contains(raw), "\(path): \(raw)")
            }
        }
    }

    @Test("No GCD, no Combine, no force unwraps in the new files")
    func concurrency() throws {
        for path in viewFiles + stateFiles {
            let text = try code(path)
            #expect(!text.contains(forbiddenGCD), "\(path)")
            #expect(!text.contains(forbiddenCombine), "\(path)")
            #expect(!text.contains("DispatchSemaphore"), "\(path)")
            #expect(text.firstMatch(of: /[A-Za-z0-9_\)\]]!\s*[\.\)\,\n]/) == nil, "\(path): force unwrap")
        }
    }

    @Test("The pill is one accessibility element with the words, at the pill radius, with the dashed outline")
    func pillShape() throws {
        let text = try production("Features/Lists/Components/ItemStatePill.swift")
        #expect(text.contains("accessibilityElement(children: .ignore)"))
        #expect(text.contains("accessibilityLabel"))
        #expect(text.contains("ItemStatePillState.cornerRadius"))
        #expect(text.contains("dash:"))
        #expect(text.contains("ScaledMetric"))
    }

    @Test("The priority bars scale with Dynamic Type and the label reads the word")
    func priorityShape() throws {
        let text = try production("Features/Lists/Components/PriorityBars.swift")
        #expect(text.contains("ScaledMetric"))
        #expect(text.contains("Capsule"))
        #expect(text.contains("PriorityLabel"))
        #expect(text.contains("accessibilityLabel"))
        #expect(text.contains("accessibilityHidden(isDecorative)"))
        #expect(text.contains("isDecorative: true"))
    }

    @Test("The group header is a heading with an accessory slot, and its tile is 24pt scaled")
    func headerShape() throws {
        let text = try production("Features/Lists/Components/ListGroupHeader.swift")
        #expect(text.contains(".isHeader"))
        #expect(text.contains("@ViewBuilder"))
        #expect(text.contains("ScaledMetric"))
        #expect(text.contains("accessibilityIdentifier"))
        #expect(text.contains("AppSize.groupTile"))
        #expect(text.contains("AppRadius.groupTile"))
        #expect(text.contains("ListGroupHeaderLayout.stacksAccessory"))
    }

    @Test("No layout constants are declared inside the view or state files: they live in AppSize and AppRadius")
    func noLayoutConstants() throws {
        let constant = /static\s+let\s+\w+\s*:\s*(CGFloat|\[CGFloat\])\s*=\s*(\[\s*)?[0-9]/
        for path in viewFiles + stateFiles {
            let text = try production(path)
            #expect(text.firstMatch(of: constant) == nil, "\(path): a numeric layout constant")
        }
    }

    @Test("The toast honours Reduce Motion, announces for VoiceOver and dismisses with structured concurrency")
    func toastShape() throws {
        let view = try production("DesignSystem/Components/ToastView.swift")
        #expect(view.contains("accessibilityReduceMotion"))
        #expect(view.contains("AccessibilityNotification.Announcement"))
        #expect(view.contains(".overlay(alignment: .bottom)"))
        #expect(!view.contains("safeAreaInset"))
        let state = try production("DesignSystem/Components/ToastState.swift")
        #expect(state.contains("Task {") || state.contains("Task { ["))
        #expect(!state.contains("Timer"))
        #expect(!state.contains("Task.detached"))
    }

    @Test("Every view has a light, a dark and a largest text preview")
    func previews() throws {
        for path in viewFiles {
            let text = try code(path)
            let count = text.components(separatedBy: "#Preview").count - 1
            #expect(count >= 3, "\(path): \(count) previews")
            #expect(text.contains(".preferredColorScheme(.dark)"), "\(path)")
            #expect(text.contains(".dynamicTypeSize(.accessibility5)"), "\(path)")
        }
    }

    @Test("The pill previews draw every pill case")
    func pillPreviewCases() throws {
        let text = try code("Features/Lists/Components/ItemStatePill.swift")
        let preview = text.components(separatedBy: "#Preview").dropFirst().joined()
        for token in [".partial(", ".boughtByYou", ".alreadyBought", ".surprise", ".wrapped", ".gifted"] {
            #expect(preview.contains(token), "no preview of \(token)")
        }
    }

    @Test("The group header previews draw every group kind")
    func headerPreviewKinds() throws {
        let text = try code("Features/Lists/Components/ListGroupHeader.swift")
        let preview = text.components(separatedBy: "#Preview").dropFirst().joined()
        for token in [".open", ".bought", ".surprises", ".flat"] {
            #expect(preview.contains(token), "no preview of \(token)")
        }
    }

    @Test("The priority previews draw every priority")
    func priorityPreviewCases() throws {
        let text = try code("Features/Lists/Components/PriorityBars.swift")
        let preview = text.components(separatedBy: "#Preview").dropFirst().joined()
        for token in [".high", ".medium", ".low"] {
            #expect(preview.contains(token), "no preview of \(token)")
        }
    }
}
