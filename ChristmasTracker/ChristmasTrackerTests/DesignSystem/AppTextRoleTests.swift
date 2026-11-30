//
//  AppTextRoleTests.swift
//  ChristmasTrackerTests
//
//  DSH-1: the Nunito type roles of design language section 2: size, weight, tracking, case,
//  tabular figures, the 10pt floor and Dynamic Type scaling.
//

import CoreGraphics
import SwiftUI
import Testing
@testable import ChristmasTracker

@Suite("AppTextRole Tests")
struct AppTextRoleTests {

    /// Independent copy of the design language table: (size, weight, trackingEm, uppercase).
    static let expected: [AppTextRole: (size: CGFloat, weight: AppFontWeight, tracking: CGFloat, upper: Bool)] = [
        .screenTitle: (28, .extraBold, -0.01, false),
        .sentence: (15, .semibold, 0, false),
        .headline: (22, .extraBold, 0, false),
        .amount: (22, .extraBold, 0, false),
        .button: (17, .extraBold, 0, false),
        .rowTitle: (16, .bold, 0, false),
        .body: (16, .semibold, 0, false),
        .secondary: (14, .semibold, 0, false),
        .pillTag: (12, .extraBold, 0, false),
        .sectionLabel: (11.5, .extraBold, 0.12, true),
        .statLabel: (10.5, .extraBold, 0.06, true),
        .tabLabel: (11, .bold, 0, false)
    ]

    @Test("There are 12 roles and the table covers each")
    func roleCount() {
        #expect(AppTextRole.allCases.count == 12)
        #expect(Set(AppTextRole.allCases) == Set(Self.expected.keys))
    }

    @Test("Each role has the size, weight, tracking and case of the design language", arguments: AppTextRole.allCases)
    func specMatches(role: AppTextRole) throws {
        let want = try #require(Self.expected[role])
        let spec = role.spec
        #expect(spec.size == want.size, "\(role.rawValue) size")
        #expect(spec.weight == want.weight, "\(role.rawValue) weight")
        #expect(spec.trackingEm == want.tracking, "\(role.rawValue) tracking")
        #expect(spec.isUppercase == want.upper, "\(role.rawValue) uppercase")
    }

    @Test("The ranged roles stay inside the documented range")
    func rangedRoles() {
        #expect((21...24).contains(AppTextRole.amount.spec.size))
        #expect((13...14).contains(AppTextRole.secondary.spec.size))
        #expect((10...10.5).contains(AppTextRole.statLabel.spec.size))
        #expect((600...700).contains(AppTextRole.secondary.spec.weight.rawValue))
    }

    @Test("No role is below 10pt at 100%", arguments: AppTextRole.allCases)
    func floor(role: AppTextRole) {
        #expect(role.spec.size >= 10)
    }

    @Test("Amounts use tabular figures; no other role does")
    func tabularRoles() {
        for role in AppTextRole.allCases {
            #expect(role.spec.usesTabularFigures == (role == .amount), "\(role.rawValue)")
        }
    }

    @Test("Every role scales through a text style, so it follows Dynamic Type")
    func everyRoleHasATextStyle() {
        for role in AppTextRole.allCases {
            #expect(TypographyTextStyle.allCases.contains(role.spec.textStyle), "\(role.rawValue)")
        }
    }
}

@MainActor
@Suite("AppTextRole rendering Tests")
struct AppTextRoleRenderingTests {

    private func width(_ role: AppTextRole, _ size: DynamicTypeSize) -> CGFloat {
        AppFonts.registerAll()
        return FontMeasure.size(of: Text("Gifts for everyone").appText(role), at: size).width
    }

    @Test("Every role is wider at accessibility3 than at the default size", arguments: AppTextRole.allCases)
    func scalesWithDynamicType(role: AppTextRole) {
        let normal = width(role, .large)
        let large = width(role, .accessibility3)
        #expect(normal > 0)
        #expect(large > normal * 1.3, "\(role.rawValue): \(normal) -> \(large)")
    }

    @Test("A heavier role renders wider than a lighter one at the same size")
    func weightIsVisible() {
        // body (600) vs rowTitle (700) are both 16pt.
        #expect(width(.rowTitle, .large) > width(.body, .large))
    }

    @Test("Uppercase roles render uppercase: wider than the same lowercase text")
    func uppercaseApplied() {
        AppFonts.registerAll()
        let lower = FontMeasure.width("bought", font: AppFontFactory.font(size: 10.5, weight: .extraBold))
        let upper = FontMeasure.size(of: Text("bought").appText(.statLabel), at: .large).width
        #expect(upper > lower)
    }
}
