//
//  BannerButtonStyleTests.swift
//  ChristmasTrackerTests
//
//  POLISH8-1 (H1): the banner button of design language 5.6, the one style behind Retry, Dismiss and the other
//  buttons of InlineErrorBanner. Tokens, label contrast from the real tokens, measured heights (default size and
//  accessibility 5), and a source scan that the system `.bordered` style is gone from the banner.
//

import SwiftUI
import Testing
@testable import ChristmasTracker

@MainActor
@Suite("Banner button style Tests")
struct BannerButtonStyleTests {

    // MARK: Tokens

    @Test("The tokens follow design language 5.6")
    func tokens() {
        #expect(AppSize.bannerButtonMinHeight == 44)
        #expect(AppSize.bannerButtonVerticalPadding == 10)
        #expect(AppSize.bannerButtonHorizontalPadding == 16)
        #expect(AppSize.bannerButtonBorderWidth == 1.5)
        #expect(AppRadius.bannerButton == 16)
    }

    // MARK: Contrast (real tokens)

    @Test("The primary label is at least 4.5:1 on the surface fill, light and dark", arguments: ThemeMode.allCases)
    func labelContrast(mode: ThemeMode) {
        let ratio = ThemeContrast.ratio(
            ThemeTokenTable.rgb(.primary, mode),
            ThemeTokenTable.rgb(.surface, mode)
        )
        print("BANNER_BUTTON_CONTRAST \(mode): \(ratio)")
        #expect(ratio >= 4.5, "\(mode): \(ratio)")
    }

    // MARK: Measured size

    private func button(_ title: String = "Retry") -> some View {
        Button(title) {}.buttonStyle(BannerButtonStyle())
    }

    private func label(_ title: String = "Retry") -> some View {
        Text(title).appText(.button)
    }

    @Test("At the default size the button is between 44 and 48pt tall")
    func defaultHeight() {
        for title in ["Retry", "Dismiss"] {
            let height = FontMeasure.size(of: button(title), at: .large).height
            print("BANNER_BUTTON_HEIGHT default \(title): \(height)")
            #expect(height >= 44, "\(title): \(height)")
            #expect(height <= 48, "\(title): \(height)")
        }
    }

    @Test("At accessibility 5 the padding above and below the label is still 10pt each (about 20pt in all)")
    func accessibilityPadding() {
        let withButton = FontMeasure.size(of: button(), at: .accessibility5).height
        let labelOnly = FontMeasure.size(of: label(), at: .accessibility5).height
        print("BANNER_BUTTON_HEIGHT a11y5 button \(withButton) label \(labelOnly)")
        #expect(abs((withButton - labelOnly) - 20) <= 2, "button \(withButton), label \(labelOnly)")
        #expect(withButton > 44, "the button grows with the label")
    }

    @Test("At accessibility 5 a long label wraps in a narrow column and the button grows, it does not truncate")
    func wrapsAtAccessibility5() {
        let narrow = button("Check Item and Record Again").frame(width: 260)
        let wide = button("Check Item and Record Again")
        let narrowSize = FontMeasure.size(of: narrow, at: .accessibility5)
        let wideSize = FontMeasure.size(of: wide, at: .accessibility5)
        #expect(narrowSize.height > wideSize.height)
        #expect(narrowSize.width <= 260.5)
    }

    // MARK: Source

    @Test("The banner uses the banner button style, not the system bordered style, and has no literals")
    func bannerSource() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let banner = ItemSourceScan.codeOnly(
            try #require(tree.source("DesignSystem/Components/InlineErrorBanner.swift")))
        #expect(banner.contains(".buttonStyle(BannerButtonStyle())"))
        #expect(!banner.contains(".bordered"))

        let style = ItemSourceScan.codeOnly(
            try #require(tree.source("DesignSystem/Components/BannerButtonStyle.swift")))
        #expect(style.contains("Color.surfaceColor"))
        #expect(style.contains("Color.borderColor"))
        #expect(style.contains("Color.primaryColor"))
        #expect(style.contains(".appText(.button)"))
        #expect(style.contains("AppSize.bannerButtonMinHeight"))
        #expect(style.contains("AppSize.bannerButtonVerticalPadding"))
        #expect(!style.contains(".bordered"))
        #expect(!style.contains("Color(red"))
        #expect(!style.contains("Color(.sRGB"))
    }
}
