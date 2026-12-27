import 'ui.dart';
import 'trades.dart';

class JournalCalendar extends ConsumerStatefulWidget {
  const JournalCalendar({super.key});
  @override
  ConsumerState<JournalCalendar> createState() => _CalendarState();
}

class _CalendarState extends ConsumerState<JournalCalendar> {
  late DateTime selected = day(ref.read(journalProvider).user.now);

  @override
  Widget build(BuildContext c) {
    final journal = ref.watch(journalProvider).data;
    final p = journal.profile!;
    final today = day(p.now);
    final first = DateTime.utc(selected.year, selected.month);
    final count = DateTime.utc(first.year, first.month + 1, 0).day;
    final events = activityDays(journal);
    final trades = events[selected] ?? [];
    final stats = Stats.period(journal, selected, 0);
    final entered = trades.where((t) => day(p.wall(t.time)) == selected).length;
    final dots = <DateTime, Color>{};
    for (final entry in events.entries) {
      final date = entry.key;
      if (date.year != first.year || date.month != first.month) continue;
      final exits = Stats(
        entry.value.where((t) => !t.open && day(p.wall(t.exit)) == date),
      );
      dots[date] = exits.netR > 0
          ? c.green
          : exits.netR < 0
          ? c.red
          : c.blue;
    }
    void change(int n) =>
        setState(() => selected = DateTime.utc(first.year, first.month + n));
    Widget cell(int n) {
      if (n < 1 || n > count) return const SizedBox.shrink();
      final date = DateTime.utc(first.year, first.month, n);
      final on = date == selected;
      final dot = dots[date];
      return Semantics(
        selected: on,
        label: '${dateText(date)}, ${events[date]?.length ?? 0} trade',
        child: Press(
          Center(
            child: AnimatedContainer(
              duration: motion(c),
              width: 40,
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: on ? actionBlue : Colors.transparent,
                border: date == today
                    ? Border.all(color: c.blue, width: 1.4)
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '$n',
                        style: TextStyle(
                          color: on ? Colors.white : c.ink,
                          fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: dot == null
                          ? Colors.transparent
                          : on
                          ? Colors.white
                          : dot,
                    ),
                    child: const SizedBox.square(dimension: 5),
                  ),
                ],
              ),
            ),
          ),
          onTap: () => setState(() => selected = date),
        ),
      );
    }

    return Screen(
      'Kalender',
      trailing: TextButton(
        onPressed: () => setState(() => selected = today),
        child: const Text('Hari ini'),
      ),
      [
        CardBox(
          padding: 12,
          Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Bulan sebelumnya',
                    onPressed: () => change(-1),
                    icon: Icon(CupertinoIcons.chevron_left, color: c.blue),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${months[first.month - 1]} ${first.year}',
                        style: heading,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Bulan berikutnya',
                    onPressed: () => change(1),
                    icon: Icon(CupertinoIcons.chevron_right, color: c.blue),
                  ),
                ],
              ),
              small,
              Row(
                children: [
                  for (final d in weekdays)
                    Expanded(
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            d.substring(0, 3),
                            style: c.hint.copyWith(fontSize: 12),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              small,
              for (int row = 0; row * 7 < count + first.weekday - 1; row++)
                SizedBox(
                  height: 46,
                  child: Row(
                    children: [
                      for (int j = 0; j < 7; j++)
                        Expanded(child: cell(row * 7 + j + 2 - first.weekday)),
                    ],
                  ),
                ),
              const Divider(height: 24),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  for (final (title, color) in [
                    ('R positif', c.green),
                    ('R negatif', c.red),
                    ('Nol / entry', c.blue),
                  ])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.circle_fill, color: color, size: 7),
                        const SizedBox(width: 5),
                        Text(title, style: c.hint.copyWith(fontSize: 12)),
                      ],
                    ),
                ],
              ),
              small,
            ],
          ),
        ),
        gap,
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${dateText(selected)} · ${p.zone}', style: heading),
              small,
              if (trades.isEmpty)
                Text('Tidak ada trade yang dibuka atau ditutup.', style: c.hint)
              else ...[
                Text(
                  '$entered dibuka · ${stats.closed.length} ditutup · ${stats.over} overtrade',
                  style: c.hint,
                ),
                if (stats.closed.isNotEmpty) ...[
                  const Divider(height: 24),
                  for (final entry in stats.totals.entries)
                    Roller(
                      '${format(entry.value, sign: true)} ${entry.key}',
                      style: heading.copyWith(
                        color: entry.value < 0
                            ? c.red
                            : entry.value > 0
                            ? c.green
                            : c.ink,
                      ),
                    ),
                  Text(
                    'Net R  ${format(stats.netR, sign: true)}R',
                    style: c.hint,
                  ),
                ],
              ],
            ],
          ),
        ),
        gap,
        TradeList(trades, key: ValueKey(selected)),
      ],
    );
  }
}
