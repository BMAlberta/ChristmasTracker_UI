//
//  ListDetailViewsSourceScanTests.swift
//  ChristmasTrackerTests
//
//  LST1-6b: source scans for the list detail header, item row, gallery card, groups, empty card and body:
//  tokens only, named identifiers, accessibility structure (headings, one element per row, a separate Buy
//  element, no strikethrough), no truncation, no GCD or Combine, and light, dark and accessibility5 previews.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("List detail views source scan Tests")
struct ListDetailViewsSourceScanTests {

    // Built from parts so the repo's prohibited-framework check does not match this scan itself.
    private let forbiddenGCD = "Dispatch" + "Queue"
    private let forbiddenCombine = "import " + "Combine"

    private let header = "Features/Lists/Components/ListDetailHeaderView.swift"
    private let row = "Features/Lists/Components/ListDetailItemRowView.swift"
    private let card = "Features/Lists/Components/ListDetailGalleryCardView.swift"
    private let groups = "Features/Lists/Components/ListDetailGroupsView.swift"
    private let empty = "Features/Lists/Components/ListDetailEmptyCardView.swift"
    private let body = "Features/Lists/Components/ListDetailBody.swift"
    private let thumbnail = "Features/Lists/Components/ListItemThumbnail.swift"
    private let buy = "Features/Lists/Components/ListItemBuyButton.swift"

    private let parts = "Features/Lists/Components/ListItemRowParts.swift"
    private let equalRow = "Features/Lists/Components/EqualWidthRow.swift"

