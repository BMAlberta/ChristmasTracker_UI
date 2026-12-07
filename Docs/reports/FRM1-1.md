# FRM1-1: Shared form anatomy

Branch `feat/frm1-forms`. Solo mode. Not committed, not pushed. No screen was rebuilt; these are the pieces later stories use.

## What changed

New, `DesignSystem/Components/Forms/` (all with previews):
- `FormActionBarState.swift`: pure `FormActionBarState` (ordered checks, first applicable label wins, ready and busy labels, `isDimmed`, `tap` = submit / revealErrors / ignore) and `FormActionBarPlacement` (pinned 54pt, 48 compact; end of content at accessibility sizes, 14pt padding).
- `FormActionBar.swift`: the primary button (dimmed but tappable, spinner when busy, caller-supplied identifier).
- `FormScreen.swift`: scroll body; pins the bar above keyboard with a fade, or moves it to the end of the scroll content at accessibility sizes; interactive keyboard dismiss.
- `FormCloseCircle.swift`: 44pt close circle (reuses `CircleIconButton`), identifier passed in.
- `FormDiscardRule.swift` / `FormDiscardGuard.swift`: "Discard changes?", Discard (destructive, `form.discard.confirm`), Keep editing (`form.discard.keepEditing`), `interactiveDismissDisabled` while dirty or saving; `.formDiscardGuard(...)`, `.formDiscardBackGuard(...)` (pushed screens), `FormDiscardRule.request(...)` for the close circle.
- `KeyboardDoneToolbar.swift`: `.keyboardDoneToolbar(onDone:)`, id `buy.keyboardDone`.
- `FormErrorTiming.swift`: generic pure type; error shows after blur or `revealAll()`, never while typing.
- `FormFieldRow.swift` (+ `formFieldAccessibility`, `FormRowSeparator`), `FormCard.swift`, `FormGroupLabel.swift`, `FormRadioRow.swift` (+ `formRadioGroup`), `FormFieldErrorRow.swift`.

New, tokens: `DesignSystem/Spacing/FormMetrics.swift`, `DesignSystem/Colors/FormTintTable.swift` (tint opacities; `Color.formUnselectedRingColor` = text at 58%, in Colors because only that folder may derive opacity from the text token).

New, items: `Features/Items/Components/ItemImageStatusState.swift` (pure states, host-only extraction, id constant), `ItemImageStatusRow.swift` (live region, id `item.imageStatus`).

Edited: `AppButtonStyles.swift` (`PrimaryButtonStyle.minimumHeight` optional, default unchanged), `AppIcons.swift` (`close`, `image`, not in `all`), `ItemThumbnail.swift` (optional `fixedSide`, so the 64pt thumbnail reuses the one AsyncImage file), `ManagePurchaseView.swift` (`ManagePurchaseContent` only: dirty = shipping or notes `update != nil`, busy = saving or deleting; guard plus back guard; no purchase or budget logic touched), `SurfaceSourceScanTests.swift` (allowlist entry for `FormCard.swift`).

Banner (item 5): `InlineErrorBanner` already uses the shared `BannerButtonStyle` and supports `.retry` and `.dismiss`; nothing added, no second style (pinned by `FormChromeScanTests`).

Tests added: `FormActionBarStateTests`, `FormErrorTimingTests`, `FormDiscardRuleTests`, `FormChromeTokenTests` (metrics, contrast both themes), `FormChromeScanTests`, `ItemImageStatusStateTests`.

## Contrast (measured from real tokens, both themes, all pass)
Unselected ring (text 58%) on card >= 3:1; error text and caps label on the error tint >= 4.5:1, error icon >= 3:1; text and caps label on focused tint >= 4.5:1; text on selected radio tint >= 4.5:1; muted caps on card >= 4.5:1; selected ring on selected tint >= 3:1. Finding: muted text on the selected 12% tint is 4.39:1 in light, so the selected radio subtitle uses `text` (design language 3.4); pinned by a test.

