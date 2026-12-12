# Raqmify Mobile App

A hardened personal finance and shared living expense management application built with Flutter. Designed for privacy, precision integer-paisa financial arithmetic, simplified debt netting, and offline-resilient expense tracking.

---

## Architectural Overview

Raqmify strictly follows a decoupled, layered architecture:

```
+-----------------------------------------------------------------+
|                        Presentation Layer                       |
|   Screens (Dashboard, Expenses, Split Vault, Analytics, Auth)   |
|   Widgets (AppEmptyState, AppShimmer, EmeraldWave, etc.)        |
+-----------------------------------------------------------------+
                                |
                                v
+-----------------------------------------------------------------+
|                    State Management (Provider)                  |
|   AuthProvider, ExpenseProvider, SplitProvider,                 |
|   ThemeProvider, NotificationProvider, AnalyticsProvider        |
+-----------------------------------------------------------------+
                                |
                                v
+-----------------------------------------------------------------+
|                    Domain & Pure Logic Layer                    |
|   Money (Integer Paisa Value Object),                           |
|   SplitCalculator (Equal, Custom, Percentage with remainders),  |
|   NettingCalculator (Per-group & Global pairwise debts)         |
+-----------------------------------------------------------------+
                                |
                                v
+-----------------------------------------------------------------+
|                    Infrastructure & Network                     |
|   ApiClient (Dio + 401 Interceptor), SecureStorageService       |
|   (Android Keystore + PBKDF2/HMAC Salted Hashing),              |
|   PdfStatementGenerator & DownloadService (Downloads + Notif)   |
+-----------------------------------------------------------------+
```

---

## Key Features

- **Exact Split Without Total & Single-Member Splits**: In `Exact` (`Custom`) mode, the Total field is hidden and computed automatically in integer paisa as amounts are entered. Any split mode (`Equal`, `Exact`, `Percentage`) works with as few as one other group member; the payer row is optional.
- **Creator-Only Rules & Locked Shared Entries**: Only the creator/payer of a shared expense can delete it, and deletion is blocked once any non-payer share has payment activity (`PartiallyPaid`, `UnderReview`, or `Verified`). Automatic `(My Share)` entries mirrored into Personal Expenses are read-only with a lock indicator and `Group expense` chip.
- **Two-Step Swipe Delete**: Swiping left-to-right on an eligible personal expense or creator-owned SplitVault row reveals a left-aligned delete pane, opens a confirmation bottom sheet showing the title and amount, then requires PIN or biometric verification before deleting with the Rise loader and Undo snackbar.
- **Direct PDF Downloads with Notification**: Exporting a monthly statement saves `Raqmify_Statement_<Period>.pdf` directly into the device `Downloads` folder (via MediaStore on Android 10+), posts a `Statement downloaded` notification on the `raqmify_downloads` channel that opens the PDF on tap, and displays an Open/Share snackbar.
- **Partial Settlements**: Debtors can choose `Pay full` or `Pay part` (with `25%`, `50%`, `75%` quick chips and a live remaining-balance line). Approved partial payments allocate oldest-first, update split statuses to `Partly paid` (`PartiallyPaid`) or `Verified`, display progress bars and expandable pair payment history, and handle HTTP `409` balance conflicts by refreshing automatically.
- **High-Contrast PIN Capsule**: PIN dots render inside an elevated capsule container across Setup PIN and Unlock PIN so digits remain crisp over the emerald backdrop in both light and dark themes.

---

## Security Architecture

1. **Hardware-Backed Storage**: Sensitive credentials (auth tokens, PIN hash, failed lockout state) are stored in `FlutterSecureStorage`, protected by Android Keystore hardware encryption.
2. **Multi-Round Salted PIN Hashing**: PINs are never stored in plaintext. They are salted with a 16-byte cryptographically secure random salt and hashed using HMAC-SHA256 across 10,000 iterations. Verification uses constant-time comparison to prevent timing side-channel attacks.
3. **Progressive Rate Limiting & Lockout**:
   - 5 failed PIN attempts trigger a 30-second exponential backoff lockout.
   - 10 failed PIN attempts trigger automatic session invalidation and complete account logout.
4. **Network Hardening**: Cleartext HTTP traffic is disabled in production release builds via Android Network Security Config.
5. **Session Revocation**: 401 Unauthorized responses trigger an automatic token purge, storage wipe, and atomic redirection to the login screen.

---

## Backend API Contract & Endpoints

Base URL can be configured at compile time using `--dart-define=API_BASE_URL=...` (defaults to `http://localhost:5000/api` in debug mode).

