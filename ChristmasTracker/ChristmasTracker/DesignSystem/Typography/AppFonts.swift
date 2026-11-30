//
//  AppFonts.swift
//  ChristmasTracker
//
//  Registers the bundled Nunito variable fonts at runtime (process scope), so no Info.plist
//  UIAppFonts entry is needed. Safe to call any number of times from any thread: the work runs once.
//  The fonts are variable (weight axis only; italic is a separate file), so a weight is chosen with
//  the `wght` variation, see `AppFontFactory`.
//

import CoreText
import Foundation

nonisolated enum AppFonts {

    /// Bundled font files (resource name, extension).
    static let files: [(name: String, ext: String)] = [
        ("Nunito-VariableFont_wght", "ttf"),
        ("Nunito-Italic-VariableFont_wght", "ttf")
    ]

    /// Family name the variable fonts register under.
    static let family = "Nunito"

    /// PostScript name of the italic regular instance (the italic file is a separate font).
    static let italicRegularName = "NunitoItalic-Regular"

    /// Registers both files once. Returns true when every file is registered (including already registered).
    @discardableResult
    static func registerAll() -> Bool {
        registered
    }

    // A static let initializer runs exactly once, thread-safely.
    private static let registered: Bool = {
        var allRegistered = true
        for file in files {
            guard let url = Bundle(for: BundleToken.self).url(forResource: file.name, withExtension: file.ext) else {
                allRegistered = false
                continue
            }
            var error: Unmanaged<CFError>?
            if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error) {
                let code = error.map { CFErrorGetCode($0.takeRetainedValue()) }
                // 105 = kCTFontManagerErrorAlreadyRegistered: another caller (or a previous launch phase) did it.
                if code != 105 { allRegistered = false }
            }
        }
        return allRegistered
    }()

    private final class BundleToken {}
}
