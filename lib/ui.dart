import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' show CupertinoIcons;
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import 'domain.dart';
import 'services.dart';

export 'dart:io' show File;

// ignore: deprecated_member_use
export 'package:flutter/cupertino.dart' show CupertinoIcons;
// ignore: deprecated_member_use
export 'package:flutter/material.dart';
export 'package:flutter_riverpod/flutter_riverpod.dart';
export 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

export 'domain.dart';
export 'services.dart';

const ink = Color(0xff161d2e),
    muted = Color(0xff626b7d),
    blue = Color(0xff205be0),
    green = Color(0xff087b58),
    red = Color(0xffb83840),
    pale = Color(0xffeff3fa),
    paper = Color(0xfff6f7fb);
const enter = Duration(milliseconds: 300), leave = Duration(milliseconds: 180);
const gap = SizedBox(height: 16), small = SizedBox(height: 8);
const titleStyle = TextStyle(
  color: ink,
  fontSize: 32,
  height: 1.15,
  letterSpacing: -1.3,
  fontWeight: FontWeight.w500,
);
const heading = TextStyle(
  color: ink,
  fontSize: 19,
  letterSpacing: -.55,
  fontWeight: FontWeight.w600,
);
const hint = TextStyle(color: muted, fontSize: 14, height: 1.4);
bool reduced(BuildContext c) => MediaQuery.disableAnimationsOf(c);
Duration motion(BuildContext c) =>
    reduced(c) ? const Duration(milliseconds: 120) : enter;

class Sky extends StatelessWidget {
  final Widget? child;
  const Sky({this.child, super.key});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      gradient: RadialGradient(
        center: Alignment(.44, -.20),
        radius: .91,
        colors: [Color(0xffc8daff), Color(0xffe5edff), paper],
        stops: [0, .44, 1],
      ),
    ),
    child: DecoratedBox(
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(-.55, .02),
          radius: .77,
          colors: [Color(0xffffdcaa), Color(0x00ffe5c6)],
        ),
      ),
      child: child ?? const SizedBox.expand(),
    ),
  );
}

class Orb extends StatelessWidget {
  const Orb({super.key, this.size = 108});
  final double size;
  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(painter: _Sphere()),
  );
}

class _Sphere extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    canvas.scale(s / 100);
    const rect = Rect.fromLTWH(5, 4, 90, 90);
    canvas.drawOval(
      rect.shift(const Offset(2, 6)),
      Paint()
        ..color = const Color(0x506591fa)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    canvas.drawOval(
      rect,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.4, .45),
          radius: .9,
          colors: [
            Color(0xffffbf89),
            Color(0xffffe1c7),
            Color(0xffb6cbff),
            Color(0xff587bfc),
            Color(0xffbedbff),
            Colors.white,
          ],
          stops: [0, .22, .51, .73, .92, 1],
        ).createShader(rect),
    );
    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: .68);
    for (int i = 0; i < 3; i++) {
      final d = i * 5.0;
      canvas.drawPath(
        Path()
          ..moveTo(-5, 70 + d)
          ..cubicTo(24, 90 + d, 54, 2 + d, 110, 21 + d),
        paint..color = Colors.white.withValues(alpha: .68 - i * .19),
      );
    }
    canvas.drawOval(
      const Rect.fromLTWH(4, -12, 85, 69),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Colors.white, Color(0x22ffffff)],
        ).createShader(rect),
    );
    canvas.restore();
    canvas.drawOval(rect, paint..color = const Color(0xc8ffffff));
  }

  @override
  bool shouldRepaint(_Sphere oldDelegate) => false;
}

class CardBox extends StatelessWidget {
  final Widget child;
  final double padding;
  final Color color;
  const CardBox(
    this.child, {
    this.padding = 18,
    this.color = Colors.white,
    super.key,
  });
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(24),
      boxShadow: const [
        BoxShadow(
          color: Color(0x090c2043),
          offset: Offset(0, 5),
          blurRadius: 18,
        ),
      ],
    ),
    child: GlassContainer.card(
      width: double.infinity,
      color: color,
      surfaceStyle: GlassSurfaceStyle.solid,
      shape: const LiquidRoundedRectangle(borderRadius: 24),
      padding: EdgeInsets.all(padding),
      child: Material(type: MaterialType.transparency, child: child),
    ),
  );
}

class Stagger extends StatefulWidget {
  const Stagger(this.index, this.child, {super.key});
  final int index;
  final Widget child;
  @override
  State<Stagger> createState() => _StaggerState();
}