| Method | Endpoint | Description |
|---|---|---|
| `POST` | `/api/auth/register` | Register new user account |
| `POST` | `/api/auth/login` | Authenticate user and obtain JWT token |
| `GET` | `/api/auth/me` | Retrieve authenticated user profile |
| `GET` | `/api/expenses` | Retrieve personal expenses list |
| `POST` | `/api/expenses` | Create personal expense record |
| `DELETE` | `/api/expenses/:id` | Delete expense record |
| `GET` | `/api/splitvault/summary` | Retrieve split vault summary, groups, and pairwise debts |
| `POST` | `/api/splitvault/groups` | Create new living group |
| `DELETE` | `/api/splitvault/groups/:id` | Delete living group |
| `POST` | `/api/splitvault/groups/join` | Join group via 8-character invite code |
| `POST` | `/api/splitvault/expenses` | Create shared split expense |
| `DELETE` | `/api/splitvault/expenses/:id` | Delete shared split expense |
| `POST` | `/api/splitvault/expenses/:id/splits/:userId/proof` | Submit per-split settlement TID proof (409 if partially paid) |
| `POST` | `/api/splitvault/expenses/:id/splits/:userId/verify` | Verify or reject per-split settlement proof |
| `POST` | `/api/splitvault/settlements` | Submit full or partial net settlement proof |
| `POST` | `/api/splitvault/settlements/:id/verify` | Approve or reject full/partial net settlement |

---

## Release Signing Configuration

To sign production release builds:
1. Generate an upload keystore:
   ```bash
   keytool -genkey -v -keystore android/app/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```
2. Create `android/key.properties` (this file is excluded in `.gitignore`):
   ```properties
   storePassword=YOUR_KEYSTORE_PASSWORD
   keyPassword=YOUR_KEY_PASSWORD
   keyAlias=upload
   storeFile=upload-keystore.jks
   ```
3. If `key.properties` is omitted, `android/app/build.gradle.kts` automatically falls back to the debug keystore for development ease.

---

## Theme System & Palette Architecture

Raqmify features a single source of truth for color tokens, wired directly into `ThemeData` across Light and Dark themes.

### Design tokens (`docs/design-tokens.md` & `AppPalette`)

