# ERR1-E1 red tests

Branch feat/err1-full-error-state. No production code written. Not committed.

## Files created
- ChristmasTracker/ChristmasTrackerTests/DesignSystem/FullErrorStateTests.swift (Swift Testing, pure state: titles for all 7 nouns, message passthrough, blank/whitespace fallback, reassurance, "Retry", label order/once-each/no icon words, announcement == label, init(what:banner:), Equatable)
- ChristmasTracker/ChristmasTrackerTests/DesignSystem/FullErrorStateSourceScanTests.swift (scans of DesignSystem/Components/FullErrorState*.swift: no raw colors/spacing/fonts, no lineLimit/minimumScaleFactor, circle icon not triangle, no "Try Again", PrimaryButtonStyle, minHeight with AppSize.minTarget, text colors not Color.primaryColor, onAppear + AccessibilityNotification.Announcement, identifiers, accessibilityLabel)
- ChristmasTracker/ChristmasTrackerTests/DesignSystem/FullErrorStateViewRenderTests.swift (ImageRenderer via existing FontMeasure.size: renders, taller than 44, grows at accessibility5, long message wraps at accessibility5, width not exceeded)
- Docs/reports/ERR1-E1-red-tests.md (this file)

No existing file edited.

## Command
scripts/test.sh (tail):
```
destination: platform=iOS Simulator,id=75A7BAE2-47DA-428F-BE13-B49B9135A6B9 (iPhone 17, iOS 27.2)
--- simulator 75A7BAE2-47DA-428F-BE13-B49B9135A6B9 ready in 0s ---
--- xcodebuild exit status: 65 ---
--- tests: 0 passed, 0 failed, 0 skipped ---
--- test run: 17s of test execution ---
WARNING: no tests ran
--- result bundle: /tmp/ct-results-1796136886.xcresult ---
```
Build errors from `xcrun xcresulttool get build-results --path /tmp/ct-results-1796136886.xcresult | grep '"message"'` (relevant ones; the other lines are pre-existing warnings in unrelated files):
```
"message" : "Testing cancelled because the build failed."
"message" : "Cannot find type 'FullErrorState' in scope",
"message" : "Cannot find 'FullErrorStateView' in scope",
"message" : "Cannot find 'FullErrorState' in scope",   (x5)
```
Red for the right reason: the types do not exist.

## Not done or partial
- Tests have never run against an implementation, so the runtime assertions (scans, render) are unverified. Only the compile-time red was observed.
- Scan tests assume the new files are named DesignSystem/Components/FullErrorState*.swift and that the state type is declared as `struct FullErrorState:` and the view as `struct FullErrorStateView: View`.
- Scan assumptions the implementer may need to question: minimum height spelled `minHeight` with `AppSize.minTarget` (or InlineErrorBannerState.minimumButtonHeight); icon via AppIcons.alert or the literal; Retry style is `.buttonStyle(PrimaryButtonStyle())`; `destructiveColor` and a text color token appear.
- Render test cannot detect clipping directly; it uses growth in height at accessibility5 and a longer message producing a taller view as a proxy. No snapshot or pixel check. Mid-word-break is not tested.
- VoiceOver structure (one element, Retry separate, icon hidden) and the 44pt button height at runtime are only checked by source scan, not by an accessibility-tree test. No UI tests (E2).
- Test label "no icon words" also forbids the word "retry", "circle" in the label; fine for the contract as written, but flag if the label legitimately includes them.
