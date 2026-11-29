//
//  UITestVisualOptions.swift
//  ChristmasTracker
//
//  UT1b: applies the visual UI test options at the root: animations off, a fixed
//  Dynamic Type size and a fixed appearance. With `.none` every modifier is a no-op.
//

import SwiftUI

extension UITestLaunchOptions.DynamicTypeSizeOption {
    var dynamicTypeSize: DynamicTypeSize {
        switch self {
        case .xSmall: .xSmall
        case .small: .small
        case .medium: .medium
        case .large: .large
        case .xLarge: .xLarge
        case .xxLarge: .xxLarge
        case .xxxLarge: .xxxLarge
        case .accessibility1: .accessibility1
        case .accessibility2: .accessibility2
        case .accessibility3: .accessibility3
        case .accessibility4: .accessibility4
        case .accessibility5: .accessibility5
        }
    }
}

extension UITestLaunchOptions.AppearanceOption {
    var colorScheme: ColorScheme {
        switch self {
        case .light: .light
        case .dark: .dark
        }
    }
}

private struct UITestVisualOptionsModifier: ViewModifier {
    let options: UITestLaunchOptions

    // The options are fixed for the life of the process, so the branches never switch at runtime.
    @ViewBuilder
    func body(content: Content) -> some View {
        let base = content
            .transaction { transaction in
                if options.animationsDisabled {
                    transaction.animation = nil
                    transaction.disablesAnimations = true
                }
            }
            .preferredColorScheme(options.appearance?.colorScheme)
        if let size = options.dynamicTypeSize {
            base.dynamicTypeSize(size.dynamicTypeSize)
        } else {
            base
        }
    }
}

extension View {
    func uiTestVisualOptions(_ options: UITestLaunchOptions) -> some View {
        modifier(UITestVisualOptionsModifier(options: options))
    }
}