Color tokens are defined in [app_palette.dart](file:///C:/Users/You_The_Real_Beast/.gemini/antigravity/scratch/raqmify/lib/core/theme/app_palette.dart) and specified alongside layout/component recipes in [design-tokens.md](file:///C:/Users/You_The_Real_Beast/.gemini/antigravity/scratch/raqmify/docs/design-tokens.md). Screens and reusable widgets resolve all colors via `AppPalette.of(context)`:

- `background`: Base canvas and scaffold background.
- `card`: Standard content cards (`#FFFFFF` light / `#202B27` dark).
- `elevated`: Floating sheets, dialogs, dropdown overlays, and loader cards.
- `inputFill`: Text field fill and inactive controls.
- `primary` / `onPrimary`: Signature emerald in light mode (`#0B3D34` / `#FFFFFF`) and vibrant mint-teal in dark mode (`#16C79A` / `#081C17`).
- `tealSoft`: Low-emphasis teal container tint for icon tiles and avatars.
- `text` / `secondary` / `hint`: Primary copy, muted metadata (`>= 12 sp`), and input hint text.
- `border` / `borderStrong` / `scrim`: Subtle borders, form input outlines, and modal backdrop scrims.
- `gold` / `goldText` / `goldSoft` / `goldBorder` / `onGold`: Reserved strictly for owe tiles/rows, pending/unpaid/under-review status chips and banners, the 60-day retention card/banner, masked eye state, invite code box, Admin badge, debug demo button, Custom split auto-calculated badge, and offline cache banner.
- `error` / `success` / `warning`: Semantic feedback tokens.
- `// brand-surface`: Intentional constant exception marker required on brand surfaces that keep deep emerald styling in both modes (Splash, Welcome & slide cards, Dashboard hero balance card, `GlassNavBar`, full-screen receipt viewer, Rise bars). Enforced automatically by `test/no_hardcoded_colors_test.dart` and WCAG contrast checks in `test/palette_contrast_test.dart`.
- **Analytics Category Palette**: `AnalyticsProvider.getCategoryColor(category, dark: isDark)` switches to high-luminance mint/gold chart colors in dark mode (`>= 5.7:1` contrast against `#202B27`).

### ThemeData Integration

`AppTheme.lightTheme` and `AppTheme.darkTheme` consume `AppPalette.light` and `AppPalette.dark`, wiring `ColorScheme`, `scaffoldBackgroundColor`, `cardTheme`, `dialogTheme`, `inputDecorationTheme` (including focus-aware `prefixIconColor`), `chipTheme`, `checkboxTheme`, `radioTheme`, `tabBarTheme`, `dropdownMenuTheme`, `popupMenuTheme`, `listTileTheme`, `floatingActionButtonTheme`, `datePickerTheme`, `timePickerTheme`, and `segmentedButtonTheme`.

---

## Performance: cache and warm-up

1. **Instant Local Startup (Chunk S1)**: `SplashScreen` animates for 1100 ms in parallel with `AuthProvider.init()`, which completes strictly from `SharedPreferences` and `FlutterSecureStorage` without blocking on `/api/auth/me`. `MainNavigationScreen` runs unawaited `auth.validateSessionInBackground()` (8 s timeout) in its initial post-frame callback.
2. **Immediate Auth Navigation (Chunk S2)**: Successful login and registration pop straight to setup/unlock/home and kick off `ExpenseProvider.fetchExpenses()` and `SplitProvider.fetchGroupsAndData()` asynchronously.
3. **Timeouts, Retry & Warm-Up (Chunk S3)**: `ApiClient` defaults to 12 s connect / 20 s receive timeouts (with 45 s per-request send/receive timeouts on receipt upload endpoints), performs a single 800 ms retry strictly on idempotent `GET` requests for transient timeouts/502/503/504 errors, and triggers `unawaited(ApiClient().warmUp())` to `/api/warmup` (6 s timeout) right at `main()` startup.
4. **Stale-While-Revalidate Local Cache (Chunk S4)**: `LocalCache` writes `{ "savedAt": ..., "data": ... }` JSON files inside the app support directory (`expenses` capped at 50 items and `summary` for SplitVault). Cached data hydrates synchronously into providers before network refreshes finish, and `LocalCache.clearUser(userId)` wipes cached files on logout or session expiry.
5. **Progressive Loading UX (Chunk S5)**: Empty initial states display theme-aware `Skeleton` placeholders, background refreshes while cached data is present show a non-blocking `SyncStatusRow` with `RaqmifyLoader(size: 16)`, and offline refresh failures display a dismissible `OfflineCacheBanner` with timestamp and Retry trigger.

---

## Signature Motion & Animation System

All motion widgets respect the system-level "Remove animations" accessibility setting (`MediaQuery.disableAnimationsOf(context)`).

### 1. `RaqmifyLoader`
- **Behavior**: Continuous looping 4-bar emerald wave animation with smooth sinusoidal phase offsets.
- **When to Use**: During background data fetching, tab synchronization, and loading placeholders.
- **Accessibility**: Automatically exposes Semantics label `"Loading"`. When animations are disabled, renders static mid-height bars.

### 2. `RaqmifySuccess`
- **Behavior**: Plays a single-shot animated checkmark with an expanding ripple ring, then invokes its `onDone` callback.
- **When to Use**: Action completion modals, group creation confirmations, settlement approval flows, and the empty-debt "All Settled" screen.
- **Accessibility**: When animations are disabled, invokes `onDone` immediately.

### 3. `RaqmifyPrivacyMark`
- **Behavior**: Three vertical bars driven by a `revealed` boolean property. In revealed mode, bars rise to staggered heights; in hidden mode, bars flatten into a quiet dimmed indicator.
- **When to Use**: Exclusively paired with privacy toggles (Dashboard hero card, SplitVault header, and Settings privacy switch).
- **Accessibility**: Exposes `"Balances visible"` and `"Balances hidden"` semantic labels.

### 4. `runWithRise` Action Runner
- **Behavior**: A unified asynchronous execution helper. Displays the Rise loader dialog only after 250 ms (preventing flicker for instant actions), guarantees at least 700 ms of visibility once shown, locks user touches and hardware back navigation, and optionally triggers `RaqmifySuccess`.
- **When to Use**: All destructive flows (group deletion, expense removal), financial proof submissions, and verification workflows.

### 5. `RaqmifyRefreshIndicator`
- **Behavior**: Pull-to-refresh control styled with the app emerald palette, providing feedback on scrollable views.

---

## Glass Navigation Bar & Appearance

- **`GlassNavBar`**: Floating bottom navigation bar with emerald glass styling, backdrop blur filter, and rounded selection indicator pill.
- **Tab Layout**: Maintains five persistent destinations: Dashboard, Expenses, Analytics, SplitVault, and Settings.
- **Content Clearance**: All scrollable screens include bottom padding of at least `kContentBottomInset` (100 dp) plus system insets to prevent the floating bar or FAB from obscuring interactive items.
- **Reduce Transparency Setting**: Configurable under `Settings > Appearance > Reduce transparency`. When enabled, switches the translucent glass backdrop to an opaque theme-aware solid surface for users who prefer minimal visual noise or reduced GPU rendering load.

---

## Development & Build Instructions

### Prerequisites
- Flutter SDK >= 3.24.0
- Android SDK Platform 34+
- Java 17

### Commands
```bash
# Install dependencies
flutter pub get

# Run static analysis (0 issues with strict rules)
flutter analyze

# Run zero-emoji audit
flutter test test/no_emoji_test.dart

# Run pure logic & unit tests
flutter test

# Run app in debug mode
flutter run

# Build release APK
flutter build apk --release --dart-define=API_BASE_URL=https://api.raqmify.app/api
```
