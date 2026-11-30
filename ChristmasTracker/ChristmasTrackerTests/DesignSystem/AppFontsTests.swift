//
//  AppFontsTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the bundled Nunito variable fonts register at runtime and the weight axis is applied
//  through the same path the app uses (AppFontFactory, which returns a SwiftUI Font built with
//  Font.custom plus .weight). Widths are measured with ImageRenderer, so a wrong weight mapping
//  shows up as equal widths.
//

import CoreText
import SwiftUI
import Testing
import UIKit
@testable import ChristmasTracker

@MainActor
@Suite("AppFonts Tests")
struct AppFontsTests {

    @Test("Both font files are bundled and register, and registering again is safe")
    func registersAndIsIdempotent() {
        #expect(AppFonts.registerAll())
        #expect(AppFonts.registerAll())
        #expect(AppFonts.files.count == 2)
        for file in AppFonts.files {
            #expect(Bundle.main.url(forResource: file.name, withExtension: file.ext) != nil, "\(file.name) is not bundled")
        }
    }

    @Test("The OFL licence text ships with the fonts")
    func licenceIsBundled() {
        #expect(Bundle.main.url(forResource: "OFL", withExtension: "txt") != nil)
    }

    @Test("The Nunito family is available after registration")
    func familyAvailable() {
        AppFonts.registerAll()
        #expect(UIFont.familyNames.contains(AppFonts.family))
        #expect(UIFont(name: "Nunito-Regular", size: 16) != nil)
    }

    @Test("Rendered width increases with weight at 400, 600, 700 and 800")
    func weightAxisIsApplied() {
        AppFonts.registerAll()
        let weights: [AppFontWeight] = [.regular, .semibold, .bold, .extraBold]
        #expect(weights.map(\.rawValue) == [400, 600, 700, 800])
        let widths = weights.map { FontMeasure.width(font: AppFontFactory.font(size: 20, weight: $0)) }
        for pair in zip(widths, widths.dropFirst()) {
            #expect(pair.1 > pair.0, "widths must increase with weight: \(widths)")
        }
    }

    @Test("The default instance is not the only one used: weight 400 differs from weight 800")
    func regularDiffersFromExtraBold() {
        AppFonts.registerAll()
        let regular = FontMeasure.width(font: AppFontFactory.font(size: 20, weight: .regular))
        let heavy = FontMeasure.width(font: AppFontFactory.font(size: 20, weight: .extraBold))
        #expect(heavy - regular >= 10)
    }

    @Test("The font weights map to Font.Weight values")
    func swiftUIWeightMapping() {
        #expect(AppFontFactory.swiftUIWeight(.regular) == .regular)
        #expect(AppFontFactory.swiftUIWeight(.semibold) == .semibold)
        #expect(AppFontFactory.swiftUIWeight(.bold) == .bold)
        #expect(AppFontFactory.swiftUIWeight(.extraBold) == .heavy)
    }

    @Test("The italic file resolves to an italic font")
    func italicResolves() throws {
        AppFonts.registerAll()
        let italic = try #require(UIFont(name: AppFonts.italicRegularName, size: 16))
        #expect(italic.fontDescriptor.symbolicTraits.contains(.traitItalic))
        let upright = try #require(UIFont(name: "Nunito-Regular", size: 16))
        #expect(!upright.fontDescriptor.symbolicTraits.contains(.traitItalic))
    }

    @Test("Tabular figures give every digit the same width at every weight")
    func tabularFigures() {
        // Measured finding: Nunito's default figures are already equal width (plain 1s and 0s render the
        // same), so the tabular setting is a safeguard, not a visible change. This pins the guarantee.
        AppFonts.registerAll()
        for weight in AppFontWeight.allCases {
            let tabular = AppFontFactory.font(size: 20, weight: weight, tabularFigures: true)
            let ones = FontMeasure.width("1111111", font: tabular)
            let zeros = FontMeasure.width("0000000", font: tabular)
            let eights = FontMeasure.width("8888888", font: tabular)
            #expect(ones == zeros && zeros == eights, "\(weight): 1s \(ones), 0s \(zeros), 8s \(eights)")
        }
    }
}
