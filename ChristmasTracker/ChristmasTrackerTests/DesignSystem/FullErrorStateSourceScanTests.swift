//
//  FullErrorStateSourceScanTests.swift
//  ChristmasTrackerTests
//
//  ERR1-E1: source scans over DesignSystem/Components/FullErrorState*.swift. Comments are
//  stripped before matching. Tokens only, the primary Retry button, the alert icon.
//

import Foundation
import Testing
@testable import ChristmasTracker

@Suite("FullErrorState source scans")
struct FullErrorStateSourceScanTests {

    private func tree(_ file: String = #filePath) throws -> ItemSourceTree {
        try #require(ItemSourceTree.load(from: file), "Could not find the app source folder")
    }

    /// (relative path, code-only source) of every FullErrorState*.swift in DesignSystem/Components/.
    private func componentSources() throws -> [(path: String, code: String)] {
        let tree = try tree()
        var result: [(String, String)] = []
        for url in tree.all {
            let relative = tree.relativePath(url)
            guard relative.hasPrefix("DesignSystem/Components/FullErrorState"),
                  url.lastPathComponent.hasPrefix("FullErrorState") else { continue }
            result.append((relative, ItemSourceScan.codeOnly(try String(contentsOf: url, encoding: .utf8))))
        }
        return result
    }

    private func combined() throws -> String {
        let sources = try componentSources()
        try #require(!sources.isEmpty, "No FullErrorState*.swift in DesignSystem/Components/")
        return sources.map(\.code).joined(separator: "\n")
    }

    private func offenders(_ patterns: [String]) throws -> [String] {
        var result: [String] = []
        for (path, code) in try componentSources() {
            for pattern in patterns {
                for line in try ItemSourceScan.matchingLines(pattern, in: code) {
                    result.append("\(path):\(line) \(pattern)")
                }
            }
        }
        return result
    }

    @Test func viewFileAndStateFileExist() throws {
        let code = try combined()
        #expect(code.contains("struct FullErrorState:"))
        #expect(code.contains("struct FullErrorStateView: View"))
    }

    @Test func noRawColors() throws {
        let found = try offenders([
            #"\.(red|green|orange|blue|purple|gray|yellow|pink|black|white|cyan|mint|teal|indigo|brown)\b"#,
            #"Color\(\s*red:"#, #"Color\(\s*white:"#, #"Color\(\s*\.sRGB"#, #"UIColor\("#, #"Color\(\s*hex"#
        ])
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    @Test func noRawSpacingOrSizes() throws {
        let found = try offenders([
            #"\.padding\(\s*\d"#, #"\.padding\([^)]*:\s*\d"#, #"spacing:\s*\d"#,
            #"\.frame\([^)]*(width|height|minHeight|minWidth):\s*\d"#,
            #"cornerRadius:\s*\d"#
        ])
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    @Test func noRawFonts() throws {
        let found = try offenders([#"\.font\(\s*\.system"#, #"Font\.system"#, #"Font\.custom"#, #"\.custom\("#])
        #expect(found.isEmpty, "\(found.joined(separator: "\n"))")
    }

    @Test func noLineLimitOrMinimumScaleFactor() throws {
        let code = try combined()
        #expect(!code.contains("lineLimit"))
        #expect(!code.contains("minimumScaleFactor"))
    }

    @Test func usesTheCircleAlertIconNotTheTriangle() throws {
        let code = try combined()
        #expect(code.contains("exclamationmark.circle") || code.contains("AppIcons.alert"))
        #expect(!code.contains("exclamationmark.triangle"))
        #expect(!code.contains("AppIcons.warning"))
    }

    @Test func noTryAgainLiteral() throws {
        let code = try combined()
        #expect(!code.contains("Try Again"))
    }

    @Test func retryButtonUsesThePrimaryStyle() throws {
        let code = try combined()
        #expect(code.contains(".buttonStyle(PrimaryButtonStyle())"))
        #expect(!code.contains(".buttonStyle(.bordered"))
    }

    @Test func retryButtonHasTheRetryHeightToken() throws {
        let code = try combined()
        #expect(code.contains("minHeight"))
        #expect(code.contains("AppSize.fullErrorRetryHeight"))
        #expect(!code.contains("AppSize.minTarget"), "Retry is 48 points (POLISH1-1), not the 44 point minimum")
        #expect(AppSize.fullErrorRetryHeight == 48)
        #expect(AppSize.fullErrorRetryHeight >= AppSize.minTarget)
    }

    @Test func scrollsAndKeepsTheTabBarInset() throws {
        let code = try combined()
        #expect(code.contains("ScrollView"))
        #expect(code.contains("AppSize.fullErrorBottomInset"))
        #expect(code.contains("FullErrorStateMetrics.topOffset"))
    }

    @Test func destructiveTintAndTextColorsOnly() throws {
        let code = try combined()
        #expect(code.contains("destructiveColor"))
        #expect(code.contains("textPrimaryColor") || code.contains("textSecondaryColor"))
        #expect(!code.contains("Color.primaryColor"), "words use the text colors, never cranberry")
    }

    @Test func announcesWhenItAppearsAndExposesIdentifiers() throws {
        let code = try combined()
        #expect(code.contains("onAppear"))
        #expect(code.contains("AccessibilityNotification.Announcement"))
        #expect(code.contains("messageIdentifier"))
        #expect(code.contains("retryIdentifier"))
        #expect(code.contains("accessibilityLabel"))
    }
}
