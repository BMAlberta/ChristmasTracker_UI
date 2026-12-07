# Christmas Tracker iOS: design language

Status: draft v2.1 from the design chat, 2026-11-29 (v1 was 2026-11-26); v2.1 adds the m-surprise metric token (3.3) after the List detail spec found the Surprise pill using the Violet person hue as a status colour. Changes in v2: person hues checked and given a usage rule and a client-side assignment rule (section 3.2); three stat cells instead of four (5.1, 5.2); chart toggle placement (5.11); the person-hue API ask removed (section 10). Source of truth for values is the published prototypes (see the end). Where this doc and a prototype disagree, tell the design chat; one of them is wrong.

Per-screen specs refer to this doc and do not repeat it. Nothing here changes the API or the capability model.

---

## 1. Principles

1. **Capability, not role.** Visibility and actions come from capability flags. The blind recipient sees nothing that hints at hidden content. Design never invents a state the API cannot express.
2. **Calm by default, loud only for problems.** Green is the base. Cranberry means error, over budget or delete, and nothing else. Wrapped is cocoa.
3. **Words, not colour alone.** Every status carries an icon and text. Colour is reinforcement.
4. **Say what is wrong, say what is missing.** A disabled primary button names what is missing. Errors appear after blur, with an icon and text.
5. **No confirm dialogs except destructive ones.** Reversible actions just happen, with a toast or an in-place change.
6. **Accessible first.** 44pt targets, Dynamic Type everywhere, VoiceOver labels, Reduce Motion, contrast checked in both themes.
7. **One setting, one place.** View-style settings are one control with options, not several toggles.

## 2. Typeface

Nunito (rounded), weights 400 to 800. Bundle the font; do not rely on a system fallback for layout. Numbers use tabular figures wherever amounts line up in a column.

All sizes scale with Dynamic Type. The prototypes use a `--s` multiplier (0.9 to 1.9) to test this. In SwiftUI use `@ScaledMetric` or text styles mapped to these roles.

| Role | Size (pt at 100%) | Weight | Used for |
|---|---|---|---|
| Screen title | 28 | 800, tracking -0.01em | Header h1 on dashboard, stats, profile |
| Sentence | 15 | 600 | Personal-state sentence under the title |
| Headline | 22 | 800 | Sheet and detail titles |
| Amount (large) | 21 to 24 | 800 | Spent / Left on cards |
| Button | 17 (compact 16) | 800 | Primary and secondary buttons |
| Row title | 16 | 700 | List rows, settings rows |
| Body | 16 | 600 | Field values |
| Secondary | 13 to 14 | 600 to 700 | Row subtitles, helper text |
| Pill / tag | 12 | 800 | Status pills, tags |
| Section label | 11.5, uppercase, tracking 0.12em | 800 | Group headers |
| Stat label | 10 to 10.5, uppercase, tracking 0.06em | 800 | KPI cell labels |
| Tab label | 11 | 700 | Tab bar |

Rule: never go below 10pt at 100%. KPI labels use `minimumScaleFactor` only as a last resort; prefer wrapping.

## 3. Colour

### 3.1 Neutrals and brand