class _StaggerState extends State<Stagger> {
  bool visible = false;
  Timer? timer;
  @override
  void initState() {
    super.initState();
    timer = Timer(Duration(milliseconds: math.min(widget.index, 10) * 40), () {
      if (mounted) {
        setState(() => visible = true);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedOpacity(
    opacity: visible ? 1 : 0,
    duration: motion(c),
    child: AnimatedSlide(
      offset: visible || reduced(c) ? Offset.zero : const Offset(0, .1),
      curve: Curves.easeOutCubic,
      duration: motion(c),
      child: widget.child,
    ),
  );
}

class Roller extends StatelessWidget {
  const Roller(this.value, {this.style = heading, super.key});
  final String value;
  final TextStyle style;
  @override
  Widget build(BuildContext c) => Semantics(
    label: value,
    excludeSemantics: true,
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: ClipRect(
        child: AnimatedSwitcher(
          duration: motion(c),
          reverseDuration: leave,
          switchInCurve: Curves.easeOutCubic,
          transitionBuilder: (child, animation) {
            final fade = FadeTransition(opacity: animation, child: child);
            return reduced(c)
                ? fade
                : SlideTransition(
                    position: Tween(
                      begin: const Offset(0, .68),
                      end: Offset.zero,
                    ).animate(animation),
                    child: fade,
                  );
          },
          child: Text(
            value,
            key: ValueKey(value),
            style: style.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ),
    ),
  );
}

class Press extends StatefulWidget {
  final VoidCallback? onTap;
  final Widget child;
  final String? label;
  const Press(this.child, {required this.onTap, this.label, super.key});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> with SingleTickerProviderStateMixin {
  late final controller = AnimationController.unbounded(vsync: this, value: 1);
  void spring(double value) {
    if (!reduced(context)) {
      controller.animateWith(
        SpringSimulation(
          const SpringDescription(mass: 1, stiffness: 460, damping: 29),
          controller.value,
          value,
          controller.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: widget.label,
    enabled: widget.onTap != null,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: widget.onTap == null ? null : (_) => spring(.96),
      onTapCancel: () => spring(1),
      onTapUp: (_) => spring(1),
      child: ScaleTransition(scale: controller, child: widget.child),
    ),
  );
}

class ActionButton extends StatefulWidget {
  const ActionButton(
    this.label,
    this.run, {
    this.icon = CupertinoIcons.arrow_right,
    this.next,
    this.color = ink,
    super.key,
  });
  final String label;
  final Future<void> Function()? run;
  final VoidCallback? next;
  final IconData icon;
  final Color color;
  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  int stage = 0;
  Future<void> submit() async {
    if (stage != 0 || widget.run == null) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => stage = 1);
    try {
      await widget.run!();
      if (!mounted) {
        return;
      }
      setState(() => stage = 2);
      await Future<void>.delayed(const Duration(milliseconds: 360));
      if (mounted) {
        widget.next?.call();
      }
    } catch (error) {
      if (mounted) {
        message(context, error);
      }
    } finally {
      if (mounted) {
        setState(() => stage = 0);
      }
    }
  }

  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (_, constraints) => Center(
      child: Press(
        onTap: stage == 0 && widget.run != null ? submit : null,
        label: stage == 0
            ? null
            : stage == 1
            ? 'Menyimpan'
            : 'Berhasil',
        AnimatedContainer(
          duration: motion(c),
          curve: Curves.easeOutCubic,
          width: stage == 0 || reduced(c) ? constraints.maxWidth : 56,
          height: 56,
          decoration: BoxDecoration(
            color: widget.run == null
                ? const Color(0xff838b9b)
                : stage == 2
                ? green
                : widget.color,
            borderRadius: BorderRadius.circular(30),
          ),
          child: AnimatedSwitcher(
            duration: motion(c),
            reverseDuration: leave,
            child: stage == 1
                ? const SizedBox.square(
                    dimension: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : stage == 2
                ? const Icon(CupertinoIcons.check_mark, color: Colors.white)
                : Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Icon(widget.icon, color: Colors.white, size: 21),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

void message(BuildContext c, Object text) {
  final label = switch (text) {
    FormatException e => e.message,
    String s => s,
    _ => 'Tidak berhasil. Periksa data atau izin perangkat, lalu coba lagi.',
  };
  final overlay = Overlay.of(c, rootOverlay: true);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Toast(label, () {
      entry.remove();
      entry.dispose();
    }),
  );
  overlay.insert(entry);
}

class _Toast extends StatefulWidget {
  const _Toast(this.label, this.remove);
  final String label;
  final VoidCallback remove;
  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> with SingleTickerProviderStateMixin {
  late final fade = AnimationController(
    vsync: this,
    duration: enter,
    reverseDuration: leave,
  );
  late final Timer timer;
  @override
  void initState() {
    super.initState();
    fade.forward();
    timer = Timer(const Duration(seconds: 3), () async {
      await fade.reverse();
      if (mounted) {
        widget.remove();
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: 20,
    right: 20,
    top: MediaQuery.paddingOf(context).top + 14,
    child: IgnorePointer(
      child: FadeTransition(
        opacity: fade,
        child: Semantics(
          liveRegion: true,
          child: Material(
            color: ink,
            borderRadius: BorderRadius.circular(18),
            elevation: 4,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                widget.label,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> attempt(BuildContext c, Future<void> Function() action) async {
  try {
    await action();
  } catch (e) {
    if (c.mounted) {
      message(c, e);
    }
  }
}

Future<T?> pushPage<T>(BuildContext c, Widget page) {
  final simple = reduced(c);
  return Navigator.of(c).push<T>(
    PageRouteBuilder(
      transitionDuration: motion(c),
      reverseTransitionDuration: leave,
      pageBuilder: (_, a, b) => HeroMode(enabled: !simple, child: page),
      transitionsBuilder: (_, a, b, child) =>
          FadeTransition(opacity: a, child: child),
    ),
  );
}

Future<T?> sheet<T>(
  BuildContext c,
  Widget child, {
  GlassMorphAnchor? anchor,
  bool large = false,
}) {
  Widget body(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: child,
        ),
      ),
    ),
  );
  if (reduced(c)) {
    return showGeneralDialog<T>(
      context: c,
      barrierLabel: 'Tutup',
      barrierDismissible: true,
      transitionDuration: motion(c),
      pageBuilder: (c, _, _) => Align(
        alignment: Alignment.bottomCenter,
        child: Material(
          color: paper,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          child: body(c),
        ),
      ),
    );
  }
  return GlassModalSheet.show<T>(
    context: c,
    morphFrom: anchor,
    detents: {large ? GlassSheetDetent.large : GlassSheetDetent.fitted},
    initialState: large ? GlassSheetState.full : GlassSheetState.half,
    expandedColor: paper,
    sheetAnimationStyle: const AnimationStyle(
      duration: enter,
      reverseDuration: leave,
    ),
    builder: body,
  );
}

Future<bool> confirm(
  BuildContext c,
  String title,
  String description,
  String action,
) async =>
    await sheet<bool>(
      c,
      Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: heading),
          small,
          Text(description, style: hint),
          gap,
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(backgroundColor: red),
            child: Text(action),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Batal'),
          ),
        ],
      ),
    ) ??
    false;

class Screen extends StatelessWidget {
  const Screen(
    this.title,
    this.children, {
    this.back = true,
    this.trailing,
    super.key,
  });
  final String title;
  final bool back;
  final List<Widget> children;
  final Widget? trailing;
  @override
  Widget build(BuildContext c) => Scaffold(
    backgroundColor: Colors.transparent,
    body: Sky(
      child: SafeArea(
        bottom: false,
        child: ListView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          padding: EdgeInsets.fromLTRB(20, 20, 20, back ? 62 : 142),
          children: [
            if (back)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => Navigator.maybePop(c),
                  icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                  label: const Text('Kembali'),
                ),
              ),
            Row(
              children: [
                Expanded(child: Text(title, style: titleStyle)),
                ?trailing,
              ],
            ),
            const SizedBox(height: 24),
            ...children,
          ],
        ),
      ),
    ),
  );
}

Widget label(String text) => Padding(
  padding: const EdgeInsets.only(top: 16, bottom: 8),
  child: Text(
    text,
    style: const TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w600,
      color: ink,
    ),
  ),
);
Widget field(
  TextEditingController controller,
  String placeholder, {
  bool numeric = false,
  bool lines = false,
  ValueChanged<String>? changed,
  Widget? prefix,
}) => lines
    ? GlassTextArea(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          color: muted,
        ),
        onChanged: changed,
        surfaceStyle: GlassSurfaceStyle.solid,
        color: pale,
        textStyle: const TextStyle(color: ink),
      )
    : GlassTextField(
        controller: controller,
        placeholder: placeholder,
        placeholderStyle: const TextStyle(
          fontFamily: 'Roboto',
          fontSize: 15,
          color: muted,
        ),
        onChanged: changed,
        prefixIcon: prefix,
        autocorrect: false,
        textStyle: const TextStyle(
          fontFamily: 'Roboto',
          color: ink,
          fontSize: 16,
        ),
        keyboardType: numeric
            ? const TextInputType.numberWithOptions(decimal: true, signed: true)
            : TextInputType.text,
        surfaceStyle: GlassSurfaceStyle.solid,
        color: pale,
        shape: const LiquidRoundedRectangle(borderRadius: 15),
      );

Widget segments(
  List<String> items,
  String selected,
  ValueChanged<String> change,
) => GlassSegmentedControl(
  segments: [for (final item in items) GlassSegment(label: item)],
  selectedIndex: items.indexOf(selected),
  onSegmentSelected: (i) => change(items[i]),
  labelPadding: const EdgeInsets.symmetric(horizontal: 2),
  selectedTextStyle: const TextStyle(
    fontFamily: 'Roboto',
    fontSize: 13,
    fontWeight: FontWeight.w600,
    color: blue,
  ),
  unselectedTextStyle: const TextStyle(
    fontFamily: 'Roboto',
    fontSize: 13,
    color: muted,
  ),
  height: 42,
  backgroundColor: pale,
  indicatorColor: Colors.white,
);

Widget chips(
  Iterable<String> options,
  Iterable<String> selected,
  ValueChanged<String> tap, {
  VoidCallback? add,
}) => Wrap(
  spacing: 7,
  runSpacing: 8,
  children: [
    for (final item in options)
      Press(
        AnimatedContainer(
          duration: leave,
          decoration: BoxDecoration(
            color: selected.contains(item) ? ink : pale,
            borderRadius: BorderRadius.circular(28),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Text(
            item,
            style: TextStyle(
              fontSize: 14,
              color: selected.contains(item) ? Colors.white : ink,
            ),
          ),
        ),
        onTap: () => tap(item),
      ),
    if (add != null)
      Press(
        const Padding(
          padding: EdgeInsets.all(10),
          child: Text(
            '+ Tambah',
            style: TextStyle(color: blue, fontWeight: FontWeight.w600),
          ),
        ),
        onTap: add,
      ),
  ],
);

Future<String?> askText(BuildContext c, String title) async {
  final editor = TextEditingController();
  final result = await sheet<String>(
    c,
    Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: heading),
          gap,
          field(editor, 'Ketik di sini'),
          gap,
          FilledButton(
            onPressed: () {
              if (editor.text.trim().isNotEmpty) {
                Navigator.pop(context, editor.text.trim());
              }
            },
            child: const Text('Tambahkan'),
          ),
        ],
      ),
    ),
  );
  await Future<void>.delayed(enter);
  editor.dispose();
  return result;
}

class DateField extends StatelessWidget {
  final DateTime value;
  final bool timeOnly;
  final ValueChanged<DateTime> onChange;
  const DateField(
    this.value,
    this.onChange, {
    this.timeOnly = false,
    super.key,
  });
  @override
  Widget build(BuildContext c) => Press(
    Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pale,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            timeOnly ? CupertinoIcons.clock : CupertinoIcons.calendar,
            color: blue,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              timeOnly ? hour(value.hour * 60 + value.minute) : stamp(value),
            ),
          ),
          const Icon(CupertinoIcons.chevron_down, size: 14),
        ],
      ),
    ),
    onTap: () async {
      var draft = value;
      final picked = await sheet<DateTime>(
        c,
        Builder(
          builder: (context) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              GlassDatePicker.wheel(
                initialDateTime: DateTime(
                  value.year,
                  value.month,
                  value.day,
                  value.hour,
                  value.minute,
                ),
                mode: timeOnly
                    ? GlassDatePickerMode.time
                    : GlassDatePickerMode.dateAndTime,
                use24hFormat: true,
                surfaceStyle: GlassSurfaceStyle.solid,
                onDateTimeChanged: (d) => draft = DateTime.utc(
                  d.year,
                  d.month,
                  d.day,
                  d.hour,
                  d.minute,
                ),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, draft),
                child: const Text('Pilih waktu'),
              ),
            ],
          ),
        ),
      );
      if (picked != null && c.mounted) {
        onChange(picked);
      }
    },
  );
}

