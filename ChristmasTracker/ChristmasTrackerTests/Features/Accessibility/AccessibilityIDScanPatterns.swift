//
//  AccessibilityIDScanPatterns.swift
//  ChristmasTrackerTests
//
//  UT1b: the one shared definition of the accessibility-identifier scan rule, used by every view scan
//  (List, Children, Members, Budget, RecordPurchase and the suites that reuse those rules).
//
//  The rule: an `accessibilityIdentifier(` argument may not contain string interpolation or
//  concatenation, EXCEPT a call of exactly the form
//      AccessibilityID.make("literal.base", id: <expression>)
//  The base must be a plain string literal (no interpolation, no concatenation). An identifier built from
//  display text stays banned: interpolation and `+` outside that exact form still fire.
//

import Foundation

nonisolated enum AccessibilityIDScanPatterns {

    /// The start of the only allowed dynamic form: `AccessibilityID.make("literal", id:`.
    static let helperPrefix = #"AccessibilityID\.make\(\s*"[^"\\]*"\s*,\s*id:"#

    /// An identifier argument with interpolation, unless the argument is the helper form.
    static let interpolation = #"accessibilityIdentifier\((?!\s*"# + helperPrefix + #")[^\n]*\\\("#

    /// An identifier argument with `+`, unless the argument is the helper form.
    static let concatenation = #"accessibilityIdentifier\((?!\s*"# + helperPrefix + #")[^\n)]*\+"#

    /// A whole identifier call whose argument is a plain literal or the helper form.
    static let literalOrHelperCall =
        #"accessibilityIdentifier\(\s*(?:"[^"\\]*"|"# + helperPrefix + #"[^\n]*\))\s*\)"#
}
