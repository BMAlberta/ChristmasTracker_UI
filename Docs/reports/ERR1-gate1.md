# ERR1 Gate 1: one full-error state

Source: Docs/design/ios-design-language.md 5.12 (Error, full-error state); Docs/design/ios-spec-01-dashboard.md v2.2 section 12. Branch `feat/err1-full-error-state`, from main after the DSH1b merge. One commit per story.

## Contract slice

None. No networking or API model work. Reads `LoadBanner` (message, retryTargets) from the existing `LoadFailurePolicy` outcome `.fullError`.

## New interface: yes (full pipeline)

In `DesignSystem/Components/`:

```swift
nonisolated struct FullErrorState: Equatable, Sendable {
    /// `what` is a noun phrase: "your lists", "this list", "this item", "your children",
    /// "your stats", "your purchases", "your budget".
    init(what: String, message: String)
    let title: String            // "Couldn't load <what>"
    let message: String          // the policy sentence (LoadBanner.message), fallback if blank
    let reassurance: String      // "Nothing was lost"
    let actionTitle: String      // "Retry"
    var accessibilityLabel: String   // title, message, reassurance, joined for one element
    var announcement: String
}

struct FullErrorStateView: View {
    init(
        state: FullErrorState,
        onRetry: @escaping () -> Void,
        messageIdentifier: String? = nil,
        retryIdentifier: String? = nil
    )
}
```

Convenience for screens: `FullErrorState(what:banner:)` taking a `LoadBanner`.

## Acceptance criteria (E1, the component)

1. Layout: centered in the content area. A tinted tile (destructive tint, `AppRadius`/tokens only) holding `exclamationmark.circle` in the destructive color. Below it the bold title line, the one policy sentence, "Nothing was lost", and one primary "Retry" button. Words use the text colors, never cranberry.
2. Title is exactly "Couldn't load <what>". Message is the policy sentence; blank message falls back to `InlineErrorBannerState.fallbackMessage`. Reassurance is "Nothing was lost" (full-error is only ever a failed read).
3. Accessibility: the tile, title, message and reassurance are one element (label from `accessibilityLabel`, icon hidden); the Retry button is its own element after it. The announcement is posted when the view appears. Retry is at least 44pt high. Works at accessibility sizes (wraps, button stays reachable, no mid-word break).
4. Identifiers: optional `messageIdentifier` for the message element and `retryIdentifier` for the button, like `InlineErrorBanner`.
5. Tokens only (AppColors, AppTextRole or existing font roles, AppSpacing, AppRadius, AppSize, AppIcons). No lineLimit or minimumScaleFactor.
6. Previews: light, dark, large type.
7. `ErrorStateView` is deleted in E2 once nothing uses it (E1 leaves it in place).

## Acceptance criteria (E2, scan change and migration)

1. `UX1aErrorScanTests` rule 4 changes once for every scanned folder: `ErrorStateView`, `ListErrorBanner`, `ListErrorDismissal`, `ListArchiveCompletion` stay banned; `FullErrorStateView` is allowed. New rule: a scoped screen file does not build its own error tile or card (no `exclamationmark.circle`, no "Couldn't load" literal outside DesignSystem).
2. Rule 5 (no ad-hoc Try Again/Retry literal outside DesignSystem) stays. Rule 6 (InlineErrorBanner( required in error screens) stays for stale and action errors.
3. All eight screens render `FullErrorStateView` for the policy outcome `.fullError`, with these nouns: Dashboard "your lists"; List detail "this list"; Create list child load "your children"; Item detail "this item"; Children "your children"; Stats "your stats"; Purchase history "your purchases"; Budget editor "your budgets" (picker load failure). Existing retry behavior, identifiers and policy outcomes are unchanged.
4. Stale, merged and two-banner outcomes still use `InlineErrorBanner`.
5. Existing tests that look for the old banner on a full-error screen are updated and the changes disclosed in the report.
6. `ErrorStateView.swift` and its references in the other scan tests are removed.

## Acceptance criteria (E3)

Screenshot check of the full-error state on at least Dashboard and one pushed screen, light, dark, accessibility5. Viewed by the acceptance reviewer. Handoff note.

## Scope

- E1: `DesignSystem/Components/FullErrorState*.swift`, tests under `ChristmasTrackerTests/DesignSystem/`.
- E2: the eight screens' views and view state, `ChristmasTrackerTests/Features/Shared/UX1aErrorScanTests.swift`, the other scan tests that mention `ErrorStateView`, UI page objects and tests that touch a full-error screen, mock fixtures only if a full-error fixture is missing.
- Not in scope: the stale banner design, `LoadFailurePolicy` outcomes, copy changes other than the shared title, retry semantics.
