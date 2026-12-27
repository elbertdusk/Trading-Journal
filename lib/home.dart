import 'dart:math' as math;

import 'calendar.dart';
import 'paperclip.dart';
import 'profile.dart';
import 'statistics.dart';
import 'trades.dart';
import 'ui.dart';

class Home extends ConsumerWidget {
  const Home(this.tab, {super.key});
  final ValueChanged<int> tab;

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider);
    final p = store.user, now = p.now;
    final journal = store.data;
    final count = journal.entries(now).length;
    final stats = Stats.period(journal, now, 0);
    final open = journal.trades.where((t) => t.open).toList();
    final hidden = store.privateHome;
    void calendar() => pushPage(c, const JournalCalendar());
    void edit(int index) => pushPage(c, Setup(original: p, start: index));
    return Sky(
      child: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 144),
              children: [
                Row(
                  children: [
                    const Brand(),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        paperclipName,
                        style: heading.copyWith(
                          fontFamily: displayFont,
                          fontSize: 21,
                        ),
                      ),
                    ),
                    GlassButton(
                      label: 'Kalender jurnal',
                      icon: Icon(
                        CupertinoIcons.calendar,
                        color: c.ink,
                        size: 23,
                      ),
                      onTap: calendar,
                    ),
                    const SizedBox(width: 12),
                    Press(
                      Avatar(p, radius: 21),
                      label: 'Buka profil',
                      onTap: () => tab(3),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Press(
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Flexible(
                              child: Text(
                                '${weekdays[now.weekday - 1]}, ${now.day} ${months[now.month - 1]}',
                                style: c.hint.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 5),
                            Icon(
                              CupertinoIcons.chevron_right,
                              color: c.muted,
                              size: 13,
                            ),
                          ],
                        ),
                        onTap: calendar,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Halo, ${p.name.split(" ").first}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: titleStyle.copyWith(
                          fontFamily: displayFont,
                          fontSize: 36,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _Summary(
                  stats: stats,
                  hidden: hidden,
                  strict: p.strict,
                  count: count,
                  limit: p.limit,
                  reveal: () => attempt(c, store.togglePrivacy),
                  statsTap: () => tab(2),
                  limitsTap: () => edit(9),
                ),
                const SizedBox(height: 14),
                _Schedule(p, now, () => edit(8)),
                const SizedBox(height: 21),
                Row(
                  children: [
                    const Expanded(child: Text('Posisi aktif', style: heading)),
                    TextButton(
                      onPressed: () => tab(1),
                      child: const Text('Riwayat'),
                    ),
                  ],
                ),
                small,
                if (hidden)
                  _PrivatePositions(
                    open.length,
                    stats.closed.length,
                    () => attempt(c, store.togglePrivacy),
                  )
                else ...[
                  if (open.isEmpty)
                    CardBox(
                      Row(
                        children: [
                          Icon(CupertinoIcons.tray, size: 28, color: c.blue),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Belum ada posisi aktif',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Ketuk + untuk mencatat trade.',
                                  style: c.hint,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    TradeList(open),
                  if (stats.closed.isNotEmpty) ...[
                    gap,
                    const Text('Ditutup hari ini', style: heading),
                    gap,
                    TradeList(stats.closed.reversed.toList()),
                  ],
                ],
                gap,
                ReviewLink(now),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PrivatePositions extends StatelessWidget {
  const _PrivatePositions(this.open, this.closed, this.reveal);
  final int open, closed;
  final VoidCallback reveal;
  @override
  Widget build(BuildContext c) => Press(
    CardBox(
      Row(
        children: [
          Icon(CupertinoIcons.eye_slash, color: c.blue),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$open aktif · $closed ditutup hari ini',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text('Ketuk untuk melihat detail di Home.', style: c.hint),
              ],
            ),
          ),
        ],
      ),
    ),
    onTap: reveal,
  );
}

class _Schedule extends StatelessWidget {
  const _Schedule(this.p, this.now, this.tap);
  final Profile p;
  final DateTime now;
  final VoidCallback tap;
  @override
  Widget build(BuildContext c) {
    final window = sessionWindow(p, now), end = window.boundary;
    final label = window.active ? 'Sesi aktif' : 'Sesi berikutnya';
    final timer = window.active
        ? 'Selesai'
        : day(end) == day(now)
        ? 'Hari ini'
        : day(end) == day(now).add(const Duration(days: 1))
        ? 'Besok'
        : weekdays[end.weekday - 1];
    final time = '${hour(end.hour * 60 + end.minute)} ${p.zone}';
    final minutes = (end.difference(now).inMilliseconds / 60000).ceil();
    final tint = window.active ? c.green : c.blue;
    return Press(
      CardBox(
        Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: tint.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Icon(
                  window.active ? CupertinoIcons.timer : CupertinoIcons.clock,
                  size: 23,
                  color: tint,
                ),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 16,
                    ),
                  ),
                  Text('$timer · $time', style: c.hint),
                ],
              ),
            ),
            if (window.active &&
                MediaQuery.sizeOf(c).width >= 360 &&
                MediaQuery.textScalerOf(c).scale(14) <= 18)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  minutes < 60
                      ? '$minutes mnt'
                      : '${minutes ~/ 60} j ${minutes % 60} mnt',
                  style: c.hint.copyWith(
                    color: tint,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            Icon(CupertinoIcons.chevron_right, color: c.muted, size: 16),
          ],
        ),
        padding: 16,
      ),
      onTap: tap,
    );
  }
}

