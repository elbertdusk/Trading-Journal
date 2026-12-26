import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as path;

import 'domain.dart';

const _tables = ['user_profile', 'trades', 'weekly_reviews'];
const _schema = [
  '''CREATE TABLE user_profile (
id INTEGER PRIMARY KEY CHECK(id=1), full_name TEXT NOT NULL, username TEXT NOT NULL,
photo_path TEXT, experience_level TEXT NOT NULL, trading_style TEXT NOT NULL,
instruments_json TEXT NOT NULL, active_days_json TEXT NOT NULL,
trading_hours_start INTEGER NOT NULL, trading_hours_end INTEGER NOT NULL,
max_daily_trades INTEGER NOT NULL, strict_mode_enabled INTEGER NOT NULL CHECK(strict_mode_enabled IN (0,1)),
custom_methods_json TEXT NOT NULL, reminder_enabled INTEGER NOT NULL CHECK(reminder_enabled IN (0,1)),
reminder_minutes_of_day INTEGER NOT NULL, session_timezone_basis TEXT NOT NULL CHECK(session_timezone_basis IN ('WIB','LOCAL')),
has_completed_onboarding INTEGER NOT NULL CHECK(has_completed_onboarding=1)) STRICT''',
  '''CREATE TABLE trades (
id INTEGER PRIMARY KEY, instrument TEXT NOT NULL, direction TEXT NOT NULL CHECK(direction IN ('BUY','SELL')),
entry_time INTEGER NOT NULL, session TEXT NOT NULL, entry_price REAL NOT NULL CHECK(entry_price>0),
initial_sl REAL NOT NULL CHECK(initial_sl>0 AND initial_sl<>entry_price), current_sl REAL NOT NULL CHECK(current_sl>0),
tp_price REAL NOT NULL CHECK(tp_price>0), is_breakeven INTEGER NOT NULL CHECK(is_breakeven IN (0,1)),
be_updated_at INTEGER, setup_rating TEXT NOT NULL, method TEXT NOT NULL,
note TEXT NOT NULL, running_notes_json TEXT NOT NULL, entry_emotion TEXT NOT NULL,
before_photo_path TEXT, status TEXT NOT NULL CHECK(status IN ('OPEN','CLOSED')),
result TEXT CHECK(result IN ('WIN','LOSS','BE')), exit_price REAL, exit_time INTEGER,
pnl_value REAL, pnl_unit TEXT CHECK(pnl_unit IN ('USD','IDR','Poin')), r_multiple REAL,
exit_emotion TEXT, evaluation TEXT, after_photo_path TEXT,
is_overtrade INTEGER NOT NULL CHECK(is_overtrade IN (0,1)), created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
CHECK(status='OPEN' OR (exit_time IS NOT NULL AND exit_time>=entry_time AND exit_price IS NOT NULL
AND exit_price>0 AND result IS NOT NULL AND pnl_unit IS NOT NULL AND pnl_value IS NOT NULL AND r_multiple IS NOT NULL))) STRICT''',
  '''CREATE TABLE weekly_reviews (
id INTEGER PRIMARY KEY, week_start INTEGER UNIQUE NOT NULL, week_end INTEGER NOT NULL,
win_rate REAL, net_pnl TEXT NOT NULL, net_r REAL NOT NULL, overtrade_count INTEGER NOT NULL,
reflection_note TEXT NOT NULL, is_completed INTEGER NOT NULL CHECK(is_completed IN (0,1)), completed_at INTEGER) STRICT''',
  'CREATE INDEX trade_time ON trades(entry_time DESC)',
];

