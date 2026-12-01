//
//  AppTextRole.swift
//  ChristmasTracker
//
//  DSH-1: the Nunito type roles of design language section 2, as pure data plus the one place that
//  builds the SwiftUI Font. Added next to the existing text-style tokens; nothing existing changes.
//
//  Weight: the fonts are variable fonts. `Font.custom("Nunito", size:)` with `.weight(_)` selects the
//  weight axis (400 regular, 600 semibold, 700 bold, 800 via `.heavy`); proven by AppFontsTests.
//  Dynamic Type: `appText(_:)` sizes the font with @ScaledMetric relative to the role's text style.
//

import SwiftUI

nonisolated enum AppFontWeight: Int, CaseIterable, Sendable {
    case regular = 400
    case semibold = 600
    case bold = 700
    case extraBold = 800
}

nonisolated enum AppFontFactory {

    static func swiftUIWeight(_ weight: AppFontWeight) -> Font.Weight {
        switch weight {
        case .regular: return .regular
        case .semibold: return .semibold
        case .bold: return .bold
        case .extraBold: return .heavy
        }
    }

    /// Nunito at a fixed point size (the caller has already scaled it for Dynamic Type).
    static func font(size: CGFloat, weight: AppFontWeight, tabularFigures: Bool = false) -> Font {
        let base = Font.custom(AppFonts.family, fixedSize: size).weight(swiftUIWeight(weight))
        return tabularFigures ? base.monospacedDigit() : base
    }
}

nonisolated enum AppTextRole: String, CaseIterable, Sendable {
    case screenTitle
    case sentence
    case headline
    case amount
    case button
    case rowTitle
    case body
    case secondary
    case pillTag
    case sectionLabel
    case statLabel
    case tabLabel

    struct Spec: Equatable, Sendable {
        /// Point size at 100%.
        let size: CGFloat
        let weight: AppFontWeight
        /// The text style the size scales with.
        let textStyle: TypographyTextStyle
        /// Tracking in em (multiplied by the scaled size).
        var trackingEm: CGFloat = 0
        var isUppercase = false
        var usesTabularFigures = false
    }

    var spec: Spec {
        switch self {
        case .screenTitle: return Spec(size: 28, weight: .extraBold, textStyle: .largeTitle, trackingEm: -0.01)
        case .sentence: return Spec(size: 15, weight: .semibold, textStyle: .subheadline)
        case .headline: return Spec(size: 22, weight: .extraBold, textStyle: .title2)
        case .amount: return Spec(size: 22, weight: .extraBold, textStyle: .title2, usesTabularFigures: true)
        case .button: return Spec(size: 17, weight: .extraBold, textStyle: .headline)
        case .rowTitle: return Spec(size: 16, weight: .bold, textStyle: .callout)
        case .body: return Spec(size: 16, weight: .semibold, textStyle: .callout)
        case .secondary: return Spec(size: 14, weight: .semibold, textStyle: .footnote)
        case .pillTag: return Spec(size: 12, weight: .extraBold, textStyle: .caption)
        case .sectionLabel:
            return Spec(size: 11.5, weight: .extraBold, textStyle: .caption2, trackingEm: 0.12, isUppercase: true)
        case .statLabel:
            return Spec(size: 10.5, weight: .extraBold, textStyle: .caption2, trackingEm: 0.06, isUppercase: true)
        case .tabLabel: return Spec(size: 11, weight: .bold, textStyle: .caption2)
        }
    }
}

extension TypographyTextStyle {
    /// The SwiftUI text style this token names.
    var fontTextStyle: Font.TextStyle {
        switch self {
        case .largeTitle: return .largeTitle
        case .title: return .title
        case .title2: return .title2
        case .title3: return .title3
        case .headline: return .headline
        case .body: return .body
        case .callout: return .callout
        case .subheadline: return .subheadline
        case .footnote: return .footnote
        case .caption: return .caption
        case .caption2: return .caption2
        }
    }
}

private struct AppTextRoleModifier: ViewModifier {
    private let role: AppTextRole
    @ScaledMetric private var size: CGFloat

    init(role: AppTextRole) {
        self.role = role
        _size = ScaledMetric(wrappedValue: role.spec.size, relativeTo: role.spec.textStyle.fontTextStyle)
    }

    func body(content: Content) -> some View {
        let spec = role.spec
        content
            .font(AppFontFactory.font(size: size, weight: spec.weight, tabularFigures: spec.usesTabularFigures))
            .tracking(spec.trackingEm * size)
            .textCase(spec.isUppercase ? .uppercase : nil)
    }
}

extension View {
    /// Applies a Nunito type role: size (scaled with Dynamic Type), weight, tracking, case, figures.
    func appText(_ role: AppTextRole) -> some View {
        modifier(AppTextRoleModifier(role: role))
    }
}