class PhotoInput extends ConsumerWidget {
  final String? file;
  final ValueChanged<String?> change;
  final bool profile;
  const PhotoInput(this.file, this.change, {this.profile = false, super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) => Column(
    children: [
      if (file != null)
        ClipRRect(
          borderRadius: BorderRadius.circular(profile ? 70 : 16),
          child: Image.file(
            File(file!),
            width: profile ? 124 : double.infinity,
            height: profile ? 124 : 156,
            fit: BoxFit.cover,
            errorBuilder: (_, a, b) => const Text('Foto tidak tersedia'),
          ),
        ),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (final source in [ImageSource.gallery, ImageSource.camera])
            TextButton.icon(
              icon: Icon(
                source == ImageSource.camera
                    ? CupertinoIcons.camera
                    : CupertinoIcons.photo,
                size: 20,
              ),
              label: Text(source == ImageSource.camera ? 'Kamera' : 'Galeri'),
              onPressed: () => attempt(c, () async {
                final result = await ref
                    .read(journalProvider)
                    .pickPhoto(source, profile: profile);
                if (result != null && c.mounted) {
                  change(result);
                }
              }),
            ),
          if (file != null)
            IconButton(
              tooltip: 'Lepas foto',
              onPressed: () => change(null),
              icon: const Icon(CupertinoIcons.xmark_circle, color: red),
            ),
        ],
      ),
    ],
  );
}