    private var viewFiles: [String] { [header, row, card, groups, empty, body, thumbnail, buy, parts, equalRow] }
    private var previewedFiles: [String] { [header, row, card, groups, empty, body, buy, parts, equalRow] }
    private let stateFiles = [
        "Features/Lists/ViewState/ListDetailHeaderLayout.swift",
        "Features/Lists/ViewState/ListDetailRowLayout.swift"
    ]
    private let hostFiles = [
        "App/UITestSupport/ListDetailBodyScenario.swift",
        "App/UITestSupport/ListDetailBodyScenarioHost.swift"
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

    // MARK: Tokens

    @Test("The views use tokens only: no raw colours, fonts, symbols, truncation or numbers in layout arguments")
    func viewTokens() throws {
        let bareNumber = /\.(padding|frame|cornerRadius|opacity|offset|aspectRatio)\([^)]*\b[0-9]/
        let namedNumber = /\b(spacing|lineWidth|cornerRadius|size|radius|minHeight|minWidth|width|height):\s*[0-9]/
        for path in viewFiles + hostFiles {
            let text = try production(path)
            #expect(!text.contains("Color(red"), "\(path)")
            #expect(!text.contains("Color(hex"), "\(path)")
            #expect(!text.contains("Color(uiColor"), "\(path)")
            #expect(!text.contains(".font(.system"), "\(path)")
            #expect(!text.contains("Font.system"), "\(path)")
            #expect(!text.contains("lineLimit"), "\(path)")
            #expect(!text.contains("minimumScaleFactor"), "\(path)")
            #expect(!text.contains("truncationMode"), "\(path)")
            #expect(!text.contains("systemImage:"), "\(path)")
            #expect(!text.contains("Image(systemName: \""), "\(path)")
            #expect(text.firstMatch(of: bareNumber) == nil, "\(path): bare number in a layout argument")
            #expect(text.firstMatch(of: namedNumber) == nil, "\(path): bare number in a named layout argument")
            for raw in ["Color.white", "Color.black", "Color.red", "Color.green", "Color.blue", "Color.gray", ".white)", ".black)"] {
                #expect(!text.contains(raw), "\(path): \(raw)")
            }
        }
    }

    @Test("No layout constants are declared inside the view or state files: they live in AppSize and AppRadius")
    func noLayoutConstants() throws {
        let constant = /static\s+let\s+\w+\s*:\s*(CGFloat|\[CGFloat\])\s*=\s*(\[\s*)?[0-9]/
        let scaled = /@ScaledMetric[^=]*=\s*[0-9]/
        for path in viewFiles + stateFiles {
            let text = try production(path)
            #expect(text.firstMatch(of: constant) == nil, "\(path): a numeric layout constant")
            #expect(text.firstMatch(of: scaled) == nil, "\(path): a numeric scaled metric")
        }
    }

    @Test("No GCD, no Combine, no force unwraps in the new files")
    func concurrency() throws {
        for path in viewFiles + stateFiles + hostFiles {
            let text = try code(path)
            #expect(!text.contains(forbiddenGCD), "\(path)")
            #expect(!text.contains(forbiddenCombine), "\(path)")
            #expect(text.firstMatch(of: /[A-Za-z0-9_\)\]]!\s*[\.\)\,\n]/) == nil, "\(path): force unwrap")
        }
    }

    @Test("Identifiers are plain literals or the helper form, never built from display text")
    func identifierRule() throws {
        for path in viewFiles + stateFiles + hostFiles {
            let text = try code(path)
            #expect(try ItemSourceScan.matchingLines(AccessibilityIDScanPatterns.interpolation, in: text).isEmpty, "\(path)")
            #expect(try ItemSourceScan.matchingLines(AccessibilityIDScanPatterns.concatenation, in: text).isEmpty, "\(path)")
        }
    }

    // MARK: Identifiers (spec 02 section 13)

    @Test("The header declares its identifiers")
    func headerIdentifiers() throws {
        let view = try production(header)
        for identifier in ["list.header", "list.title", "list.meta", "list.sentence", "list.theme"] {
            #expect(view.contains("\"\(identifier)\""), "\(identifier)")
        }
        let state = try production("Features/Lists/ViewState/ListDetailHeaderLayout.swift")
        for identifier in ["list.back", "list.menu", "list.add", "list.stat.bought", "list.stat.byYou", "list.stat.spent"] {
            #expect(state.contains("\"\(identifier)\""), "\(identifier)")
        }
    }

    @Test("The rows, cards, empty card and body declare theirs, with data ids through the helper")
    func rowIdentifiers() throws {
        for path in [row, card] {
            let text = try production(path)
            #expect(text.contains("AccessibilityID.make(\"list.item\", id:"), "\(path)")
            #expect(text.contains("suffix: \"buy\""), "\(path)")
        }
        // Spec 10 wins: the pill is drawn but not queryable; the row label carries the state words.
        let partsText = try production(parts)
        #expect(!partsText.contains("suffix: \"pill\""))
        let emptyText = try production(empty)
        #expect(emptyText.contains("\"list.empty\""))
        #expect(emptyText.contains("\"list.empty.add\""))
        #expect(try production(body).contains("\"listDetail.root\""))
    }

    // MARK: Accessibility structure

    @Test("The title is a heading and the sentence is the shared one-element view")
    func headerAccessibility() throws {
        let text = try production(header)
        #expect(text.contains(".isHeader"))
        #expect(text.contains("HeaderSentenceView("))
        #expect(text.contains("identifier: \"list.sentence\""))
        #expect(text.contains("HeaderBackground()"))
        #expect(text.contains("accessibilityElement(children: .contain)"))
        #expect(text.contains("CircleIconButton"))
        #expect(text.contains("StatCell(state:"))
        // The chip is drawn above the sentence, hidden from VoiceOver, and read inside the sentence element.
        let chip = try #require(text.range(of: "Tag(state: chip.tagState)"))
        let afterChip = String(text[chip.upperBound...].prefix(160))
        #expect(afterChip.contains("accessibilityHidden(true)"))
        #expect(text.contains("spokenChipText: content.sentence.chip?.text"))
        #expect(!text.contains("list.chip"))
    }

    @Test("The header decides the stat layout from the pure rule and tries three across first with ViewThatFits")
    func headerStatLayout() throws {
        let text = try production(header)
        #expect(text.contains("ListDetailStatLayout.candidates"))
        #expect(text.contains("ViewThatFits"))
        #expect(text.contains("rowSizes"))
        #expect(text.contains("EqualWidthRow("))
        #expect(text.contains("ListDetailStatCellMapping"))
    }

    @Test("A row is one element with the content model's label, and its Buy button is a separate element")
    func rowAccessibility() throws {
        for path in [row, card] {
            let text = try production(path)
            #expect(text.contains("layout.accessibilityLabel"), "\(path)")
            #expect(text.contains("accessibilityHidden(true)"), "\(path)")
            #expect(text.contains("ListItemBuyButton("), "\(path)")
            #expect(text.contains("ListItemMetaLine("), "\(path)")
            #expect(text.contains("ListItemPills("), "\(path)")
            #expect(text.contains("ListItemThumbnail(") || text.contains("ListItemImageTile("), "\(path)")
        }
        let partsText = try production(parts)
        #expect(partsText.contains("ItemStatePill("))
        #expect(partsText.contains("PriorityLabel("))
        #expect(partsText.contains("accessibilityHidden(true)"))
        #expect(!partsText.contains("accessibilityElement(children: .combine)"))
    }

    @Test("The Buy button reads Record purchase of NAME, is a 44pt circle and uses the cart icon")
    func buyButton() throws {
        let text = try production(buy)
        #expect(text.contains("AppIcons.cart"))
        #expect(text.contains("accessibilityLabel(label)"))
        #expect(text.contains("AppSize.minTarget"))
        #expect(text.contains("Circle()"))
        #expect(text.contains("ScaledMetric"))
    }

    @Test("Rows are at least 64pt and dim the name instead of striking it through")
    func rowHeightAndDimming() throws {
        for path in [row, card] {
            let text = try production(path)
            #expect(!text.contains("strikethrough"), "\(path)")
            #expect(!text.contains("Strikethrough"), "\(path)")
            #expect(text.contains("layout.dimsName"), "\(path)")
        }
        #expect(try production(row).contains("AppSize.minRowHeight"))
    }

    @Test("The priority bars take the explicit bar style, and the label and group header keep a scaled gap")
    func barStyleAndGaps() throws {
        for path in [row, card, groups] {
            let text = try production(path)
            #expect(!text.contains("hue: hue") || path == groups, "\(path)")
        }
        #expect(try production(groups).contains("ListDetailGroupsLayout.barStyle"))
        #expect(try production(parts).contains("style: barStyle"))
        let priority = try production("Features/Lists/Components/PriorityBars.swift")
        #expect(priority.contains("AppSize.priorityLabelGap"))
        let header = try production("Features/Lists/Components/ListGroupHeader.swift")
        #expect(header.contains("AppSize.groupHeaderGap"))
    }

    @Test("The thumbnail is a decorative gift tile and a pending image never shows a state")
    func thumbnailIsDecorative() throws {
        let text = try production(thumbnail)
        #expect(text.contains("AppIcons.gift"))
        #expect(text.contains("accessibilityHidden(true)"))
    }

    @Test("The groups use the group header with the item view switch on the first, and the gallery column rule")
    func groupsStructure() throws {
        let text = try production(groups)
        #expect(text.contains("ListGroupHeader("))
        #expect(text.contains("ListItemViewSwitch("))
        #expect(text.contains("ListDetailGroupsLayout.showsViewSwitch"))
        #expect(text.contains("GalleryLayout.columns"))
        #expect(text.contains("LazyVGrid"))
        #expect(text.contains("DashboardGroupedRows"))
    }

    @Test("The empty card shows a gift tile, the words, and a primary button only when there is a title for it")
    func emptyStructure() throws {
        let text = try production(empty)
        #expect(text.contains("AppIcons.gift"))
        #expect(text.contains("if let buttonTitle"))
        #expect(text.contains("PrimaryButtonStyle"))
        #expect(text.contains("appCard"))
    }

    @Test("The body assembles header, banner slot, groups or empty card in one scroll view")
    func bodyStructure() throws {
        let text = try production(body)
        #expect(text.contains("ScrollView"))
        #expect(text.contains("ListDetailHeaderView("))
        #expect(text.contains("ListDetailGroupsView("))
        #expect(text.contains("ListDetailEmptyCardView("))
        #expect(text.contains("@ViewBuilder"))
        #expect(text.contains("content.empty"))
    }

    // MARK: Previews

    @Test("Every view has a light, a dark and an accessibility5 preview")
    func previews() throws {
        for path in previewedFiles {
            let text = try code(path)
            let count = text.components(separatedBy: "#Preview").count - 1
            #expect(count >= 3, "\(path): \(count) previews")
            #expect(text.contains(".preferredColorScheme(.dark)"), "\(path)")
            #expect(text.contains(".dynamicTypeSize(.accessibility5)"), "\(path)")
        }
    }

    @Test("The body previews draw the scenarios the screenshots show, in the three modes")
    func bodyPreviewScenarios() throws {
        let text = try code(body)
        let preview = text.components(separatedBy: "#Preview").dropFirst().joined()
        for token in [".shopper", ".recipient", ".viewer", ".emptyCanAdd", ".stress"] {
            #expect(preview.contains(token), "no preview of \(token)")
        }
        let count = text.components(separatedBy: "#Preview").count - 1
        #expect(count >= 9, "\(count) body previews")
    }

    // MARK: Test host

    @Test("The scenario host is reached only through the launch option, after the configuration error branch")
    func hostIsGated() throws {
        let app = try code("ChristmasTrackerApp.swift")
        let configuration = try #require(app.range(of: "ConfigurationErrorState.state(for: bootstrapState)"))
        let host = try #require(app.range(of: "listDetailBodyScenario"))
        #expect(configuration.lowerBound < host.lowerBound)
        let options = try code("App/UITestSupport/UITestLaunchOptions.swift")
        #expect(options.contains("if isProductionEnvironment { return .none }"))
        #expect(options.contains("-uiTestListDetailBody"))
    }

    @Test("The host renders the real body from the scenario's content, with no network or service")
    func hostIsSelfContained() throws {
        let text = try production("App/UITestSupport/ListDetailBodyScenarioHost.swift")
        #expect(text.contains("ListDetailBody("))
        #expect(text.contains("scenario.content()"))
        #expect(!text.contains("@Environment(\\.listService)"))
        #expect(!text.contains("URLSession"))
    }

    @Test("The screenshot pack is in the Screenshots plan and skipped in Full")
    func plans() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let plans = tree.root.deletingLastPathComponent()
        let screenshots = try String(contentsOf: plans.appendingPathComponent("Screenshots.xctestplan"), encoding: .utf8)
        let full = try String(contentsOf: plans.appendingPathComponent("Full.xctestplan"), encoding: .utf8)
        #expect(screenshots.contains("ListDetailBodyScreenshotPackUITests"))
        #expect(full.contains("ListDetailBodyScreenshotPackUITests"))
        #expect(screenshots.contains("\"selectedTests\""))
        #expect(full.contains("\"skippedTests\""))
    }

    /// LST1-9: every screenshot pack CLASS on disk is in the Screenshots plan and skipped in Full (and in no other
    /// plan), so a new pack can never run by accident in a normal run.
    @Test("Every screenshot pack class is selected by Screenshots, skipped by Full and absent from the other plans")
    func everyPackIsPinnedToTheScreenshotsPlan() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let plans = tree.root.deletingLastPathComponent()
        let uiTests = plans.appendingPathComponent("ChristmasTrackerUITests")
        let files = try FileManager.default.contentsOfDirectory(atPath: uiTests.path)
        let packs = files.filter { $0.hasSuffix("ScreenshotPackUITests.swift") }.map { String($0.dropLast(".swift".count)) }
        #expect(packs.count >= 7, "expected at least the seven known packs, found \(packs)")
        for pack in ["ListDetailSheetsScreenshotPackUITests", "ListDetailPurchaseScreenshotPackUITests", "ListDetailStatesScreenshotPackUITests"] {
            #expect(packs.contains(pack), "\(pack) is missing on disk")
        }
        func plan(_ name: String) throws -> String {
            try String(contentsOf: plans.appendingPathComponent("\(name).xctestplan"), encoding: .utf8)
        }
        let screenshots = try plan("Screenshots")
        let full = try plan("Full")
        let others = try ["Smoke", "Dashboard", "E2E"].map { try plan($0) }
        for pack in packs {
            #expect(screenshots.contains("\"\(pack)\""), "\(pack) is not in Screenshots.xctestplan")
            #expect(full.contains("\"\(pack)\""), "\(pack) is not skipped in Full.xctestplan")
            for other in others { #expect(!other.contains("\"\(pack)\""), "\(pack) is in another plan") }
        }
        // The pack classes are selected in Screenshots, never skipped there.
        #expect(!screenshots.contains("\"skippedTests\""))
    }
}
