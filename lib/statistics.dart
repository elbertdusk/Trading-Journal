import 'package:fl_chart/fl_chart.dart';

import 'ui.dart';

const dimensions = {
  'setup_rating': 'Setup rating',
  'session': 'Sesi',
  'method': 'Metode',
  'entry_emotion': 'Emosi entry',
};

class Statistics extends ConsumerStatefulWidget {
  const Statistics({super.key});
  @override
  ConsumerState<Statistics> createState() => _StatisticsState();
}

class _StatisticsState extends ConsumerState<Statistics> {
  String period = periods[1];
  @override
  Widget build(BuildContext c) {
    final store = ref.watch(journalProvider);
    final s = Stats.period(store.data, store.user.now, periods.indexOf(period));
    return Screen('Statistik', back: false, [
      segments(periods, period, (v) => setState(() => period = v)),
      gap,
      Chart(s),
      gap,
      Metrics(s),
      gap,
      ReviewLink(store.user.now),
      ...groups(s),
    ]);
  }
}

class Chart extends StatefulWidget {
  const Chart(this.stats, {super.key});
  final Stats stats;
  @override
  State<Chart> createState() => _ChartState();
}

class _ChartState extends State<Chart> {
  String? chosen;
  @override
  Widget build(BuildContext c) {
    final s = widget.stats, available = s.available;
    final unit = available.contains(chosen)
        ? chosen!
        : available.firstOrNull ?? 'USD';
    final points = s.cumulative(unit);
    final trades = s.closed.where((t) => t.unit == unit).toList();
    return CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('PnL kumulatif', style: hint),
          small,
          Roller(
            '${format(points.last, sign: true)} $unit',
            style: titleStyle.copyWith(fontSize: 29),
          ),
          if (available.length > 1) ...[
            small,
            chips(available, [unit], (v) => setState(() => chosen = v)),
          ],
          gap,
          if (trades.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 22),
              child: Text(
                'Grafik akan muncul setelah trade pertama ditutup.',
                style: hint,
              ),
            )
          else ...[
            SizedBox(
              height: 150,
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: points.length - 1.0,
                  minY: points.every((v) => v == 0) ? -1 : null,
                  maxY: points.every((v) => v == 0) ? 1 : null,
                  titlesData: const FlTitlesData(show: false),
                  borderData: FlBorderData(show: false),
                  gridData: FlGridData(
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) =>
                        const FlLine(color: pale, strokeWidth: 1),
                  ),
                  lineTouchData: LineTouchData(
                    touchTooltipData: LineTouchTooltipData(
                      fitInsideHorizontally: true,
                      fitInsideVertically: true,
                      getTooltipItems: (spots) => spots.map((spot) {
                        final index = spot.x.round();
                        return LineTooltipItem(
                          '${index == 0 ? "Awal" : trades[index - 1].instrument}\n${format(spot.y, sign: true)} $unit',
                          const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var i = 0; i < points.length; i++)
                          FlSpot(i.toDouble(), points[i]),
                      ],
                      color: blue,
                      barWidth: 2.6,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: points.length < 12),
                      belowBarData: BarAreaData(
                        show: true,
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x44205be0), Color(0x01205be0)],
                        ),
                      ),
                    ),
                  ],
                ),
                duration: reduced(c) ? Duration.zero : enter,
              ),
            ),
            small,
            Row(
              children: [
                const Text('Awal', style: hint),
                const Spacer(),
                Roller('${trades.length} trade', style: hint),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String rateOf(Stats s) =>
    s.rate == null ? '—' : '${format(s.rate!, digits: 1)}%';

class Metrics extends StatelessWidget {
  const Metrics(this.s, {super.key});
  final Stats s;
  @override
  Widget build(BuildContext c) {
    Widget line(String name, String result, {Color? color}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Expanded(child: Text(name, style: hint)),
          Flexible(
            child: Roller(
              result,
              style: heading.copyWith(color: color, fontSize: 17),
            ),
          ),
        ],
      ),
    );
    return CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Ringkasan', style: heading),
          small,
          line('Trade ditutup', '${s.closed.length}'),
          line(
            'WIN / LOSS / BE',
            '${s.count("WIN")} / ${s.count("LOSS")} / ${s.count("BE")}',
          ),
          line('Win rate', rateOf(s)),
          if (s.available.isEmpty) line('Net PnL', '—'),
          for (final entry in s.totals.entries)
            line(
              'Net PnL · ${entry.key}',
              format(entry.value, sign: true),
              color: entry.value < 0 ? red : green,
            ),
          line('Net R', '${format(s.netR, sign: true)}R'),
          line('Overtrade', '${s.over}', color: s.over > 0 ? red : null),
        ],
      ),
    );
  }
}

