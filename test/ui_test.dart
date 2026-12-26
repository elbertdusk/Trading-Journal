import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jurnal_trading/database.dart';
import 'package:jurnal_trading/main.dart';
import 'package:jurnal_trading/trade_form.dart';
import 'package:jurnal_trading/ui.dart';

import 'journal_test.dart' show profile, draft;

Future<void> mount(WidgetTester tester, Journal journal) async {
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
}

void main() {
  testWidgets('Nama dan username wajib diisi sebelum melanjutkan', (
    tester,
  ) async {
    await mount(tester, const Journal(null, [], []));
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
    expect(find.text('Ringkasan hari ini'), findsOneWidget);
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
