//
//  PersonHueTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the eight person hues (design language 3.2): values, assignment order and the
//  contrast of the initial on its 16% tint.
//

import Testing
@testable import ChristmasTracker

@Suite("PersonHue Tests")
struct PersonHueTests {

    /// Independent copy of the table in design language 3.2: id, light, dark.
    static let expected: [PersonHue: (light: String, dark: String)] = [
        .c1: ("#2B5F8A", "#7DB4DE"),
        .c2: ("#7A5230", "#D3AE98"),
        .c3: ("#1F6F78", "#6CC3CB"),
        .c4: ("#6D3A6E", "#C998CA"),
        .c5: ("#566A1C", "#B5C46A"),
        .c6: ("#4A4A9A", "#A5A5E6"),
        .c7: ("#475569", "#A9B7C9"),
        .c8: ("#7D4FA0", "#C2A0E0")
    ]

    @Test("There are eight hues with fixed ids c1 to c8")
    func ids() {
        #expect(PersonHue.allCases.map(\.rawValue).sorted() == ["c1", "c2", "c3", "c4", "c5", "c6", "c7", "c8"])
    }

    @Test("Each hue has the documented light and dark value", arguments: PersonHue.allCases)
    func values(hue: PersonHue) throws {
        let want = try #require(Self.expected[hue])
        #expect(hue.pair.light.hex == want.light, "\(hue.rawValue) light")
        #expect(hue.pair.dark.hex == want.dark, "\(hue.rawValue) dark")
    }

    @Test("The assignment order is c1, c5, c4, c2, c3, c6, c7, c8, each hue once")
    func assignmentOrder() {
        #expect(PersonHue.assignmentOrder == [.c1, .c5, .c4, .c2, .c3, .c6, .c7, .c8])
        #expect(Set(PersonHue.assignmentOrder) == Set(PersonHue.allCases))
    }

    @Test("Names match the design language")
    func names() {
        let names = PersonHue.assignmentOrder.map(\.displayName)
        #expect(names == ["Blue", "Olive", "Plum", "Cocoa", "Teal", "Indigo", "Slate", "Violet"])
    }

    @Test("The tint is the hue at 16% over the surface, opaque")
    func tintIsSixteenPercentOverSurface() {
        #expect(ThemeTint.person == 0.16)
        for hue in PersonHue.allCases {
            for mode in ThemeMode.allCases {
                let surface = ThemeTokenTable.rgb(.surface, mode)
                let expected = ThemeBlend.blend(hue.pair.rgb(mode), over: surface, opacity: 0.16)
                #expect(hue.tintPair.rgb(mode) == expected, "\(hue.rawValue) \(mode)")
            }
        }
    }

    @Test("Initial on its 16% tint reaches 4.5:1 in light mode", arguments: PersonHue.allCases)
    func lightContrast(hue: PersonHue) {
        let ratio = ThemeContrast.ratio(hue.pair.rgb(.light), hue.tintPair.rgb(.light))
        #expect(ratio >= 4.5, "\(hue.rawValue) light \(ratio)")
    }

    @Test("Initial on its 16% tint reaches 4.5:1 in dark mode, Plum at 4.48:1 (documented)", arguments: PersonHue.allCases)
    func darkContrastFloor(hue: PersonHue) {
        let ratio = ThemeContrast.ratio(hue.pair.rgb(.dark), hue.tintPair.rgb(.dark))
        if hue == .c4 {
            // Documented exception: large bold initial, 3:1 is the bar.
            #expect(ratio >= 4.4 && ratio < 4.5, "Plum dark \(ratio)")
        } else {
            #expect(ratio >= 4.5, "\(hue.rawValue) dark \(ratio)")
        }
    }

    @Test("The design language claims 4.7:1 in dark mode for all but Plum; every hue but Indigo meets it")
    func darkContrastClaim() {
        for hue in PersonHue.allCases where hue != .c4 && hue != .c6 {
            let ratio = ThemeContrast.ratio(hue.pair.rgb(.dark), hue.tintPair.rgb(.dark))
            #expect(ratio >= 4.7, "\(hue.rawValue) dark \(ratio)")
        }
        // Indigo dark measures 4.57 over the surface: the claim in the document fails. Reported, values not changed.
        withKnownIssue("Design language claims >= 4.7:1 for Indigo dark; measured 4.57 over the surface") {
            let ratio = ThemeContrast.ratio(PersonHue.c6.pair.rgb(.dark), PersonHue.c6.tintPair.rgb(.dark))
            #expect(ratio >= 4.7)
        }
    }

    @Test("Person hues that share a hex with a metric colour are exactly those five (v2.1: Violet is Surprise)")
    func sharedHexWithMetrics() {
        let metricHexes = Set(MetricColor.allCases.flatMap { [$0.pair.light.hex, $0.pair.dark.hex] })
        let shared = PersonHue.allCases.filter {
            metricHexes.contains($0.pair.light.hex) && metricHexes.contains($0.pair.dark.hex)
        }
        #expect(Set(shared) == [.c1, .c4, .c2, .c3, .c8])
    }
}
