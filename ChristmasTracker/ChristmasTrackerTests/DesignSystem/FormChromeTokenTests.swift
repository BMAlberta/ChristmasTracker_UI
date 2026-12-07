//
//  FormChromeTokenTests.swift
//  ChristmasTrackerTests
//
//  FRM1-1 (spec 04 sections 7.1 and 13, design language 3.4): the form metrics and the contrast of every pair the
//  form chrome introduces, light and dark, measured from the real tokens.
//

import CoreGraphics
import Testing
@testable import ChristmasTracker

@Suite("Form chrome tokens")
struct FormChromeTokenTests {

    @Test("Metrics follow spec 04 section 7")
    func metrics() {
        #expect(FormMetrics.fieldRowMinHeight == 52)
        #expect(FormMetrics.radioRowMinHeight == 60)
        #expect(FormMetrics.radioRingSize == 24)
        #expect(FormMetrics.closeCircleSize == 44)
        #expect(FormMetrics.imageThumbnailSize == 64)
        #expect(FormMetrics.actionBarHeight == 54)
        #expect(FormMetrics.actionBarCompactHeight == 48)
        #expect(FormMetrics.groupTileSize == 24)
        #expect(FormMetrics.groupTileMax == 44)
    }

    @Test("Tint opacities follow spec 04 section 7.1")
    func tints() {
        #expect(FormTintTable.focusedRowPrimaryOpacity == 0.06)
        #expect(FormTintTable.errorRowAccentOpacity == 0.10)
        #expect(FormTintTable.selectedRadioPrimaryOpacity == 0.12)
        #expect(FormTintTable.unselectedRingTextOpacity == 0.58)
    }

    private func tinted(_ token: ThemeToken, _ opacity: Double, _ mode: ThemeMode) -> ThemeRGB {
        ThemeBlend.blend(ThemeTokenTable.rgb(token, mode), over: ThemeTokenTable.rgb(.surface, mode), opacity: opacity)
    }

    @Test("The unselected radio ring (text at 58%) is at least 3:1 on the card", arguments: ThemeMode.allCases)
    func ring(mode: ThemeMode) {
        let ring = ThemeBlend.blend(
            ThemeTokenTable.rgb(.textPrimary, mode),
            over: ThemeTokenTable.rgb(.surface, mode),
            opacity: FormTintTable.unselectedRingTextOpacity
        )
        let ratio = ThemeContrast.ratio(ring, ThemeTokenTable.rgb(.surface, mode))
        #expect(ratio >= 3, "\(mode): \(ratio)")
    }

    @Test("Error text and the error icon on the error tint pass", arguments: ThemeMode.allCases)
    func errorRow(mode: ThemeMode) {
        let fill = tinted(.accent, FormTintTable.errorRowAccentOpacity, mode)
        let text = ThemeContrast.ratio(ThemeTokenTable.rgb(.textPrimary, mode), fill)
        let icon = ThemeContrast.ratio(ThemeTokenTable.rgb(.accent, mode), fill)
        let caps = ThemeContrast.ratio(ThemeTokenTable.rgb(.textMuted, mode), fill)
        #expect(text >= 4.5, "\(mode) text \(text)")
        #expect(icon >= 3, "\(mode) icon \(icon)")
        #expect(caps >= 4.5, "\(mode) caps label \(caps)")
    }

    @Test("Field text and the caps label on the focused tint pass; text on the selected radio tint passes",
          arguments: ThemeMode.allCases)
    func focusAndSelected(mode: ThemeMode) {
        let focused = tinted(.primary, FormTintTable.focusedRowPrimaryOpacity, mode)
        let selected = tinted(.primary, FormTintTable.selectedRadioPrimaryOpacity, mode)
        let text = ThemeTokenTable.rgb(.textPrimary, mode)
        let muted = ThemeTokenTable.rgb(.textMuted, mode)
        #expect(ThemeContrast.ratio(text, focused) >= 4.5, "\(mode) focused text")
        #expect(ThemeContrast.ratio(muted, focused) >= 4.5, "\(mode) focused caps label")
        #expect(ThemeContrast.ratio(text, selected) >= 4.5, "\(mode) selected row text")
    }

    @Test("Inside the selected radio tint the subtitle uses the text colour (muted is 4.39:1 there in light)")
    func selectedSubtitleUsesText() throws {
        let light = ThemeContrast.ratio(
            ThemeTokenTable.rgb(.textMuted, .light),
            ThemeBlend.blend(ThemeTokenTable.rgb(.primary, .light), over: ThemeTokenTable.rgb(.surface, .light),
                             opacity: FormTintTable.selectedRadioPrimaryOpacity))
        #expect(light < 4.5)
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(try #require(tree.source("DesignSystem/Components/Forms/FormRadioRow.swift")))
        #expect(source.contains("isSelected ? Color.textPrimaryColor : Color.textMutedColor"))
    }

    @Test("The caps label (muted) on the card passes", arguments: ThemeMode.allCases)
    func capsOnCard(mode: ThemeMode) {
        let ratio = ThemeContrast.ratio(ThemeTokenTable.rgb(.textMuted, mode), ThemeTokenTable.rgb(.surface, mode))
        #expect(ratio >= 4.5, "\(mode): \(ratio)")
    }

    @Test("The selected radio ring fill (primary) is at least 3:1 on the selected tint", arguments: ThemeMode.allCases)
    func selectedRing(mode: ThemeMode) {
        let fill = tinted(.primary, FormTintTable.selectedRadioPrimaryOpacity, mode)
        let ratio = ThemeContrast.ratio(ThemeTokenTable.rgb(.primary, mode), fill)
        #expect(ratio >= 3, "\(mode): \(ratio)")
    }

    @Test("New icons exist")
    func icons() {
        #expect(AppIcons.close == "xmark")
        #expect(AppIcons.alert == "exclamationmark.circle")
        #expect(AppIcons.image == "photo")
    }

    @Test("The field error row uses the alert icon and the text colour, never colour alone")
    func errorRowSource() throws {
        let tree = try #require(ItemSourceTree.load(from: #filePath))
        let source = ItemSourceScan.codeOnly(try #require(tree.source("DesignSystem/Components/Forms/FormFieldErrorRow.swift")))
        #expect(source.contains("AppIcons.alert"))
        #expect(source.contains("Color.destructiveColor"))
        #expect(source.contains("Color.textPrimaryColor"))
    }
}
