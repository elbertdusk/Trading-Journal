import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jurnal_trading/database.dart';
import 'package:jurnal_trading/main.dart';
import 'package:jurnal_trading/trade_form.dart';
import 'package:jurnal_trading/ui.dart';

import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'font.dart';
import 'journal_test.dart' show profile, draft, close;

Future<JournalStore> mount(WidgetTester tester, Journal journal) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final db = JournalDb(NativeDatabase.memory());
  addTearDown(db.close);
  final store = JournalStore(db, Directory.systemTemp, journal);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [journalProvider.overrideWith((ref) => store)],
      child: LiquidGlassWidgets.wrap(
        theme: const GlassThemeData.minimal(),
        child: const JournalApp(),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
  return store;
}

void main() {
  loadTestFont();
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });
  Future<void> settle(WidgetTester t) async {
    for (int i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 120));
    }
  }

  testWidgets('Pilihan tampilan disimpan dan Sistem mengikuti perangkat', (
    tester,
  ) async {
    final store = await mount(tester, const Journal(null, [], []));
    final platform = tester.platformDispatcher;
    addTearDown(platform.clearPlatformBrightnessTestValue);
    Brightness brightness() =>
        Theme.of(tester.element(find.text('Pilih tampilan'))).brightness;
    for (final (label, mode) in [
      ('Gelap', ThemeMode.dark),
      ('Terang', ThemeMode.light),
      ('Sistem', ThemeMode.system),
    ]) {
      await tester.tap(find.text(label));
      await settle(tester);
      expect(store.themeMode, mode);
      final copy = JournalStore(store.db, store.directory, store.data);
      await copy.loadPreferences();
      expect(copy.themeMode, mode);
      copy.dispose();
      for (final b in [Brightness.dark, Brightness.light]) {
        platform.platformBrightnessTestValue = b;
        await settle(tester);
        expect(brightness(), switch (mode) {
          ThemeMode.light => Brightness.light,
          ThemeMode.dark => Brightness.dark,
          _ => b,
        });
      }
    }
  });
  testWidgets(
    'Privasi Home menyembunyikan nilai dan bertahan saat dibuka ulang',
    (tester) async {
      final p = profile();
      final item = close(draft(DateTime.now()), 'WIN', 35, 'USD');
      final store = await mount(
        tester,
        Journal(p, [
          Trade({...item.row, 'id': 1}),
        ], []),
      );
      expect(find.text('+35 USD'), findsWidgets);
      await tester.tap(find.byIcon(CupertinoIcons.eye));
      await settle(tester);
      expect(find.text('+35 USD'), findsNothing);
      final copy = JournalStore(store.db, store.directory, store.data);
      await copy.loadPreferences();
      expect(copy.privateHome, isTrue);
      copy.dispose();
      await tester.tap(find.byIcon(CupertinoIcons.eye_slash).first);
      await settle(tester);
      expect(find.text('+35 USD'), findsWidgets);
    },
  );

  testWidgets('Kalender berpindah bulan dan kembali ke hari ini', (
    tester,
  ) async {
    final p = profile();
    final item = close(draft(DateTime.now()), 'WIN', 3, 'USD');
    await mount(
      tester,
      Journal(p, [
        Trade({...item.row, 'id': 1}),
      ], []),
    );
    await tester.tap(find.byIcon(CupertinoIcons.calendar).first);
    await settle(tester);
    expect(find.text('Kalender'), findsOneWidget);
    expect(find.textContaining('1 dibuka · 1 ditutup'), findsOneWidget);
    await tester.tap(find.byTooltip('Bulan sebelumnya'));
    await settle(tester);
    expect(
      find.text('Tidak ada trade yang dibuka atau ditutup.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Hari ini'));
    await settle(tester);
    expect(find.textContaining('1 dibuka · 1 ditutup'), findsOneWidget);
  });
  testWidgets('Nama dan username wajib diisi sebelum melanjutkan', (
    tester,
  ) async {
    await mount(tester, const Journal(null, [], []));
    expect(find.text('Pilih tampilan'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Nama lengkap'), findsOneWidget);
    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    expect(find.text('Nama lengkap'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'Rini');
    await tester.pump();
    await tester.tap(find.text('Lanjut'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Username'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'tidak valid');
    await tester.pump();
    expect(find.textContaining('spasi.'), findsWidgets);
  });
  testWidgets('Profil tersimpan membuka Home, Riwayat, Statistik, dan Profil', (
    tester,
  ) async {
    final p = profile();
    await mount(
      tester,
      Journal(p, [
        Trade({...draft(DateTime.now()).row, 'id': 7}),
      ], []),
    );
    expect(find.text('Net PnL hari ini'), findsOneWidget);
    for (final name in ['Riwayat', 'Statistik', 'Profil']) {
      await tester.tapAt(tester.getCenter(find.text(name).last));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 420));
      expect(tester.takeException(), isNull);
      expect(find.text(name), findsAtLeastNWidgets(2));
    }
  });
  testWidgets('Jeda 10 detik dan tahan penuh 3 detik', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                c,
                MaterialPageRoute<bool>(
                  builder: (_) => const Scaffold(body: Guard()),
                ),
              ),
              child: const Text('Mulai'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Mulai'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Batal & Tutup'), findsOneWidget);
    expect(find.text('Tahan 3 Detik untuk Lanjut'), findsNothing);
    await tester.pump(const Duration(seconds: 1));
    final target = find.text('Tahan 3 Detik untuk Lanjut');
    final short = await tester.startGesture(tester.getCenter(target));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await short.up();
    await tester.pump();
    expect(target, findsOneWidget);
    final full = await tester.startGesture(tester.getCenter(target));
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    await full.up();
    await tester.pumpAndSettle();
    expect(find.text('Mulai'), findsOneWidget);
  });
}
