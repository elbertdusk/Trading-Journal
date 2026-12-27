import 'dart:convert';

import 'package:intl/intl.dart';

typedef RowData = Map<String, Object?>;
const ratings = ['A', 'AA', 'AAA', 'S', 'S+'];
const sides = ['BUY', 'SELL'];
const outcomes = ['WIN', 'LOSS', 'BE'];
const sessions = ['ASIA', 'LONDON', 'OVERLAP', 'NEW_YORK'];
const emotions = [
  'Tenang',
  'FOMO',
  'Serakah',
  'Takut',
  'Balas Dendam',
  'Percaya Diri',
];
const units = ['USD', 'IDR', 'Poin'];
const levels = ['Pemula', 'Menengah', 'Berpengalaman'];
const styles = ['Scalper', 'Day Trader', 'Swing Trader', 'Position Trader'];
const symbols = [
  'XAUUSD',
  'EURUSD',
  'GBPUSD',
  'USDJPY',
  'BTCUSD',
  'IDX',
  'ETHUSD',
  'NAS100',
];
const weekdays = [
  'Senin',
  'Selasa',
  'Rabu',
  'Kamis',
  'Jumat',
  'Sabtu',
  'Minggu',
];
const periods = ['Harian', 'Mingguan', 'Bulanan', 'Semua'];
const months = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

String two(int n) => n.toString().padLeft(2, '0');
String hour(int minutes) => '${two(minutes ~/ 60)}:${two(minutes % 60)}';
String dateText(DateTime d) =>
    '${d.day} ${months[d.month - 1].substring(0, 3)} ${d.year}';
String stamp(DateTime d) => '${dateText(d)} · ${hour(d.hour * 60 + d.minute)}';
String format(num n, {int digits = 2, bool sign = false}) {
  final f = NumberFormat.decimalPattern('id_ID')
    ..maximumFractionDigits = digits;
  return '${sign && n > 0 ? "+" : ""}${f.format(n)}';
}

double? number(String input) {
  final parsed = double.tryParse(input.trim().replaceAll(',', '.'));
  return parsed != null && parsed.isFinite ? parsed : null;
}