const _subtle = TextStyle(
  color: Color(0xffdceaff),
  fontSize: 13,
  fontWeight: FontWeight.w500,
  letterSpacing: -.15,
);

class _Summary extends StatelessWidget {
  const _Summary({
    required this.stats,
    required this.hidden,
    required this.strict,
    required this.count,
    required this.limit,
    required this.reveal,
    required this.statsTap,
    required this.limitsTap,
  });
  final Stats stats;
  final bool hidden, strict;
  final int count, limit;
  final VoidCallback reveal, statsTap, limitsTap;

  @override
  Widget build(BuildContext c) {
    final pnl = stats.totals;
    final valueStyle = TextStyle(
      fontFamily: displayFont,
      color: Colors.white,
      fontSize: pnl.length > 1 ? 26 : 35,
      fontWeight: FontWeight.w600,
      letterSpacing: -1,
    );
    final curtain = hidden
        ? 'Tampilkan angka di Home'
        : 'Sembunyikan angka di Home';
    Widget metric(String label, String value) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, style: _subtle),
          ),
          const SizedBox(height: 4),
          Roller(
            hidden ? '•••' : value,
            key: ValueKey(hidden),
            style: heading.copyWith(color: Colors.white, fontSize: 20),
          ),
        ],
      ),
    );
    final remaining = limit - count;
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: 'Ringkasan hari ini',
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          boxShadow: [
            BoxShadow(
              color: c.dark ? Colors.black38 : const Color(0x3d133b89),
              offset: const Offset(0, 12),
              blurRadius: 24,
              spreadRadius: -5,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: CustomPaint(
            painter: _Aurora(c.dark),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(21, 21, 18, 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Net PnL hari ini',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                                Press(
                                  Container(
                                    width: 42,
                                    height: 44,
                                    alignment: Alignment.center,

                                    child: Icon(
                                      hidden
                                          ? CupertinoIcons.eye_slash
                                          : CupertinoIcons.eye,
                                      color: Colors.white,
                                      size: 19,
                                    ),
                                  ),
                                  label: curtain,
                                  onTap: reveal,
                                ),
                              ],
                            ),
                            Press(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (hidden)
                                    Text('•••••', style: valueStyle)
                                  else if (pnl.isEmpty) ...[
                                    Text('—', style: valueStyle),
                                  ] else
                                    for (final e in pnl.entries)
                                      Roller(
                                        '${format(e.value, sign: true)} ${e.key}',
                                        style: valueStyle,
                                        key: ValueKey(e.key),
                                      ),
                                  const SizedBox(height: 14),
                                  Row(
                                    children: [
                                      const Flexible(
                                        child: Text(
                                          'Lihat statistik',
                                          style: _subtle,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        CupertinoIcons.chevron_right,
                                        color: Colors.white,
                                        size: 12,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              onTap: statsTap,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 15),
                      Press(
                        Column(
                          children: [
                            _LimitDial(count, limit),
                            const SizedBox(height: 6),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (strict) ...[
                                  const Icon(
                                    CupertinoIcons.shield_fill,
                                    color: Colors.white,
                                    size: 12,
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  remaining < 0
                                      ? '+${-remaining} overtrade'
                                      : '$count dari $limit trade',
                                  style: _subtle.copyWith(
                                    fontSize: 12,
                                    color: remaining < 0
                                        ? const Color(0xffffcfac)
                                        : Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        label: strict
                            ? 'Atur batas harian, Strict Mode aktif'
                            : 'Atur batas harian',
                        onTap: limitsTap,
                      ),
                    ],
                  ),
                ),
                Press(
                  Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0x25000327), Color(0x60000327)],
                      ),
                      border: Border(
                        top: BorderSide(color: Colors.white24, width: .7),
                      ),
                    ),
                    padding: const EdgeInsets.fromLTRB(21, 15, 14, 18),
                    child: Row(
                      children: [
                        metric('Win rate', rateOf(stats)),
                        metric(
                          'Net R',
                          stats.closed.isEmpty
                              ? '—'
                              : '${format(stats.netR, sign: true)}R',
                        ),
                        metric('Ditutup', '${stats.closed.length}'),
                      ],
                    ),
                  ),
                  onTap: statsTap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LimitDial extends StatelessWidget {
  const _LimitDial(this.count, this.limit);
  final int count, limit;
  @override
  Widget build(BuildContext c) {
    final left = (limit - count).clamp(0, limit);
    final size = (MediaQuery.sizeOf(c).width * .255).clamp(80.0, 112.0);
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: left / limit),
        duration: reduced(c)
            ? Duration.zero
            : const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        builder: (_, value, child) => CustomPaint(
          painter: _Dial(value, limit, count >= limit),
          child: child,
        ),
        child: Center(
          child: Padding(
            padding: EdgeInsets.all(size * .16),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '$left',
                    style: TextStyle(
                      fontFamily: displayFont,
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 32,
                      height: 1.04,
                    ),
                  ),
                  Text('tersisa', style: _subtle.copyWith(fontSize: 12)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Dial extends CustomPainter {
  const _Dial(this.value, this.limit, this.full);
  final double value;
  final int limit;
  final bool full;

  @override
  void paint(Canvas canvas, Size size) {
    const turn = math.pi * 2;
    final radius = size.width * .441;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: radius,
    );
    final stroke = size.width * .103;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(
      rect.center,
      radius,
      paint
        ..color = const Color(0x40001044)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(
      rect.center,
      radius - stroke / 2,
      Paint()..color = const Color(0x55071f53),
    );
    paint.maskFilter = null;
    final n = limit <= 10 ? limit : 1;
    final spacing = n == 1 ? 0.0 : .307;
    for (int i = 0; i < n; i++) {
      final start = -math.pi / 2 + i * turn / n + spacing / 2;
      final length = turn / n - spacing;
      canvas.drawArc(
        rect,
        start,
        length,
        false,
        paint
          ..shader = null
          ..color = const Color(0x42dbedff)
          ..strokeWidth = stroke,
      );
      final fraction = full ? 1.0 : (value * n - i).clamp(0.0, 1.0);
      if (fraction <= 0) continue;
      final colors = full
          ? const [Color(0xffffeed3), Color(0xffffa54a), Color(0xfffb765d)]
          : const [Color(0xfff4ffff), Color(0xff71fbff), Color(0xff50afff)];
      final glow = Paint()
        ..color = colors[1].withValues(alpha: .42)
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke * 1.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
      canvas.drawArc(rect, start, length * fraction, false, glow);
      paint
        ..color = Colors.white
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(rect);
      canvas.drawArc(rect, start, length * fraction, false, paint);
      canvas.drawArc(
        rect.inflate(stroke * .31),
        start,
        length * fraction,
        false,
        paint
          ..strokeWidth = 1
          ..shader = null
          ..color = Colors.white54,
      );
    }
  }

  @override
  bool shouldRepaint(_Dial old) =>
      value != old.value || limit != old.limit || full != old.full;
}

/// Highlighted, translucent folds follow the aspect ratio of the summary.
class _Aurora extends CustomPainter {
  const _Aurora(this.dark);
  final bool dark;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final p = Paint();
    canvas.drawRect(
      rect,
      p
        ..shader = RadialGradient(
          center: const Alignment(.92, -.96),
          radius: 1.12,
          colors: dark
              ? const [Color(0xff277bdc), Color(0xff153787), Color(0xff071944)]
              : const [Color(0xff54b8fc), Color(0xff235acb), Color(0xff0a215d)],
        ).createShader(rect),
    );
    canvas.save();
    canvas.scale(size.width / 350, size.height / 274);
    for (final (dy, tilt, glow) in [
      (0.0, 0.0, 0xff93edff),
      (26.0, -55.0, 0xff488bff),
      (53.0, -32.0, 0xffbaa4ff),
    ]) {
      final path = Path()
        ..moveTo(-2, 166 + dy)
        ..cubicTo(190, 263 + dy + tilt, 161, 33 + dy, 354, 19 + dy + tilt);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = LinearGradient(
            colors: [Colors.transparent, Color(glow).withValues(alpha: .75)],
          ).createShader(const Rect.fromLTWH(0, 0, 350, 274)),
      );
      path
        ..lineTo(354, 290)
        ..lineTo(-2, 290)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [
              Color(glow).withValues(alpha: .64),
              const Color(0x2d5587ff),
              const Color(0x402850ff),
            ],
          ).createShader(const Rect.fromLTWH(0, 0, 350, 274)),
      );
    }
    canvas.restore();
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(.6), const Radius.circular(32)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white54, Colors.white10, Colors.white30],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_Aurora old) => old.dark != dark;
}