## Commands and raw output
Attempts (stuck detector): 1) first test run did not compile (test-side: missing `import CoreGraphics`, then `Field` enum main-actor isolation). 2) Suite compiled; 6 real failures (AsyncImage only allowed in `ItemThumbnail`, destructive button needs `.tint(Color.destructiveColor)`, hand-built card scan, muted contrast above). Different signatures, progress. 3) all green. No test failed in isolation-only fashion; no flaky suspects.

```
scripts/build.sh   -> ** BUILD SUCCEEDED **
scripts/test.sh
--- xcodebuild exit status: 0 ---
--- tests: 6904 passed, 0 failed, 0 skipped ---
scripts/verify.sh
   0s  derived spec
  10s  build
  15s  configuration check
 119s  unit tests
  63s  ui smoke
   6s  TrackerAPI package tests
   0s  import audit
  13s  release script tests
   0s  destination script tests
   8s  simulator lock script tests
   1s  ui-test script tests
 235s  total
=== verify: OK ===
```
Screenshot: not performed (the components are not mounted on any screen yet; previews only).

## Deviations
- Primary button shape: spec and design language 5.6 say radius 18; the shipped `PrimaryButtonStyle` is a capsule and `ButtonChromeScanTests` pins `Capsule`. The action bar reuses it (height 54/48 via the new `minimumHeight`). Capsule kept for consistency.
- Field value font is the `body` role (16, 600, per design language 2); spec 7.1 says 17. Field label uses `pillTag` (12, 800) with 0.48pt tracking (0.04em).
- Form card radius 20 (spec) vs `appCard()` 12: `FormCard` is hand-built and allowlisted.
- Close circle scales with Dynamic Type up to 56pt (shared `CircleIconButton`), 44pt at default.
- Done toolbar: shared modifier created, but `RecordPurchaseQuickForm.swift` still has its own copy of the same button (same id). I did not touch it: `Features/Purchases/Views/` is scoped "Manage purchase discard only".
- Manage purchase is a pushed screen, not a sheet: the discard guard also hides Back while dirty and substitutes a Back button that asks (id `form.backButton`, not in the spec). No close circle added there.
- Not mounted on any screen, so UI identifiers are not yet in `UITestIdentifiers.swift` and no UI test exists (no screen to drive).

## Not done or partial
- Nothing is wired to a real form yet (by design; FRM1-3 to 5).
- "A tap on the dimmed button announces the first error and moves focus to that field" (spec 8): `FormErrorTiming.firstFieldToFocus` exists and is tested; the announcement exists on the field row for a newly shown error; the focus move itself is for each form (`@FocusState`).
- Radio group is a container element with a label (`formRadioGroup`); not verified with VoiceOver.
- Reduce Motion: the Looking spinner becomes a static clock; the sheet transition is not touched.
- Banner title line ("Couldn't create the list" above a body) and a custom action label ("Open the existing list") are not supported by `InlineErrorBanner` (message and fixed actions only). Not added: needs a decision.
- `AccessibilityNotification` live-region behaviour not verified on device.

## Spec ambiguities hit and not decided
1. Close circle while saving: I made the request ignored (form is locked, spec 3.4). Spec 7.4 only says swipe is disabled while saving.
2. Image row "From HOST.": host is lower-cased, port and `www.` kept (`www.example.com`). Spec says "the link's host only".
3. Error timing after a tap on the dimmed button: the field that receives focus keeps its error until the first edit, then hides until blur. Spec D3 does not cover this case.
4. Field value 17pt (spec) vs 16pt body role (design language); primary button radius 18 vs capsule (above).
5. Banner with a title and a custom button label (spec 3.4) vs the current banner API.
6. "Done above the keyboard" for fields that have a Return key: spec 5.2 says every field; the modifier is per form, so applying it to text fields is each form's choice.
