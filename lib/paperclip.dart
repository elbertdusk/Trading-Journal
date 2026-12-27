import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'ui.dart';

const paperclipName = 'Paperclip';
const _markAsset = 'assets/paperclip.png';

/// Keep the artwork's transparent edges on both light and dark surfaces.
class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: Transform.scale(
      scale: 1.3,
      child: Image.asset(
        _markAsset,
        cacheWidth: 192,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      ),
    ),
  );
}

/// The reveal runs once per cold launch. The database starts independently,
/// so a slow open or a retry keeps the last frame without replaying the intro.
class PaperclipLaunch extends StatefulWidget {
  const PaperclipLaunch({
    required this.ready,
    required this.failed,
    required this.retry,
    required this.child,
    super.key,
  });
  final bool ready;
  final bool failed;
  final VoidCallback retry;
  final Widget child;

  @override
  State<PaperclipLaunch> createState() => _PaperclipLaunchState();
}

class _PaperclipLaunchState extends State<PaperclipLaunch>
    with SingleTickerProviderStateMixin {
  late final _clock =
      AnimationController(
        vsync: this,
        animationBehavior: AnimationBehavior.preserve,
      )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() => _revealed = true);
        }
      });
  bool _started = false;
  bool _revealed = false;
  bool _dismissed = false;
  bool _simple = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final simple = MediaQuery.disableAnimationsOf(context);
    if (!_started) {
      // Warm the small header image while the full-size mark is on screen.
      precacheImage(
        const ResizeImage(AssetImage(_markAsset), width: 192),
        context,
      );
    }
    if (!_started || (!_simple && simple && !_revealed)) {
      _started = true;
      _simple = simple;
      _clock.duration = Duration(milliseconds: simple ? 320 : 2220);
      _clock.forward();
    }
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.ready && _revealed;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (open)
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle.dark,
              child: ExcludeFocus(
                excluding: !_dismissed,
                child: IgnorePointer(
                  ignoring: !_dismissed,
                  child: widget.child,
                ),
              ),
            ),
          if (!_dismissed)
            AnimatedOpacity(
              key: const ValueKey('paperclip-curtain'),
              duration: Duration(milliseconds: _simple ? 145 : 360),
              curve: _simple
                  ? Curves.easeInOut
                  : const Interval(.36, 1, curve: Curves.easeInOut),
              opacity: open ? 0 : 1,
              onEnd: () {
                if (open && mounted) setState(() => _dismissed = true);
              },
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light.copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.black,
                ),
                child: ColoredBox(
                  color: Colors.black,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Semantics(
                        label: paperclipName,
                        excludeSemantics: true,
                        child: AnimatedOpacity(
                          // Let the title dissolve into black before the journal becomes visible.
                          opacity: open && !_simple ? 0 : 1,
                          duration: const Duration(milliseconds: 155),
                          curve: Curves.easeIn,
                          child: RepaintBoundary(
                            child: _Reveal(clock: _clock, simple: _simple),
                          ),
                        ),
                      ),
                      if (_revealed && !open)
                        SafeArea(
                          child: Align(
                            alignment: const Alignment(0, .79),
                            child: widget.failed
                                ? _Retry(onRetry: widget.retry)
                                : const SizedBox.square(
                                    dimension: 19,
                                    child: CircularProgressIndicator(
                                      semanticsLabel: 'Membuka jurnal',
                                      color: Color(0xffa0d7ff),
                                      strokeWidth: 1.5,
                                    ),
                                  ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.onRetry});
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(
        'Jurnal belum bisa dibuka.',
        style: TextStyle(
          inherit: false,
          fontFamily: appFont,
          color: Colors.white,
          fontSize: 15,
        ),
      ),
      Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onRetry,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Text(
              'Coba lagi',
              style: TextStyle(
                inherit: false,
                fontFamily: appFont,
                color: const Color(0xff8bceff),
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
      ),
    ],
  );
}

double _phase(
  double t,
  double start,
  double end, [
  Curve curve = Curves.easeInOutCubic,
]) => curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));