| Token | Light | Dark |
|---|---|---|
| bg | #FAF9F7 | #0F1A17 |
| secondary bg | #F2EFEA | #162622 |
| surface (cards, sheets' content) | #FFFFFF | #1E2E2A |
| line | #E2E2E2 | #2C3F3A |
| text | #1F2933 | #E6ECEA |
| text2 (secondary) | #6B7280 | #9AA5A1 |
| primary (green) | #1F4D3A | #4FA58A |
| on-primary | #FFFFFF | #0F1A17 |
| accent (cranberry) | #B23A48 | #E06A75 |
| highlight (gold) | #D6B25E | #E4C76A |

These come from theme.pdf and the iOS Theme folder. **The theme.pdf update is pending** (section 11).

Seasonal accent: the app has a light seasonal accent (`--season`, default cranberry) that is customizable later (birthdays). It decorates; it never carries meaning.

### 3.2 Person hues (identity)

Eight hues, one per person you shop for, reused everywhere that person appears on the device (lists, stats, purchases, budgets). Your own list is brand green, not a person hue.

Token ids are fixed (the prototypes and specs use them). The assignment order below is separate from the ids.

| Id | Name | Light | Dark | Assignment order |
|---|---|---|---|---|
| c1 | Blue | #2B5F8A | #7DB4DE | 1 |
| c5 | Olive | #566A1C | #B5C46A | 2 |
| c4 | Plum | #6D3A6E | #C998CA | 3 |
| c2 | Cocoa | #7A5230 | #D3AE98 | 4 |
| c3 | Teal | #1F6F78 | #6CC3CB | 5 |
| c6 | Indigo | #4A4A9A | #A5A5E6 | 6 |
| c7 | Slate | #475569 | #A9B7C9 | 7 |
| c8 | Violet | #7D4FA0 | #C2A0E0 | 8 |

The hues avoid red and gold on purpose, because those carry budget meaning.

**Assignment (client-side, no API).** The first time the app sees a person id it gives that person the next unused hue in the assignment order, and saves the choice on the device against the person id. A person keeps their hue across lists, years and sessions on that device. With more than eight people the order starts again at the first hue. The saved choices are cleared at sign out. Two devices (or the web) can show different hues for the same person; the initial and the name are always shown next to a hue, so this is cosmetic. The order puts the five most distinct hues first, because most families have three to five recipients. Plum and Violet, and Indigo and Violet, are the closest pairs (in dark mode too close to separate by hue alone) and only meet in a family of seven or eight.

**Usage rule (keeps identity apart from meaning).** Five hues are the same hex as metric colours: Blue is Spent, Plum is Budget, Cocoa is Wrapped, Teal is In transit, Violet is Surprise. Violet is last in the assignment order, so it only appears on a person in a family of eight. That is accepted, and kept safe by this rule:
- Person hues appear only on avatar tiles, on budget bars and chart slices that sit beside the person's name (not on item progress bars, see 5.10), and on the person's own icon tile. They never colour a number or a status.
- Metric colours appear only on numbers, stat cells, icons and pills that carry their own label ("Spent", "Budget", "Wrapped"). They never colour a person.
- A person hue and a metric colour never share one component. On Stats, the share bar and the "who you spent on" list use hues; the SPENT figure above them uses the metric colour and its label.
- Colour never identifies a person alone: the initial and the name are always present.

Use: avatar tile fill is the hue at 16% over the surface, with the initial in the full hue. Chart slices and bars use the full hue.

Contrast, checked 2026-11-29 and corrected 2026-11-30: every hue as the initial on its 16% tint is at least 4.6:1 in light mode and at least 4.48:1 in dark mode (Plum 4.48, Indigo 4.57, the rest above 4.7). Avatar initials are at least 16pt bold, which counts as large text, so 3:1 is the bar and every hue clears it. The own-list brand green initial in dark mode measures 3.73:1 and also relies on the large-text bar.

### 3.3 Metric colours (meaning, not identity)

| Token | Light | Dark | Meaning |
|---|---|---|---|
| m-bought | #2A7262 | #5BB79B | Bought, delivered, done |
| m-spent | #2B5F8A | #7DB4DE | Money spent |
| m-budget | #6D3A6E | #C998CA | Budget |
| m-wrap | #7A5230 | #D3AE98 | Wrapped (cocoa) |
| m-route | #1F6F78 | #6CC3CB | Shipping, in transit |
| m-surprise | #7D4FA0 | #C2A0E0 | Surprise (hidden from the recipient); always with a dashed outline, a sparkle and the word |

### 3.4 Contrast rules (all checked live in the prototypes)

- Gold on white is 2.0:1. Use gold only as a **fill behind dark text**, never as text or an icon on a light surface.
- Text inside any tint uses `text`, never the tint colour. Tint colour is allowed for icons and for large numbers that pass AA.
- Coloured numbers use the darker numeric green in light mode (replaces the brighter green in the old theme).
- Each prototype has a live contrast table in the notes panel. A change to any token must keep every row passing in both themes.

## 4. Spacing, radii, elevation

- Page gutter 16pt. Card inner padding 12 to 16pt. Section label top padding 20pt.
- Radii: header bottom corners 32, sheet top corners 28, cards 20, buttons 18 (compact 16), tinted stat cells 14, icon tiles 13 (the small 24pt group tile: 8), avatars 13 to 14, pills 8 (tags 10), chips fully round.
- Cards are flat: surface fill and a 1pt line border. No shadows on cards. Elevation appears only on sheets (scrim behind), the floating toggle pill and the selected segment.
- Header: brand-green gradient, rounded bottom, a faint seasonal motif at 16% opacity. In dark mode the header is a tinted dark green, with `text` on top.
- Safe areas respected. The tab bar is 78pt including home-indicator inset.

## 5. Components

### 5.1 Header (dashboard, stats, profile)

Title and a one-sentence personal state ("Grandma is $1.00 over"). Optional row of three tinted stat cells beneath on the dashboard (Bought, Spent, Budget left). The sentence carries the state in words with an icon: check for the calm tone, exclamation circle for alert, triangle for warn, and the gift icon when there is no tone. A check never appears on a sentence that is not good news ("You haven't bought anything yet"). Cards that follow are not part of the header.

### 5.2 Stat cell

Tinted background (metric colour at low opacity over the surface), label in caps, number in the metric colour, small unit line. Three across at default size; they reflow to two rows at large Dynamic Type. Icon tiles show only when there is room.

### 5.3 Row (the workhorse)

Minimum height 64pt. Leading tile (icon tile or person avatar, 40pt), a title, an optional secondary line, then a trailing amount or chevron. The whole row is the target. Rows sit in a card with 1pt separators.

### 5.4 Icon tile

Rounded square, the hue at 16% over the surface, icon in the full hue. Used for settings rows and group labels. The group label has a small tile (about 24pt) before the uppercase text.

### 5.5 Pills and tags

Pill: icon plus word, 24pt tall, 8pt radius, tinted background, text always `text`. Variants: mine/bought (green tint), route/shipped, wrapped (cocoa tint), surprise (dashed outline, violet tint), line (outline only, for "Not shipped yet"). Over-budget tag is cranberry tint, icon plus "Over by $X". Neutral and Archived chips: secondary background, 1pt line border, text `text`, so they do not wash out in light mode.

Priority is shown as bars plus the word (see the item spec). The priority-to-words map is provisional.

### 5.6 Buttons

- **Primary:** green fill, 54pt tall (48 compact), radius 18. One per screen.
- **Secondary:** surface fill, 1.5pt line border, same size.
- **Banner button** (Retry, Dismiss, decided 2026-12-06): a compact variant of the secondary button for buttons inside an error or notice banner. Surface fill, 1.5pt line border, label in `primary` (at least 4.5:1 on the surface in both themes; measured 9.63:1 light and 4.79:1 dark), 17pt (scaled) weight 800, radius 16. Height hugs the label: 10pt vertical padding above and below the text, 44pt minimum, 16pt horizontal padding; at accessibility sizes it keeps the same 10pt padding and grows with the label. Never the system `.bordered` grey fill, which reads as disabled on a tinted banner. One shared component, used by every banner (list detail, purchase, forms, Dashboard).
- **Destructive:** cranberry fill only inside the destructive sheet. Otherwise destructive actions are plain text rows in cranberry. One non-destructive exception, a named variant of the shared button: "Record anyway" in the budget check step, because it confirms going over budget, which cranberry means. It has no destructive VoiceOver role.
- **Circular nav buttons:** 44pt, on the header.
- Disabled primary shows what is missing in its label ("Add an amount"), not a greyed-out "Save".
- A primary button docks above the tab bar or the keyboard in an action bar with a fade, so it never hides content. Compare the bar's content before rebuilding on blur or the first tap is lost (implementation note).

### 5.7 Fields

Grouped inside a card, 52pt rows, label above the value in caps, 1pt separators. Errors appear after blur: icon plus one-line text under the field, cranberry icon, `text` colour for the words.

### 5.8 Sheets

28pt top radius, grab bar, content on `bg`, scrim behind. Used for pickers, manage actions, destructive confirmation, the Face ID offer and "Appearance". Destructive sheets spell out the consequences in plain words (budget and shipping effects for deleting a purchase, for example) and name the thing being deleted.

### 5.9 Chips and segmented controls

Chips: fully round, 44pt high, a pressed state fills with the primary colour and uses on-primary text. Used for year and filters. Segmented controls (chart style, list view style) are a pill track with a lifted selected segment. Icon-only segments need VoiceOver labels.

### 5.10 Progress bars and share bars

6pt bar for budgets, in the person's hue. Item progress bars (items bought out of items on a list) are not budget bars: filled segments use `m-bought` and open segments the neutral line colour, so a person hue never sits beside a number it shares a hex with (decided 2026-12-01). The share bar is 14pt with gaps between segments. Over-limit rows say so in words as well as colour.

### 5.11 Charts

Default is the share bar, chosen for compactness. A two-option segmented control (bar and donut icons, 44pt, each labelled) sits in the "Who you spent on" header and switches to a donut with the total in the centre. The choice is remembered on the device and exists only in the Stats view. Slice colours equal the person hues. A list of the same values always sits below the chart: charts are not tappable, and VoiceOver needs the numbers. In SwiftUI use `SectorMark` for the donut.

### 5.12 Empty, loading, error

- **Empty:** a tinted tile with a relevant icon, a short bold line, one sentence of help, one action.
- **Loading:** skeleton blocks in the shape of the real content, shimmering. With Reduce Motion, static.
- **Error (full-error state):** shown when a screen has nothing to display and cannot load. The same card as empty, centered in the content area: a tinted tile (cranberry tint, `exclamationmark.circle` in cranberry), a bold line naming what failed ("Couldn't load your lists"), one sentence of cause and help in plain words taken from the shared failure policy, the line "Nothing was lost" where that is true (a failed read always; never claim it for a failed write unless it is), and one primary button, "Retry" (48pt tall, width hugging the label plus 24pt each side). The card is centered horizontally and optically centered vertically (about 40% from the top of the content area), inside a scroll view with a bottom inset for the tab bar, so Retry stays reachable at accessibility sizes. Words are `text`, never cranberry. It is one VoiceOver element for the message, then the button. The banner (below) is for errors that sit above content that is still shown, and for form and action errors. One component builds the full-error state for every screen; screens do not compose their own.
- **Banner:** inline, 18pt radius. Cranberry tint for errors, gold tint for warnings, neutral for notices.

### 5.13 Toasts

Short, bottom, above the tab bar, about 2 seconds, for reversible success only. Errors never use a toast.

## 6. Navigation

- Bottom tab bar with three tabs: **Lists, Stats, Profile**. It stays at three.
- Push for drill-in, sheet for short tasks and confirmations, full-screen cover only for entry and update-required.
- Forms and budget editors hide the tab bar while open.
- Second doors are fine: Budgets and Purchases open from Stats and from Profile (Money group). Contextual links go to Purchases from a list's menu and from an item you bought, and to a budget from the over-budget note.

## 7. Entry and system screens

Standalone centred-card screens, not an extension of the dashboard header. Brand mark B (scene header) is the default for sign-in and create account. Email only; no Sign in with Apple. Sign-in has "Keep me signed in", on by default (matches the web, `rememberMe`).

- **Face ID:** an offer sheet after the first sign-in or sign-up, a Profile switch, a Face ID button on sign-in, and an unlock screen. Logout keeps the Keychain token so Face ID can sign in again. Turning Face ID off deletes the saved sign-in (API ask A9).
- **Update required** blocks the entire app, including sign-in (HTTP 426). No retry; offer the update link.
- Support email: support@bmalberta.com. The family code is sent to people separately by the admin; copy must not imply that family members share it.

## 8. Motion

- Sheets 0.3s ease. Cross-fades 0.15 to 0.2s. Nothing bounces.
- Reduce Motion: no slide, no shimmer, no cross-fade; instant swaps.
- No motion carries meaning on its own.

## 9. Accessibility checklist (applies to every screen)

- Targets at least 44 x 44pt; rows at least 64pt high.
- Dynamic Type through at least the second accessibility size (190% in the prototype slider); layouts reflow, nothing truncates silently.
- Every icon-only control has a label; every chart has a text equivalent.
- State is always words plus icon.
- Contrast passes AA in light and dark (contrast tables in each prototype's notes).
- Focus order follows reading order; sheets trap focus; the header sentence is one VoiceOver element.

## 10. Data and API asks that design depends on

For the orchestrator (not decided here):
- Forgot-password endpoint (A10 deferred) and the biometric endpoint (A9).
- Per-purchase `wrapped` in the list response; per-list "bought by you" counts.
- Item `canEdit` and `canDelete` false on archived lists.
- Recent purchases from `GET /purchases?limit=5`.
- Budget candidate people built on the client.
- Pagination approach for purchases is open (Brian is working it through).
- Display-name fallback when cleared: to confirm.
- Gallery item view needs product images.
- Birthday event-date field: unknown.

Decided, no API needed: person hues are assigned and stored on the device (section 3.2).

## 11. Known gaps before this is final

- theme.pdf needs updating: Nunito, the eight hues (with the assignment order and usage rule) and metric colours, wrapped moved to cocoa, darker numeric green, and the iOS Theme folder hex values reconciled.
- The prototype uses a hand-drawn line icon set. The real app should decide between SF Symbols and this set (open question; the specs give an SF Symbols mapping).
- Brian's real app icon arrives at final specs; the prototype's gift art is a placeholder, and the home-screen icon direction is the dimensional treatment.
- The priority-to-words map is provisional.
- Seasonal accent customization for birthdays is not designed.
- The Dashboard prototype still draws item progress bars in the person's hue; the real app uses `m-bought` (5.10).
- The prototypes were not republished for the hue assignment order; they assign hues in their own sample order. The order in 3.2 governs the real app.

## 12. Prototype index

Dashboard, List detail, Item detail, Forms, Profile (with Money group), Entry and Help, Statistics/Budgets/Purchases. Each has a scenario switcher, light and dark, a text-size slider, and notes. Links are in the design chat and the project.
