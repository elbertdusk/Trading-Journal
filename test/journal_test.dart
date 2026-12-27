import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jurnal_trading/database.dart';
import 'package:jurnal_trading/domain.dart';

Profile profile() => Profile()
  ..name = 'Dimas'
  ..username = 'dimas'
  ..instruments = ['XAUUSD']
  ..level = levels.first
  ..style = styles.first
  ..limit = 1;

Trade draft(DateTime now, {String? photo}) => Trade({
  'instrument': 'XAUUSD',
  'direction': 'BUY',
  'entry_time': now.millisecondsSinceEpoch,
  'session': 'ASIA',
  'entry_price': 100.0,
  'initial_sl': 95.0,
  'current_sl': 95.0,
  'tp_price': 110.0,
  'is_breakeven': 0,
  'setup_rating': 'AA',
  'method': 'Breakout',
  'note': 'Catatan, "awal"',
  'running_notes_json': '[]',
  'entry_emotion': 'Tenang',
  'before_photo_path': photo,
  'status': 'OPEN',
  'created_at': now.millisecondsSinceEpoch,
  'updated_at': now.millisecondsSinceEpoch,
});

Trade close(
  Trade t,
  String result,
  double amount,
  String unit, {
  DateTime? at,
}) => Trade({
  ...t.row,
  'status': 'CLOSED',
  'result': result,
  'pnl_value': amount,
  'pnl_unit': unit,
  'r_multiple': amount / 5,
  'exit_price': 100.0 + amount,
  'exit_time': (at ?? t.time).millisecondsSinceEpoch,
  'evaluation': 'Selesai',
  'exit_emotion': 'Tenang',
});