class _Reveal extends StatelessWidget {
  const _Reveal({required this.clock, required this.simple});
  final Animation<double> clock;
  final bool simple;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) {
      final side = math.min(178.0, box.biggest.shortestSide * .44);
      return AnimatedBuilder(
        animation: clock,
        child: Image.asset(
          _markAsset,
          width: side,
          height: side,
          cacheWidth: 768,
          filterQuality: FilterQuality.medium,
        ),
        builder: (context, mark) {
          final t = clock.value;
          final lift = simple ? 1.0 : _phase(t, .23, .70, Curves.easeInOut);
          final focus = simple ? 1.0 : _phase(t, .41, .75, Curves.easeOutCubic);
          final light = simple
              ? 1.0
              : _phase(t, 0, .39) * (1.32 - .32 * _phase(t, .45, .9));
          final title = Text(
            paperclipName,
            textScaler: TextScaler.noScaling,
            style: TextStyle(
              inherit: false,
              fontFamily: displayFont,
              fontSize: side * .244,
              fontWeight: FontWeight.w500,
              letterSpacing: side * (-.009 + .028 * (1 - focus)),
              height: 1.2,
              color: const Color(0xfff4f9ff),
            ),
          );
          final content = Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: const Alignment(0, -.08),
                      radius: .78,
                      colors: [
                        Color.fromRGBO(17, 60, 111, .49 * light),
                        Color.fromRGBO(5, 26, 57, .46 * light),
                        Colors.black,
                      ],
                      stops: const [0, .46, 1],
                    ),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, -side * (.04 + .25 * lift)),
                child: Transform.scale(
                  scale: simple
                      ? 1
                      : 1.13 - .13 * _phase(t, 0, .73, Curves.easeOutCubic),
                  child: CustomPaint(
                    foregroundPainter: simple || t >= .63
                        ? null
                        : _EdgeLight(t),
                    child: simple ? mark : _illuminate(mark!, t),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(0, side * (.316 + .068 * (1 - focus))),
                child: Opacity(
                  opacity: simple ? 1 : _phase(t, .425, .705, Curves.easeInOut),
                  child: focus >= 1
                      ? title
                      : ImageFiltered(
                          imageFilter: ui.ImageFilter.blur(
                            sigmaX: (1 - focus) * 5,
                            sigmaY: (1 - focus) * 5,
                          ),
                          child: title,
                        ),
                ),
              ),
            ],
          );
          return simple
              ? Opacity(opacity: _phase(t, 0, .66), child: content)
              : content;
        },
      );
    },
  );

  // A wide band of reflected light follows the diagonal of the glass.
  Widget _illuminate(Widget mark, double t) {
    if (t >= .8) return mark;
    final front = _phase(t, .11, .59, Curves.easeInOut);
    final gleam = _phase(t, .34, .8, Curves.easeInOut);
    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment(-1.65 + 3.3 * gleam, 1.65 - 3.3 * gleam),
        end: Alignment(-.95 + 3.3 * gleam, .95 - 3.3 * gleam),
        colors: const [
          Colors.transparent,
          Color(0x10daf9ff),
          Color(0x9ce6fbff),
          Colors.transparent,
        ],
        stops: const [0, .28, .57, 1],
      ).createShader(rect),
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (rect) => LinearGradient(
          begin: Alignment(-1.46 + 2.31 * front, 1.46 - 2.31 * front),
          end: Alignment(-.85 + 2.31 * front, .85 - 2.31 * front),
          colors: const [Colors.white, Colors.transparent],
        ).createShader(rect),
        child: mark,
      ),
    );
  }
}

/// Coordinates follow the two sides of the supplied mark in its 1254 px
/// artboard. Draw only the moving rim lights. The final image is the PNG.
class _EdgeLight extends CustomPainter {
  const _EdgeLight(this.time);
  final double time;

  static final _rails = [
    for (final side in [-1, 1])
      (Path()
            ..moveTo(-497, 6)
            ..cubicTo(
              -497,
              110 * side.toDouble(),
              -403,
              side < 0 ? -184 : 202,
              -259,
              side < 0 ? -184 : 202,
            )
            ..lineTo(243, side < 0 ? -184 : 202)
            ..cubicTo(385, side < 0 ? -184 : 202, 498, side * 111.0, 498, 9))
          .computeMetrics()
          .first,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final fade = _phase(time, 0, .09) * (1 - _phase(time, .44, .63));
    final travel = _phase(time, .01, .54, Curves.easeInOutSine);
    final scale = size.width / 1254;
    canvas.save();
    canvas.scale(scale);
    canvas.translate(630, 641);
    canvas.rotate(-math.pi / 4);
    for (final rail in _rails) {
      final end = rail.length * travel;
      if (end <= 0) continue;
      final part = rail.extractPath(0, end);
      for (final (width, blur, color, alpha) in const [
        (86.0, 42.0, Color(0xff167cff), .64),
        (24.0, 11.0, Color(0xff2faaff), .90),
        (6.0, 0.0, Color(0xffb9eeff), 1.0),
      ]) {
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: alpha * fade)
          ..strokeWidth = width;
        if (blur > 0) p.maskFilter = MaskFilter.blur(BlurStyle.normal, blur);
        canvas.drawPath(part, p);
      }
      final point = rail.getTangentForOffset(end)!.position;
      canvas.drawCircle(
        point,
        115,
        Paint()
          ..shader = ui.Gradient.radial(
            point,
            115,
            [
              Colors.white.withValues(alpha: fade),
              const Color(0xff70ddff).withValues(alpha: fade * .53),
              const Color(0x001277ff),
            ],
            const [0, .18, 1],
          ),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_EdgeLight oldDelegate) => time != oldDelegate.time;
}
