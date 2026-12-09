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
|   PdfStatementGenerator (Local TTF fonts, Urdu support)         |
+-----------------------------------------------------------------+
```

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
| `POST` | `/api/splitvault/expenses/:id/splits/:userId/proof` | Submit settlement TID proof |
| `POST` | `/api/splitvault/expenses/:id/splits/:userId/verify` | Verify or reject settlement proof |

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

### Theme Tokens (`AppPalette`)

Color tokens are accessed anywhere in the presentation layer using `AppPalette.of(context)`:

- `background`: Base canvas and scaffold background.
- `card`: Elevated content containers, cards, and bottom sheets.
- `elevated`: Floating surfaces, dropdown overlays, and high-elevation modals.
- `primary`: Signature deep emerald brand accent.
- `onPrimary`: High-contrast foreground text/icon color for elements resting on primary surfaces (dark ink on teal in dark mode, crisp white in light mode).
- `text`: High-emphasis primary headings and numbers.
- `secondary`: Supporting descriptions, metadata, and timestamps (minimum 12 sp).
- `gold`: Accent highlight for debt warnings, badges, and attention elements.
- `goldText`: Readable gold treatment strictly for text elements.
- `border`: Subtle card borders and list separators.
- `borderStrong`: Form input outlines and focused control indicators.
- `inputFill`: Text field surfaces and inactive filter chip backgrounds.
- `error`: Form validation errors, destructive actions, and critical notifications.
- `success`: Completed settlements, payment verification, and positive sync badges.
- `warning`: Pending reviews, expiring notices, and temporary retention warnings.

### ThemeData Integration

`AppTheme.lightTheme` and `AppTheme.darkTheme` consume `AppPalette.light` and `AppPalette.dark` respectively, establishing consistent global defaults for `ColorScheme`, `scaffoldBackgroundColor`, `cardTheme`, `dividerColor`, `inputDecorationTheme`, `elevatedButtonTheme`, and `chipTheme`.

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
