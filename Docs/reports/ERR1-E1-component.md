# ERR1-E1 component

Branch feat/err1-full-error-state. Not committed.

## What changed
Created, in ChristmasTracker/ChristmasTracker/DesignSystem/Components/:
- FullErrorStateState.swift: `nonisolated struct FullErrorState: Equatable, Sendable` (init(what:message:), init(what:banner:), title, message with blank fallback, reassurance, actionTitle, accessibilityLabel, announcement).
- FullErrorStateView.swift: `FullErrorStateView` (centered; destructive-tint tile with AppIcons.alert, bold title, message, "Nothing was lost", PrimaryButtonStyle Retry with minHeight AppSize.minTarget; icon hidden; tile text one element, button separate; announcement on appear; optional identifiers; light, dark, large type previews).
Docs/reports/ERR1-E1-component.md (this file).
No test, ErrorStateView, screen or pbxproj edit (project uses synchronized folders).

## Commands
`scripts/test.sh ChristmasTrackerTests/FullErrorStateTests ChristmasTrackerTests/FullErrorStateSourceScanTests ChristmasTrackerTests/FullErrorStateViewRenderTests`:
```
--- xcodebuild exit status: 0 ---
--- tests: 27 passed, 0 failed, 0 skipped ---
```
`scripts/verify.sh` tail: `=== verify: OK ===` (177s total; build 10s, unit tests 93s, ui smoke 24s).

## Deviations
- Message uses textPrimaryColor and reassurance textMutedColor: there is no textSecondaryColor token.
- State file is named FullErrorStateState.swift (mirrors InlineErrorBannerState; matches the FullErrorState*.swift scan glob).
- Title font appTitle3 (bold via semibold role); icon sized by appTitle2 font so it scales with Dynamic Type; tile uses InlineErrorBannerStyle.backgroundOpacity (0.12) for the tint.

## Not done or partial
- No screenshot or simulator visual check performed; previews not rendered by me.
- VoiceOver structure and 44pt height verified only by source scan, as the tests are designed.
- Button label's minHeight sits inside PrimaryButtonStyle's own minimumHeight; both are tokens.
