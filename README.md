# Jurnal Trading — Flutter Offline-First

A trading journal app built from the PRD "Aplikasi Jurnal Trading (Flutter Offline-First)".
Everything is stored on the device (SQLite via drift + shared_preferences); there is no login,
server, or AI. The UI is in Bahasa Indonesia and uses the Liquid Glass widgets
(`liquid_glass_widgets` 1.31.0, `GlassThemeData.ios27()`).

## Run

```bash
flutter --version        # 3.41.0 or newer (built and analyzed with Flutter 3.50.3 / Dart 3.14.3)
flutter pub get
flutter run
```

The generated drift files (`*.g.dart`) are included, so `dart run build_runner build` is only needed
after editing `lib/data/database/tables.dart`.

## What is implemented

| PRD | Where | Behaviour |
| --- | --- | --- |
| F1 Onboarding | `features/onboarding` | 3-step wizard (identitas, profil trading, aturan disiplin); only shown while `has_completed_onboarding` is false; Strict Mode defaults to on. |
| F2 Input trade | `features/trade_form/trade_form_page.dart` | Instrument, BUY/SELL segmented control, entry time with automatic session, Entry/SL/TP with RR `1 : X.XX`, Setup Rating A–S+, method chips from history, note, entry emotion, Foto Before (compressed ≤1280 px, only the path is stored). |
| F3 Open trades | `home`, `trade_detail` | Set Breakeven (SL = entry, `is_breakeven`, `be_updated_at`), edit SL/TP, running notes. |
| F4 Close trade | `trade_detail/close_trade_page.dart` | WIN/LOSS/BE, exit price/time, PnL in USD/IDR/points, automatic R-multiple from the initial SL, exit emotion, evaluation, Foto After, `PhotoCompareView`. |
| F5 Session | `core/utils/session_detector.dart` | 05:00–13:59 ASIA, 14:00–19:59 LONDON, 20:00–22:59 OVERLAP, 23:00–04:59 NEW_YORK in WIB, or device time zone (setting). |
| F6 Guardrail | `trade_form/guardrail_page.dart` | When the daily limit is reached with Strict Mode on: 10 s countdown with the continue button locked and "Batal & Tutup" always active, then "Tahan 3 Detik" (hold gesture + haptic); the trade is saved with `is_overtrade = true`. |
| F7 History | `features/history` | Search plus filters (status, direction, session, rating, overtrade) and a detail page. |
| F8 Weekly review | `features/stats/weekly_review_page.dart` | Sunday card on Home, rekap Senin–Minggu, WIN/(WIN+LOSS) win rate, Net PnL/R, breakdowns per rating/session/method/emotion, "Tandai Selesai Review", personal reflection. |
| F9 Statistics | `features/stats/stats_page.dart` | Harian / Mingguan / Bulanan / Semua, cumulative PnL chart (fl_chart), same breakdowns. |
| F10 Settings | `features/profile` | Profile and discipline rules, custom instruments/methods, CSV export (share), JSON backup and restore, optional Sunday reminder. |

## Layout

```
lib/main.dart, app.dart            startup (LiquidGlassWidgets.initialize + wrap)
lib/navigation/                    main_shell (4 tabs + "+"), app_routes
lib/core/                          constants, theme, utils (session, RR, dates, stats), widgets
lib/data/database/                 drift tables, DAOs, AppDatabase, typed extensions
lib/data/repositories/            TradeRepository, ProfileRepository, ReviewRepository
lib/services/                     photo, csv, backup, notification
lib/data/providers/               riverpod providers
lib/features/                     onboarding, home, trade_form, trade_detail, history, stats, profile
```

## Decisions and deviations

- **Flutter imports**: the app uses the classic `package:flutter/cupertino.dart` (each import marked
  `// ignore: deprecated_import`) because it is the type system `liquid_glass_widgets` 1.31.0 is
  built against. With Flutter 3.50 that import is deprecated but fully functional.
- **SQLite binding**: `sqlite3_flutter_libs` (EOL) is replaced by `sqlite3` 3.x.
- **Extra columns** beyond the PRD schema: `custom_methods_json`, `reminder_enabled`,
  `reminder_minutes_of_day`, `session_timezone_basis` (profile) and `running_notes_json` (trades).
- **Profile photo**: compressed to ≤1024 px and shown as a square with a cover crop (no canvas crop).
- **Sunday reminder**: scheduled through `flutter_local_notifications` using a UTC conversion of the
  next local Sunday 19:00.
- **Pickers**: date/time fields use the classic `CupertinoDatePicker` inside `GlassModalSheet`.

## Tests

```bash
flutter test
```

`test/core_test.dart` covers session boundaries, RR and R-multiple, and week ranges.
`test/repository_test.dart` (if present) runs the repository against an in-memory database.

## Not verified in the build environment

- The app has not been run on a device or emulator, and no APK/IPA was built (no Android SDK there).
  `flutter analyze` and `flutter test` are the only checks.
- Platform permission prompts (camera, photo library, notifications) were configured but not exercised.

- **Notification permission**: `flutter_local_notifications` 23 exposes no permission-request method on the plugin class, so the app does not request `POST_NOTIFICATIONS` at runtime. On Android 13+ grant "Notifications" to Jurnal Trading in system settings for the Sunday reminder to show.