class JournalDb extends GeneratedDatabase {
  JournalDb(super.executor);
  factory JournalDb.local(Directory directory) => JournalDb(
    NativeDatabase.createInBackground(
      File(path.join(directory.path, 'journal.db')),
    ),
  );
  @override
  int get schemaVersion => 1;
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (_) async {
      for (final sql in _schema) {
        await customStatement(sql);
      }
    },
  );

  Future<List<RowData>> _read(String query) async =>
      (await customSelect(query).get()).map((r) => r.data).toList();
  Future<Journal> load() async {
    final profile = await _read('SELECT * FROM user_profile');
    return Journal(
      profile.isEmpty ? null : Profile.read(profile.single),
      (await _read(
        'SELECT * FROM trades ORDER BY entry_time DESC,id DESC',
      )).map(Trade.new).toList(),
      await _read('SELECT * FROM weekly_reviews ORDER BY week_start DESC'),
    );
  }

  Future<void> _put(String table, RowData data, {bool replace = true}) async {
    final columns = data.keys.join(',');
    final marks = List.filled(data.length, '?').join(',');
    await customStatement(
      'INSERT ${replace ? "OR REPLACE" : ""} INTO $table ($columns) VALUES ($marks)',
      data.values.toList(),
    );
  }

  Future<void> saveProfile(Profile p) async {
    if (!p.valid) {
      throw const FormatException('Lengkapi profil terlebih dahulu.');
    }
    await _put('user_profile', p.row);
  }

  Future<void> add(Trade draft, {required bool confirmed}) =>
      transaction(() async {
        final j = await load();
        final p = j.profile!;
        final excess = j.atLimit(p.wall(draft.time));
        if (excess && p.strict && !confirmed) {
          throw const LimitReached();
        }
        if (rewardRisk(draft.side, draft.entry, draft.initial, draft.target) ==
            null) {
          throw const FormatException('Periksa kembali SL dan TP.');
        }
        await _put('trades', {
          ...draft.row,
          'is_overtrade': excess ? 1 : 0,
        }, replace: false);
        if (!p.methods.contains(draft.method)) {
          p.methods.add(draft.method);
          await saveProfile(p);
        }
      });

  Future<void> change(Trade t) async {
    if (!t.open && t.exit.isBefore(t.time)) {
      throw const FormatException('Waktu exit terlalu awal.');
    }
    await _put('trades', t.row);
  }

  Future<void> remove(int id) =>
      customStatement('DELETE FROM trades WHERE id=?', [id]);
  Future<void> review(DateTime week, Stats stats, String text) {
    final start = monday(week);
    return _put('weekly_reviews', {
      'week_start': start.millisecondsSinceEpoch,
      'week_end': start.add(const Duration(days: 6)).millisecondsSinceEpoch,
      'win_rate': stats.rate,
      'net_pnl': jsonEncode(stats.totals),
      'net_r': stats.netR,
      'overtrade_count': stats.over,
      'reflection_note': text.trim(),
      'is_completed': 1,
      'completed_at': DateTime.now().millisecondsSinceEpoch,
    });
  }

  Future<String> backup() async {
    final result = <String, Object?>{'version': 1};
    final files = <String, String>{};
    for (final table in _tables) {
      final rows = await _read('SELECT * FROM $table');
      final copies = <RowData>[];
      for (final row in rows) {
        final copy = {...row};
        for (final key in row.keys.where(
          (k) => k.endsWith('_path') && row[k] != null,
        )) {
          final file = File(row[key] as String);
          if (!await file.exists()) {
            copy[key] = null;
            continue;
          }
          final id = 'foto-${files.length}.jpg';
          files[id] = base64Encode(await file.readAsBytes());
          copy[key] = id;
        }
        copies.add(copy);
      }
      result[table] = copies;
    }
    result['media'] = files;
    return jsonEncode(result);
  }

  Future<void> restore(String text, Directory directory) async {
    final source = jsonDecode(text) as Map<String, dynamic>;
    if (source['version'] != 1 ||
        (source['user_profile'] as List).length != 1) {
      throw const FormatException('Cadangan tidak valid.');
    }
    final media = source['media'] as Map<String, dynamic>;
    final folder = await directory.createTemp('restore_');
    try {
      await transaction(() async {
        for (final table in _tables) {
          // Use SQLite's own column list. Never interpolate keys from a backup.
          final columns = (await _read(
            'PRAGMA table_info($table)',
          )).map((r) => r['name'] as String).toList();
          await customStatement('DELETE FROM $table');
          for (final raw in source[table] as List) {
            final data = raw as RowData;
            if (data.length != columns.length ||
                !columns.every(data.containsKey)) {
              throw const FormatException();
            }
            final row = {for (final key in columns) key: data[key]};
            for (final key in columns.where(
              (k) => k.endsWith('_path') && row[k] != null,
            )) {
              final id = row[key] as String;
              if (!RegExp(r'^foto-[0-9]+\.jpg$').hasMatch(id)) {
                throw const FormatException();
              }
              final bytes = base64Decode(media[id] as String);
              if (bytes.length < 4 || bytes[0] != 255 || bytes[1] != 216) {
                throw const FormatException();
              }
              final file = File(path.join(folder.path, id));
              await file.writeAsBytes(bytes);
              row[key] = file.path;
            }
            await _put(table, row, replace: false);
          }
        }
        final restored = await load();
        if (!restored.profile!.valid) {
          throw const FormatException();
        }
        for (final t in restored.trades) {
          if (!sessions.contains(t.market) ||
              !ratings.contains(t.rating) ||
              t.notes.any((n) => n.isEmpty) ||
              t.method.trim().isEmpty ||
              t.instrument.trim().isEmpty ||
              t.time.year < 1900 ||
              (!t.open &&
                  (!t.r.isFinite ||
                      !t.pnl.isFinite ||
                      t.exit.isBefore(t.time)))) {
            throw const FormatException();
          }
        }
        for (final review in restored.reviews) {
          instant(review['week_start'] as int);
        }
      });
    } catch (_) {
      await folder.delete(recursive: true);
      rethrow;
    }
  }
}

class LimitReached implements Exception {
  const LimitReached();
}

String csv(Journal journal) {
  if (journal.trades.isEmpty) {
    return '';
  }
  final columns = journal.trades.first.row.keys.toList();
  String quote(Object? value) {
    var s = value?.toString() ?? '';
    if (value is String && RegExp(r'^[\s]*[=+@-]').hasMatch(s)) {
      s = "'$s";
    }
    return '"${s.replaceAll('"', '""')}"';
  }

  final rows = [columns.join(',')];
  for (final trade in journal.trades) {
    rows.add(
      columns
          .map((key) {
            final value = trade.row[key];
            if (value is int &&
                (key.endsWith('_time') || key.endsWith('_at'))) {
              return quote(instant(value).toIso8601String());
            }
            return quote(value);
          })
          .join(','),
    );
  }
  return '\uFEFF${rows.join("\r\n")}\r\n';
}
