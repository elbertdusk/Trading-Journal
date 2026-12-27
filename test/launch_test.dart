import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jurnal_trading/database.dart';
import 'package:jurnal_trading/main.dart';
import 'package:jurnal_trading/paperclip.dart';
import 'package:jurnal_trading/ui.dart';

import 'font.dart';
import 'journal_test.dart' show profile;

void main() {
  loadTestFont();
  JournalStore journal({bool registered = false}) {
    final db = JournalDb(NativeDatabase.memory());
    addTearDown(db.close);
    return JournalStore(
      db,
      Directory.systemTemp,
      Journal(registered ? profile() : null, const [], const []),
    );
  }

  Future<void> launch(
    WidgetTester tester,
    Future<JournalStore> Function() open, {
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(390, 844),
        ).copyWith(disableAnimations: reduceMotion),
        child: LiquidGlassWidgets.wrap(
          theme: const GlassThemeData.minimal(),
          child: Bootstrap(open: open),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Paperclip finishes before first-run setup and does not replay', (
    tester,
  ) async {
    var calls = 0;
    final firstRun = journal();
    await launch(tester, () async {
      ++calls;
      return firstRun;
    });
    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.text(paperclipName), findsOneWidget);
    expect(find.byType(JournalApp), findsNothing);
    await tester.pump(const Duration(milliseconds: 1100));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Pilih tampilan'), findsOneWidget);
    expect(find.byKey(const ValueKey('paperclip-curtain')), findsNothing);
    expect(find.byType(Brand), findsOneWidget);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(find.byKey(const ValueKey('paperclip-curtain')), findsNothing);
    expect(calls, 1);
  });

  testWidgets('Slow database holds final frame and waits for a saved profile', (
    tester,
  ) async {
    final opening = Completer<JournalStore>();
    final store = journal(registered: true);
    await launch(tester, () => opening.future);
    await tester.pump(const Duration(seconds: 4));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(JournalApp), findsNothing);
    opening.complete(store);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.text('Net PnL hari ini'), findsOneWidget);
    expect(find.byKey(const ValueKey('paperclip-curtain')), findsNothing);
  });

  testWidgets('Reduce Motion fades in and retry does not restart the reveal', (
    tester,
  ) async {
    var calls = 0;
    final firstRun = journal();
    await launch(tester, () async {
      if (++calls == 1) throw StateError('storage');
      return firstRun;
    }, reduceMotion: true);
    await tester.pump(const Duration(milliseconds: 360));
    expect(find.text('Coba lagi'), findsOneWidget);
    expect(find.byType(ShaderMask), findsNothing);
    await tester.tap(find.text('Coba lagi'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 180));
    expect(find.text('Pilih tampilan'), findsOneWidget);
    expect(find.byKey(const ValueKey('paperclip-curtain')), findsNothing);
    expect(calls, 2);
  });
}