void main() {
  final date = DateTime.utc(2026, 12, 27, 5);
  test('Jadwal sesi melewati Minggu tengah malam dan batas waktu tepat', () {
    final p = profile()
      ..days = [7]
      ..start = 1320
      ..end = 120;
    final start = DateTime.utc(2026, 12, 27, 22),
        end = DateTime.utc(2026, 12, 28, 2);
    expect(sessionWindow(p, date), (active: false, boundary: start));
    expect(sessionWindow(p, start), (active: true, boundary: end));
    expect(sessionWindow(p, DateTime.utc(2026, 12, 28, 1)), (
      active: true,
      boundary: end,
    ));
    expect(sessionWindow(p, end), (
      active: false,
      boundary: start.add(const Duration(days: 7)),
    ));
  });
  test(
    'Kalender menandai hari entry dan exit, sekali untuk tanggal yang sama',
    () {
      final p = profile();
      final a = close(
        draft(date),
        'WIN',
        29,
        'USD',
        at: DateTime.utc(2026, 12, 27, 18),
      );
      final b = close(draft(date), 'LOSS', -5, 'IDR');
      final journal = Journal(p, [a, b], []);
      final days = activityDays(journal);
      expect(days[day(date)], [a, b]);
      expect(days[DateTime.utc(2026, 12, 28)], [a]);
      expect(Stats.period(journal, date, 0).totals, {'IDR': -5});
    },
  );

  test('Batas sesi WIB dan pergantian hari', () {
    for (final (h, m, s) in [
      (4, 59, 3),
      (5, 0, 0),
      (13, 59, 0),
      (14, 0, 1),
      (19, 59, 1),
      (20, 0, 2),
      (22, 59, 2),
      (23, 0, 3),
    ]) {
      final wall = DateTime.utc(2026, 12, 27, h, m);
      expect(session(clockTime(fromClock(wall, true), true)), sessions[s]);
    }
    expect(
      clockTime(DateTime.utc(2026, 12, 27, 17), true),
      DateTime.utc(2026, 12, 28),
    );
    expect(monday(date), DateTime.utc(2026, 12, 21));
  });
  test('RR, R awal, SELL, dan validasi angka', () {
    expect(rewardRisk('BUY', 100, 95, 110), 2);
    expect(rewardRisk('SELL', 100, 105, 90), 2);
    expect(rewardRisk('SELL', 100, 100, 90), isNull);
    expect(number('1,5'), 1.5);
    expect(number('NaN'), isNull);
    expect(
      Trade({
        ...draft(date).row,
        'direction': 'SELL',
        'initial_sl': 105.0,
      }).multiple(90),
      2,
    );
  });
  test('Hitungan BE, satuan dan rentang minggu terpisah', () {
    final t = draft(date);
    final stats = Stats([
      close(t, 'WIN', 10, 'USD'),
      close(t, 'LOSS', -5, 'IDR'),
      close(t, 'BE', 0, 'USD'),
    ]);
    expect(stats.rate, 50);
    expect(stats.totals, {'USD': 10.0, 'IDR': -5.0});
    expect(stats.netR, 1);
    expect(stats.cumulative('USD'), [0, 10, 10]);
    expect(Stats([close(t, 'BE', 0, 'USD')]).rate, isNull);
    final mondayExit = close(
      Trade({...t.row, 'is_overtrade': 1}),
      'WIN',
      10,
      'USD',
      at: DateTime.utc(2026, 12, 27, 17),
    );
    final j = Journal(profile(), [mondayExit], []);
    expect(Stats.period(j, date, 1).over, 1);
    expect(Stats.period(j, date, 1).closed, isEmpty);
    expect(
      Stats.period(j, date.add(const Duration(days: 1)), 1).closed.single,
      mondayExit,
    );
  });
  group('Drift SQLite', () {
    late JournalDb db;
    setUp(() async {
      db = JournalDb(NativeDatabase.memory());
      await db.saveProfile(profile());
    });
    tearDown(() async {
      await db.close();
    });
    test('Batas harian berlaku untuk posisi tertutup dan open', () async {
      await db.add(draft(date), confirmed: false);
      final t = (await db.load()).trades.single;
      final moved = t.updateStop(100, 120, 'Pantau', date);
      await db.change(moved);
      final fresh = (await db.load()).trades.single;
      expect(fresh.be, isTrue);
      expect(fresh.stop, 100);
      expect(fresh.multiple(110), 2);
      expect(fresh.notes, ['Pantau']);
      await db.change(close(fresh, 'WIN', 10, 'USD'));
      await expectLater(
        db.add(draft(date), confirmed: false),
        throwsA(isA<LimitReached>()),
      );
      await db.add(draft(date), confirmed: true);
      final j = await db.load();
      expect(j.trades.first.over, isTrue);
      expect(
        j.trades.last.matches('Pantau', {
          'result': {'WIN'},
          'setup_rating': {'AA'},
        }),
        isTrue,
      );
      expect(
        j.trades.first.matches('Breakout', {
          'result': {'WIN'},
        }),
        isFalse,
      );
      expect(j.profile!.methods, ['Breakout']);
      expect(csv(j), contains('"Catatan, ""awal"""'));
      await db.add(draft(date.add(const Duration(days: 1))), confirmed: false);
      expect((await db.load()).trades.first.over, isFalse);
    });
    test(
      'Cadangan mencakup foto dan review. Data lama aman saat pemulihan gagal',
      () async {
        final temp = await Directory.systemTemp.createTemp('journal_test');
        try {
          final photo = await File(
            '${temp.path}/before.jpg',
          ).writeAsBytes([255, 216, 255, 217]);
          await db.add(draft(date, photo: photo.path), confirmed: false);
          await db.review(date, Stats([]), 'Lebih sabar');
          final text = await db.backup();
          await db.remove((await db.load()).trades.single.id);
          await photo.delete();
          await db.restore(text, temp);
          final j = await db.load();
          expect(File(j.trades.single.before!).existsSync(), isTrue);
          expect(j.review(date)!['reflection_note'], 'Lebih sabar');
          final bad = jsonDecode(text);
          bad['trades'][0]['initial_sl'] = 100;
          await expectLater(
            db.restore(jsonEncode(bad), temp),
            throwsA(anything),
          );
          expect((await db.load()).trades.single.initial, 95);
          bad['trades'][0]['before_photo_path'] = '../outside.jpg';
          await expectLater(
            db.restore(jsonEncode(bad), temp),
            throwsFormatException,
          );
          expect((await db.load()).trades.single.instrument, 'XAUUSD');
        } finally {
          await temp.delete(recursive: true);
        }
      },
    );
  });
}
