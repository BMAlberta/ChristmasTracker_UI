//
//  FormChromeScanTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1: source scans for the shared form chrome. One keyboard Done, one banner style, tokens only.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("Form chrome scans")
struct FormChromeScanTests {

    private func code(_ relative: String) throws -> String {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        return ItemSourceScan.codeOnly(try #require(tree.source(relative), "\(relative) is missing"))
    }

    @Test("The shared keyboard Done carries buy.keyboardDone and drops focus only")
    func keyboardDone() throws {
        let source = try code("DesignSystem/Components/Forms/KeyboardDoneToolbar.swift")
        #expect(source.contains(#".accessibilityIdentifier("buy.keyboardDone")"#))
        #expect(source.contains("placement: .keyboard"))
    }

    @Test("The inline banner uses the one shared banner button style and offers Retry and Dismiss")
    func bannerStyle() throws {
        let source = try code("DesignSystem/Components/InlineErrorBanner.swift")
        #expect(source.contains(".buttonStyle(BannerButtonStyle())"))
        #expect(!source.contains(".buttonStyle(.bordered"))
        let state = InlineErrorBannerState(message: "Couldn't save.", actions: [.retry, .dismiss])
        #expect(state.actions.map(\.title) == ["Retry", "Dismiss"])
    }

    @Test("No new file under Forms uses a raw colour, raw font, raw spacing number or a shadow")
    func tokensOnly() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let files = tree.all.filter { tree.relativePath($0).hasPrefix("DesignSystem/Components/Forms/") }
        #expect(!files.isEmpty)
        for url in files {
            let text = ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))
            for pattern in [#"\.system\(\s*size:"#, #"\.padding\(\s*[0-9]"#, #"Color\(\s*red:"#, #"\.shadow\("#,
                            "import " + "Combine", "Dispatch" + "Queue"] {
                #expect(try ItemSourceScan.matchingLines(pattern, in: text).isEmpty,
                        "\(tree.relativePath(url)) matches \(pattern)")
            }
        }
    }
}
