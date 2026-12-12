# Raqmify design tokens and dark-mode rules

Put this file in the repo at `docs/design-tokens.md`. Every UI chunk says "read docs/design-tokens.md".
Colours come from `AppPalette.of(context)` (`lib/core/theme/app_palette.dart`). Never hardcode a colour in a screen.

## 1. Token cheat sheet

| Token | Dark | Light | Use |
|---|---|---|---|
| `background` | `#171F1D` | `#F7F8F6` | screen |
| `card` | `#202B27` | `#FFFFFF` | cards, tiles |
| `elevated` | `#27352F` | `#FFFFFF` | dialogs, bottom sheets, menus |
| `inputFill` | `#1B2622` | `#F1F4F2` | text fields, inset chips |
| `primary` | `#16C79A` | `#0B3D34` | active states, icons, links, primary button fill |
| `onPrimary` | `#101817` | `#FFFFFF` | text and icons ON a primary fill |
| `text` | `#E8EFEB` | `#101817` | headings, titles, amounts |
| `secondary` | `#A6B5AE` | `#61716D` | dates, captions, counts, subtitles |
| `hint` | secondary at 80% | `#61716D` | placeholders |
| `border` / `borderStrong` | `#35443D` / `#4A5A53` | `#E2EAE5` / `#C9D5CE` | card outline / input outline |
| `tealSoft` | primary at 14% | primary at 8% | icon tiles, avatar circles (primary icon inside) |
| `gold` / `goldText` | `#D4AF6B` / `#D4AF6B` | `#D4AF6B` / `#8A6A1F` | gold fills and icons / gold TEXT |
| `goldSoft` / `goldBorder` | gold at 14% / 35% | gold at 14% / 40% | gold chips and outlines |
| `onGold` | `#101817` | `#101817` | text on a SOLID gold fill |
| `error`, `warning`, `success` | `#FF6B6B`, gold, teal | `#D92D20`, `#8A6A1F`, emerald | states |
| `scrim` | 70% black | 50% black | behind dialogs |

Contrast is enforced by `test/palette_contrast_test.dart`.

## 2. Component recipes (use exactly these)

| Component | Recipe |
|---|---|
| Card | `p.card`, 1 dp `p.border`, radius 20 |
| Icon tile | 44 dp, radius 14, fill `p.tealSoft`, icon `p.primary` (never emerald `#0B3D34` on dark) |
| Avatar circle (every person, also non-payers) | fill `p.tealSoft`, initial in `p.primary` bold |
| Text field | theme default (fill `inputFill`, outline `borderStrong`, focus `primary`); prefix icon `p.secondary`, focused `p.primary`; hint `p.hint`; label `p.secondary` |
| Selected chip / segment | fill `p.primary`, label and check `p.onPrimary` |
| Unselected chip | fill `p.card`, 1 dp `p.border`, label `p.text` |
| Checkbox and radio | selected: fill `p.primary`, check `p.onPrimary`; unselected: 1.5 dp `p.borderStrong` outline |
| Primary button | fill `p.primary`, text `p.onPrimary` (never a dark emerald fill with white text in dark mode) |
| Secondary button | outlined `p.borderStrong`, text `p.primary` |
| Destructive | outlined or text `p.error` |
| Tab bar | theme `tabBarTheme` only: selected `p.primary`, unselected `p.secondary`, indicator `p.primary` (delete local overrides) |
| Section header icon | `p.primary` |
| Dialog and sheet | theme default (`p.elevated`); no local `isDark ? Color(...)` |
| Heading / title / amount text | `p.text` |
| Date, caption, "N Records Found" | `p.secondary` (minimum 12 sp) |

## 3. Gold: "normal" level (use ONLY these places)

1. Money you OWE: tile, row or chip = `goldSoft` fill + `goldBorder` outline + `goldText` label/amount (money you will RECEIVE stays teal).
2. Pending states ("Under review", "Pending", pending sync): `goldSoft` fill + `goldText` label + clock icon.
3. Alerts: the 60-day retention banner and notification type "alert": `goldSoft` background, `gold` icon, `goldText` title.
4. Privacy masked state: eye icon `p.gold` when amounts are hidden.
5. Group invite code: `goldText` text inside a `goldBorder` outline box.
6. "Auto-calculated" badge on a derived payer share: `goldSoft` + `goldText`.
7. Charts: gold stays one series colour (bills/utilities) only.

Never: gold body text on light backgrounds (use `goldText`), white text on gold, gold for errors, big solid gold areas, gold and teal text in one line, gold on more than about 8 percent of a screen.

## 4. Mapping table (replace what you find)

| Found in code | Replace with |
|---|---|
| `isDark ? Color(0xFF1B2422) : Colors.white` (dialogs, sheets) | `p.elevated` |
| `Color(0xFF141E1C)`, `Color(0xFF1E2826)` (cards, tiles) | `p.card` |
| `Color(0xFF24322F)`, `AppColors.surfaceSubtle` (fields) | `p.inputFill` |
| `Color(0xFF1A3831)`, `Color(0xFF162421)` (icon tiles) | `p.tealSoft` |
| `Color(0xFF68D391)` or any light green text | `p.primary` |
| `Colors.white`, `AppColors.darkInk` as text/icon colour | `p.text` |
| `Colors.white70`, `AppColors.textMuted`, `textMutedSecondary` | `p.secondary` (hints: `p.hint`) |
| `AppColors.deepEmerald` as icon/text colour | `p.primary` |
| `AppColors.deepEmerald` as button fill with white text | `p.primary` fill + `p.onPrimary` text |
| `AppColors.darkBorder`, `borderLight`, `borderCard`, `borderSubtle` | `p.border` (inputs: `p.borderStrong`) |
| `AppColors.errorRed` | `p.error` |
| `AppColors.mutedGold` as fill/icon; as text | `p.gold`; `p.goldText` |
| `AppColors.pendingOrange` | gold pending recipe above |
| `AppColors.successGreen` | `p.success` |
| `Colors.black54` (scrims) | `p.scrim` |

Allowed exceptions, each marked `// brand-surface`: emerald hero gradients, welcome slides, splash screen, login wave header, receipt viewer background, chart series colours.

## 5. Analytics category colours

Light mode keeps the current set. Dark mode uses this set (each at least 5.7:1 on the dark card; the old Food `#0B3D34` was 1.2:1 and Housing `#1A6553` was 2.1:1, i.e. invisible):

| Category | Dark colour |
|---|---|
| food | `#5EE6BE` |
| housing, rent | `#35B596` |
| transport, transportation, travel | `#16C79A` |
| groceries, grocery | `#A5E4CF` |
| bill, bills, utilities | `#D4AF6B` |
| education | `#E8C98F` |
| health, medical | `#7FD1B5` |
| shopping | `#CFEBE1` |
| entertainment | `#5AB7A6` |
| other (default) | `#A6B5AE` |