DateTime instant(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

// Calendar values have UTC fields so adding a day always advances one calendar day.
DateTime clockTime(DateTime at, bool wib) {
  final d = wib ? at.toUtc().add(const Duration(hours: 7)) : at.toLocal();
  return DateTime.utc(
    d.year,
    d.month,
    d.day,
    d.hour,
    d.minute,
    d.second,
    d.millisecond,
  );
}

DateTime fromClock(DateTime wall, bool wib) => wib
    ? DateTime.utc(
        wall.year,
        wall.month,
        wall.day,
        wall.hour,
        wall.minute,
      ).subtract(const Duration(hours: 7))
    : DateTime(wall.year, wall.month, wall.day, wall.hour, wall.minute).toUtc();
DateTime day(DateTime date) => DateTime.utc(date.year, date.month, date.day);
DateTime monday(DateTime date) =>
    day(date).subtract(Duration(days: date.weekday - 1));
String session(DateTime wall) => switch (wall.hour) {
  >= 5 && < 14 => 'ASIA',
  >= 14 && < 20 => 'LONDON',
  >= 20 && < 23 => 'OVERLAP',
  _ => 'NEW_YORK',
};
double? rewardRisk(String side, double entry, double sl, double tp) {
  final direction = side == 'BUY' ? 1 : -1;
  final risk = (entry - sl) * direction;
  final reward = (tp - entry) * direction;
  if (risk <= 0 || reward <= 0 || !(reward / risk).isFinite) return null;
  return reward / risk;
}

class Profile {
  String name = '', username = '', level = '', style = '';
  String? photo;
  List<String> instruments = [], methods = [];
  List<int> days = [1, 2, 3, 4, 5];
  int start = 480, end = 1020, limit = 3, reminderTime = 1140;
  bool strict = true, wib = true, reminder = false;
  Profile();
  Profile.read(RowData r) {
    name = r['full_name'] as String;
    username = r['username'] as String;
    photo = r['photo_path'] as String?;
    level = r['experience_level'] as String;
    style = r['trading_style'] as String;
    instruments = List<String>.from(
      jsonDecode(r['instruments_json'] as String),
    );
    methods = List<String>.from(jsonDecode(r['custom_methods_json'] as String));
    days = List<int>.from(jsonDecode(r['active_days_json'] as String));
    start = r['trading_hours_start'] as int;
    end = r['trading_hours_end'] as int;
    limit = r['max_daily_trades'] as int;
    strict = r['strict_mode_enabled'] == 1;
    reminder = r['reminder_enabled'] == 1;
    reminderTime = r['reminder_minutes_of_day'] as int;
    wib = r['session_timezone_basis'] == 'WIB';
  }
  String get zone => wib ? 'WIB' : 'Lokal';
  DateTime wall(DateTime time) => clockTime(time, wib);
  DateTime get now => wall(DateTime.now());
  Profile copy() => Profile.read(row);
  RowData get row => {
    'id': 1,
    'full_name': name.trim(),
    'username': username.trim(),
    'photo_path': photo,
    'experience_level': level,
    'trading_style': style,
    'instruments_json': jsonEncode(instruments),
    'active_days_json': jsonEncode(days),
    'trading_hours_start': start,
    'trading_hours_end': end,
    'max_daily_trades': limit,
    'strict_mode_enabled': strict ? 1 : 0,
    'custom_methods_json': jsonEncode(methods),
    'reminder_enabled': reminder ? 1 : 0,
    'reminder_minutes_of_day': reminderTime,
    'session_timezone_basis': wib ? 'WIB' : 'LOCAL',
    'has_completed_onboarding': 1,
  };
  bool get valid =>
      name.trim().isNotEmpty &&
      username.isNotEmpty &&
      !RegExp(r'\s').hasMatch(username) &&
      levels.contains(level) &&
      styles.contains(style) &&
      instruments.isNotEmpty &&
      [...instruments, ...methods].every((i) => i.trim().isNotEmpty) &&
      days.isNotEmpty &&
      days.every((d) => d >= 1 && d <= 7) &&
      [start, end, reminderTime].every((m) => m >= 0 && m < 1440) &&
      start != end &&
      limit >= 1 &&
      limit <= 100;
}

class Trade {
  final RowData row;
  const Trade(this.row);
  int get id => row['id'] as int;
  String get instrument => row['instrument'] as String;
  String get side => row['direction'] as String;
  String get method => row['method'] as String;
  String get rating => row['setup_rating'] as String;
  String get market => row['session'] as String;
  String get emotion => row['entry_emotion'] as String;
  String get note => row['note'] as String;
  String? get before => row['before_photo_path'] as String?;
  String? get after => row['after_photo_path'] as String?;
  String? get result => row['result'] as String?;
  String get unit => row['pnl_unit'] as String? ?? 'USD';
  bool get open => row['status'] == 'OPEN';
  bool get be => row['is_breakeven'] == 1;
  bool get over => row['is_overtrade'] == 1;
  double price(String key) => (row[key] as num).toDouble();
  double get entry => price('entry_price');
  double get initial => price('initial_sl');
  double get stop => price('current_sl');
  double get target => price('tp_price');
  double get pnl => open ? 0 : price('pnl_value');
  double get r => open ? 0 : price('r_multiple');
  DateTime get time => instant(row['entry_time'] as int);
  DateTime get exit => instant(row['exit_time'] as int);
  List<String> get notes =>
      List<String>.from(jsonDecode(row['running_notes_json'] as String));
  double multiple(double exitPrice) =>
      (side == 'BUY' ? 1 : -1) * (exitPrice - entry) / (entry - initial).abs();
  bool matches(String query, Map<String, Set<String>> filters) {
    final haystack = [
      instrument,
      method,
      note,
      ...notes,
      row['evaluation'],
    ].join(' ').toLowerCase();
    return haystack.contains(query.trim().toLowerCase()) &&
        filters.entries.every(
          (f) => f.value.isEmpty || f.value.contains(row[f.key]?.toString()),
        );
  }

  Trade updateStop(double sl, double tp, String text, DateTime at) {
    final ms = at.millisecondsSinceEpoch;
    return Trade({
      ...row,
      'current_sl': sl,
      'tp_price': tp,
      'is_breakeven': sl == entry ? 1 : 0,
      'be_updated_at': sl == entry && !be ? ms : row['be_updated_at'],
      'updated_at': ms,
      'running_notes_json': jsonEncode([
        ...notes,
        if (text.trim().isNotEmpty) text.trim(),
      ]),
    });
  }
}

class Journal {
  final Profile? profile;
  final List<Trade> trades;
  final List<RowData> reviews;
  const Journal(this.profile, this.trades, this.reviews);
  List<Trade> entries(DateTime date) =>
      trades.where((t) => day(profile!.wall(t.time)) == day(date)).toList();
  bool atLimit(DateTime date) => entries(date).length >= profile!.limit;
  RowData? review(DateTime date) => reviews
      .where((r) => r['week_start'] == monday(date).millisecondsSinceEpoch)
      .firstOrNull;
}

class Stats {
  final List<Trade> closed;
  final int over;
  Stats(Iterable<Trade> trades)
    : closed = trades.where((t) => !t.open).toList()
        ..sort((a, b) => a.exit.compareTo(b.exit)),
      over = trades.where((t) => t.over).length;
  factory Stats.period(Journal journal, DateTime date, int period) {
    final p = journal.profile!;
    bool inside(DateTime time) {
      final d = p.wall(time);
      return switch (period) {
        0 => day(date) == day(d),
        1 => monday(date) == monday(d),
        2 => date.year == d.year && date.month == d.month,
        _ => true,
      };
    }

    // Attribute realized results to exit dates, discipline to entry dates.
    return Stats._(
      journal.trades.where((t) => !t.open && inside(t.exit)).toList()
        ..sort((a, b) => a.exit.compareTo(b.exit)),
      journal.trades.where((t) => t.over && inside(t.time)).length,
    );
  }
  Stats._(this.closed, this.over);
  int count(String result) => closed.where((t) => t.result == result).length;
  double? get rate {
    final wins = count('WIN'), n = wins + count('LOSS');
    return n == 0 ? null : 100 * wins / n;
  }

  double get netR => closed.fold(0.0, (a, t) => a + t.r);
  List<String> get available =>
      units.where((u) => closed.any((t) => t.unit == u)).toList();
  List<double> cumulative(String unit) {
    final values = [0.0];
    for (final t in closed.where((t) => t.unit == unit)) {
      values.add(values.last + t.pnl);
    }
    return values;
  }

  Map<String, double> get totals => {
    for (final u in available) u: cumulative(u).last,
  };
  Map<String, Stats> breakdown(String column) {
    final groups = <String, List<Trade>>{};
    for (final t in closed) {
      (groups[t.row[column] as String] ??= []).add(t);
    }
    return groups.map((name, items) => MapEntry(name, Stats(items)));
  }
}

/// Times use the wall-clock fields of the profile's selected zone. A session
/// belongs to the weekday on which it starts, including after midnight.
({bool active, DateTime boundary}) sessionWindow(Profile p, DateTime now) {
  for (int offset = -1; offset <= 7; offset++) {
    final date = day(now).add(Duration(days: offset));
    if (!p.days.contains(date.weekday)) continue;
    final start = date.add(Duration(minutes: p.start));
    if (start.isAfter(now)) return (active: false, boundary: start);
    final end = date.add(
      Duration(minutes: p.end + (p.end < p.start ? 1440 : 0)),
    );
    if (end.isAfter(now)) return (active: true, boundary: end);
  }
  throw StateError('Pilih minimal satu hari aktif.');
}

/// Index both ends of each trade without listing a round trip twice.
Map<DateTime, List<Trade>> activityDays(Journal journal) {
  final days = <DateTime, List<Trade>>{};
  final p = journal.profile!;
  for (final t in journal.trades) {
    final start = day(p.wall(t.time));
    (days[start] ??= []).add(t);
    if (!t.open) {
      final end = day(p.wall(t.exit));
      if (start != end) (days[end] ??= []).add(t);
    }
  }
  return days;
}