List<Widget> groups(Stats stats) => [
  for (final (i, dimension) in dimensions.entries.indexed)
    Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Stagger(
        i,
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(dimension.value, style: heading),
              small,
              if (stats.closed.isEmpty)
                const Text('Belum ada trade yang ditutup.', style: hint),
              for (final group in stats.breakdown(dimension.key).entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              group.key,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Roller(
                            '${format(group.value.netR, sign: true)}R',
                            style: heading.copyWith(fontSize: 16),
                          ),
                        ],
                      ),
                      small,
                      Roller(
                        '${group.value.closed.length} trade  ·  Win rate ${rateOf(group.value)}',
                        style: hint,
                      ),
                      for (final e in group.value.totals.entries)
                        Roller(
                          '${format(e.value, sign: true)} ${e.key}',
                          style: hint,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
];

class ReviewLink extends ConsumerWidget {
  const ReviewLink(this.date, {super.key});
  final DateTime date;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final done = ref.watch(journalProvider).data.review(date) != null;
    return Press(
      CardBox(
        Row(
          children: [
            Icon(
              done
                  ? CupertinoIcons.checkmark_circle_fill
                  : CupertinoIcons.calendar,
              color: blue,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Review mingguan',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  Text(
                    done
                        ? 'Selesai · Lihat refleksi'
                        : 'Lihat hasil dan tulis refleksi',
                    style: hint,
                  ),
                ],
              ),
            ),
            const Icon(CupertinoIcons.arrow_right, size: 19),
          ],
        ),
      ),
      onTap: () => pushPage(c, WeeklyReview(date)),
    );
  }
}

class WeeklyReview extends ConsumerStatefulWidget {
  const WeeklyReview(this.date, {super.key});
  final DateTime date;
  @override
  ConsumerState<WeeklyReview> createState() => _WeeklyReviewState();
}

class _WeeklyReviewState extends ConsumerState<WeeklyReview> {
  late DateTime week = monday(widget.date);
  late final text = TextEditingController(text: reflection);
  String get reflection =>
      ref.read(journalProvider).data.review(week)?['reflection_note']
          as String? ??
      '';
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  void move(int n) => setState(() {
    week = week.add(Duration(days: n * 7));
    text.text = reflection;
  });
  @override
  Widget build(BuildContext c) {
    final store = ref.watch(journalProvider);
    final stats = Stats.period(store.data, week, 1);
    final end = week.add(const Duration(days: 6));
    final done = store.data.review(week) != null;
    return Screen('Review mingguan', [
      Row(
        children: [
          IconButton(
            tooltip: 'Minggu sebelumnya',
            onPressed: () => move(-1),
            icon: const Icon(CupertinoIcons.chevron_left),
          ),
          Expanded(
            child: Text(
              '${dateText(week)} – ${dateText(end)}',
              textAlign: TextAlign.center,
            ),
          ),
          IconButton(
            tooltip: 'Minggu berikutnya',
            onPressed: week.isBefore(monday(store.user.now))
                ? () => move(1)
                : null,
            icon: const Icon(CupertinoIcons.chevron_right),
          ),
        ],
      ),
      gap,
      Metrics(stats),
      ...groups(stats),
      gap,
      CardBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Refleksi pribadi', style: heading),
            small,
            field(
              text,
              'Hal yang ingin dipertahankan atau diubah…',
              lines: true,
            ),
            gap,
            ActionButton(
              done ? 'Perbarui refleksi' : 'Tandai Selesai Review',
              () async {
                await store.db.review(week, stats, text.text);
                await store.reload();
              },
              icon: CupertinoIcons.check_mark,
              next: () => Navigator.pop(c),
            ),
          ],
        ),
      ),
    ]);
  }
}
