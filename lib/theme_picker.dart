import 'package:flutter/services.dart';
import 'ui.dart';

class ThemePicker extends ConsumerWidget {
  const ThemePicker({this.preview = false, super.key});
  final bool preview;
  static const labels = {
    ThemeMode.light: 'Terang',
    ThemeMode.dark: 'Gelap',
    ThemeMode.system: 'Sistem',
  };

  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider);
    final chosen = store.themeMode;
    void choose(ThemeMode mode) {
      if (mode == chosen) return;
      HapticFeedback.selectionClick();
      attempt(c, () => store.setTheme(mode));
    }

    return CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (preview)
            Row(
              children: [
                for (final mode in labels.keys)
                  Expanded(
                    child: Semantics(
                      selected: chosen == mode,
                      child: Press(
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 3,
                            vertical: 8,
                          ),
                          child: Column(
                            children: [
                              AnimatedContainer(
                                duration: motion(c),
                                curve: Curves.easeOutCubic,
                                constraints: const BoxConstraints(maxWidth: 82),
                                padding: const EdgeInsets.all(3),
                                decoration: BoxDecoration(
                                  border: Border.all(
                                    width: 2.5,
                                    color: chosen == mode
                                        ? c.blue
                                        : Colors.transparent,
                                  ),
                                  borderRadius: BorderRadius.circular(21),
                                ),
                                child: AspectRatio(
                                  aspectRatio: .55,
                                  child: CustomPaint(painter: _Device(mode)),
                                ),
                              ),
                              const SizedBox(height: 14),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  labels[mode]!,
                                  style: TextStyle(
                                    color: chosen == mode ? c.blue : c.ink,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              small,
                              Icon(
                                chosen == mode
                                    ? CupertinoIcons.check_mark_circled_solid
                                    : CupertinoIcons.circle,
                                size: 24,
                                color: chosen == mode ? c.blue : c.muted,
                              ),
                            ],
                          ),
                        ),
                        onTap: () => choose(mode),
                      ),
                    ),
                  ),
              ],
            )
          else ...[
            Row(
              children: [
                Icon(CupertinoIcons.circle_lefthalf_fill, color: c.blue),
                const SizedBox(width: 9),
                const Text('Tampilan', style: heading),
              ],
            ),
            gap,
            segments(
              labels.values.toList(),
              labels[chosen]!,
              (name) =>
                  choose(labels.keys.firstWhere((k) => labels[k] == name)),
            ),
          ],
          if (preview) const Divider(height: 28) else small,
          Text(
            switch (chosen) {
              ThemeMode.system => 'Mengikuti mode terang atau gelap perangkat.',
              ThemeMode.light => 'Paperclip selalu menggunakan mode terang.',
              ThemeMode.dark => 'Paperclip selalu menggunakan mode gelap.',
            },
            style: c.hint,
            textAlign: preview ? TextAlign.center : TextAlign.start,
          ),
        ],
      ),
    );
  }
}

class _Device extends CustomPainter {
  const _Device(this.mode);
  final ThemeMode mode;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 72, size.height / 130);
    final p = Paint();
    RRect shape(double x, double y, double w, double h, double r) =>
        RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w, h), Radius.circular(r));
    void bar(double x, double y, double w, double h, double r, Color color) {
      canvas.drawRRect(
        shape(x, y, w, h, r),
        p
          ..shader = null
          ..color = color,
      );
    }

    final screen = shape(0, 0, 72, 130, 15);
    canvas.clipRRect(screen);
    for (final dark in [false, true]) {
      if ((dark && mode == ThemeMode.light) ||
          (!dark && mode == ThemeMode.dark)) {
        continue;
      }
      canvas.save();
      if (mode == ThemeMode.system) {
        canvas.clipRect(Rect.fromLTWH(dark ? 36 : 0, 0, 36, 130));
      }
      final fg = dark ? Colors.white : const Color(0xff17181c);
      final card = dark ? const Color(0xff30313b) : Colors.white;
      canvas.drawColor(
        dark ? const Color(0xff11121c) : const Color(0xffe7edf8),
        BlendMode.src,
      );
      bar(26, 5, 20, 5, 3, Colors.black);
      bar(6, 19, 33, 4, 2, fg);
      canvas.drawRRect(
        shape(5, 30, 62, 39, 8),
        p
          ..color = Colors.white
          ..shader = const LinearGradient(
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
            colors: [Color(0xff092051), Color(0xff3660da), Color(0xff6dd9ff)],
          ).createShader(const Rect.fromLTWH(5, 30, 62, 39)),
      );
      bar(10, 42, 22, 4, 2, Colors.white);
      bar(10, 49, 13, 2, 1, Colors.white70);
      canvas.drawCircle(
        const Offset(52, 47),
        8,
        Paint()
          ..color = const Color(0xffa6f5ff)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
      bar(5, 74, 62, 21, 6, card);
      bar(10, 80, 27, 3, 1, fg);
      bar(10, 86, 40, 2, 1, fg.withValues(alpha: .5));
      bar(8, 103, 41, 15, 8, card);
      bar(52, 103, 15, 15, 8, actionBlue);
      for (int i = 0; i < 3; i++) {
        bar(
          14 + 11.5 * i,
          108,
          5,
          5,
          3,
          i == 0 ? actionBlue : fg.withValues(alpha: .45),
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_Device oldDelegate) => oldDelegate.mode != mode;
}
