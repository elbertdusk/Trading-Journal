import 'dart:async';

import 'package:flutter/services.dart';

import 'database.dart';
import 'ui.dart';

Future<void> newTrade(
  BuildContext c,
  JournalStore store,
  GlassMorphAnchor anchor,
) async {
  final p = store.user;
  final today = day(p.now);
  final locked = p.strict && store.data.atLimit(today);
  if (locked && await sheet<bool>(c, const Guard(), anchor: anchor) != true) {
    return;
  }
  if (c.mounted) {
    await sheet<void>(
      c,
      TradeForm(confirmedDay: locked ? today : null),
      large: true,
      anchor: locked ? null : anchor,
    );
  }
}

class Guard extends StatefulWidget {
  const Guard({super.key});
  @override
  State<Guard> createState() => _GuardState();
}

class _GuardState extends State<Guard>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  int seconds = 10, lastPulse = 0;
  int? pointer;
  Timer? deadline;
  late final AnimationController hold =
      AnimationController(
        vsync: this,
        duration: const Duration(seconds: 3),
        animationBehavior: AnimationBehavior.preserve,
      )..addListener(() {
        final pulse = (hold.value * 3).floor();
        if (pulse > lastPulse) {
          lastPulse = pulse;
          HapticFeedback.mediumImpact();
        }
      });
  late final Timer countdown;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    countdown = Timer.periodic(const Duration(seconds: 1), (timer) {
      setState(() => seconds--);
      if (seconds == 0) {
        timer.cancel();
        HapticFeedback.selectionClick();
      }
    });
  }

  void cancel() {
    deadline?.cancel();
    pointer = null;
    lastPulse = 0;
    hold.reset();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      cancel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    countdown.cancel();
    deadline?.cancel();
    hold.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(CupertinoIcons.shield_lefthalf_fill, size: 34, color: context.blue),
      gap,
      Text(
        'Batas harian tercapai',
        style: heading,
        textAlign: TextAlign.center,
      ),
      small,
      Text(
        'Ambil jeda sejenak. Jika diteruskan, trade ini akan ditandai sebagai overtrade.',
        style: context.hint,
        textAlign: TextAlign.center,
      ),
      gap,
      Roller(
        seconds > 0 ? '$seconds dtk' : 'Siap?',
        style: titleStyle.copyWith(fontSize: 42),
      ),
      gap,
      Listener(
        onPointerDown: (event) {
          if (seconds == 0 && pointer == null) {
            pointer = event.pointer;
            HapticFeedback.lightImpact();
            hold.forward(from: 0);
            deadline = Timer(const Duration(seconds: 3), () {
              if (mounted &&
                  pointer != null &&
                  ModalRoute.of(context)?.isCurrent == true) {
                pointer = null;
                HapticFeedback.heavyImpact();
                Navigator.pop(context, true);
              }
            });
          }
        },
        onPointerUp: (event) {
          if (event.pointer == pointer) {
            cancel();
          }
        },
        onPointerCancel: (event) {
          if (event.pointer == pointer) {
            cancel();
          }
        },
        onPointerMove: (event) {
          if (event.pointer == pointer &&
              event.delta.distance > 0 &&
              (event.localPosition.dy < 0 ||
                  event.localPosition.dy > 64 ||
                  event.localPosition.dx < 0 ||
                  event.localPosition.dx >
                      MediaQuery.sizeOf(context).width - 40)) {
            cancel();
          }
        },
        child: AnimatedContainer(
          duration: leave,
          height: 64,
          padding: const EdgeInsets.symmetric(horizontal: 18),
          decoration: BoxDecoration(
            color: seconds == 0 ? actionBlue : const Color(0xff727c91),
            borderRadius: BorderRadius.circular(34),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedBuilder(
                animation: hold,
                builder: (_, child) => SizedBox.square(
                  dimension: 25,
                  child: CircularProgressIndicator(
                    value: hold.value,
                    strokeWidth: 3,
                    backgroundColor: Colors.white30,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Flexible(
                child: Text(
                  seconds == 0
                      ? 'Tahan 3 Detik untuk Lanjut'
                      : 'Tunggu sampai jeda selesai',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      small,
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: Text('Batal & Tutup'),
      ),
    ],
  );
}

class TradeForm extends ConsumerStatefulWidget {
  const TradeForm({this.confirmedDay, this.trade, super.key});
  final DateTime? confirmedDay;
  final Trade? trade;
  @override
  ConsumerState<TradeForm> createState() => _TradeFormState();
}

class _TradeFormState extends ConsumerState<TradeForm> {
  final price = TextEditingController(),
      stop = TextEditingController(),
      target = TextEditingController(),
      note = TextEditingController(),
      pnl = TextEditingController();
  late final store = ref.read(journalProvider);
  late final p = store.user;
  late final instruments = {...p.instruments}, methods = {...p.methods};
  late String symbol = instruments.first, method = methods.firstOrNull ?? '';
  String side = 'BUY',
      rating = 'A',
      emotion = emotions.first,
      unit = 'USD',
      result = 'WIN';
  String? photo;
  late DateTime time = p.now;
  Trade? get trade => widget.trade;
  bool get closing => trade != null;

  @override
  void dispose() {
    for (final controller in [price, stop, target, note, pnl]) {
      controller.dispose();
    }
    super.dispose();
  }

  double? get ratio => rewardRisk(
    side,
    number(price.text) ?? 0,
    number(stop.text) ?? 0,
    number(target.text) ?? 0,
  );
  Future<void> addOption(bool instrument) async {
    final value = await askText(
      context,
      instrument ? 'Instrumen baru' : 'Metode baru',
    );
    if (value != null && mounted) {
      setState(() {
        if (instrument) {
          symbol = value.toUpperCase();
          instruments.add(symbol);
        } else {
          method = value;
          methods.add(value);
        }
      });
    }
  }

  Future<void> save() async {
    final entered = number(price.text);
    if (entered == null || entered <= 0) {
      throw const FormatException('Masukkan harga yang valid.');
    }
    final at = fromClock(time, p.wib);
    if (at.isAfter(DateTime.now())) {
      throw const FormatException('Waktu tidak boleh di masa depan.');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    if (closing) {
      final t = trade!;
      final amount = number(pnl.text);
      if (at.isBefore(t.time)) {
        throw const FormatException('Waktu exit tidak boleh mendahului entry.');
      }
      if (amount == null) {
        throw const FormatException('Isi PnL terlebih dahulu.');
      }
      if ((result == 'WIN' && amount <= 0) ||
          (result == 'LOSS' && amount >= 0) ||
          (result == 'BE' && amount != 0)) {
        throw const FormatException(
          'PnL harus positif untuk WIN, negatif untuk LOSS, dan nol untuk BE.',
        );
      }
      await store.db.change(
        Trade({
          ...t.row,
          'exit_price': entered,
          'status': 'CLOSED',
          'result': result,
          'exit_time': at.millisecondsSinceEpoch,
          'pnl_value': amount,
          'pnl_unit': unit,
          'r_multiple': t.multiple(entered),
          'exit_emotion': emotion,
          'evaluation': note.text.trim(),
          'after_photo_path': photo,
          'updated_at': now,
        }),
      );
    } else {
      final sl = number(stop.text), tp = number(target.text);
      if (sl == null || tp == null || sl <= 0 || tp <= 0 || ratio == null) {
        throw FormatException(
          side == 'BUY'
              ? 'Untuk BUY, SL < Entry < TP.'
              : 'Untuk SELL, TP < Entry < SL.',
        );
      }
      if (method.isEmpty) {
        throw const FormatException('Tambahkan metode atau strategi.');
      }
      final draft = Trade({
        'instrument': symbol,
        'direction': side,
        'entry_time': at.millisecondsSinceEpoch,
        'session': session(time),
        'entry_price': entered,
        'initial_sl': sl,
        'current_sl': sl,
        'tp_price': tp,
        'is_breakeven': 0,
        'setup_rating': rating,
        'method': method,
        'note': note.text.trim(),
        'running_notes_json': '[]',
        'entry_emotion': emotion,
        'before_photo_path': photo,
        'status': 'OPEN',
        'created_at': now,
        'updated_at': now,
      });
      try {
        await store.db.add(draft, confirmed: widget.confirmedDay == day(time));
      } on LimitReached {
        if (!mounted) {
          return;
        }
        if (await sheet<bool>(context, const Guard()) != true) {
          throw const FormatException('Trade belum disimpan.');
        }
        await store.db.add(draft, confirmed: true);
      }
    }
    await store.reload();
  }

  @override
  Widget build(BuildContext c) {
    final value = number(price.text);
    void refresh(String _) => setState(() {});
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                closing ? 'Tutup ${trade!.instrument}' : 'Trade baru',
                style: titleStyle.copyWith(fontSize: 27),
              ),
            ),
            IconButton(
              tooltip: 'Tutup',
              onPressed: () => Navigator.pop(c),
              icon: Icon(CupertinoIcons.xmark_circle_fill, color: c.muted),
            ),
          ],
        ),
        gap,
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!closing) ...[
                Text('Instrumen', style: heading),
                small,
                chips(
                  instruments,
                  [symbol],
                  (v) => setState(() => symbol = v),
                  add: () => addOption(true),
                ),
                label('Arah'),
                segments(sides, side, (v) => setState(() => side = v)),
              ] else ...[
                Text('Hasil trade', style: heading),
                small,
                segments(
                  outcomes,
                  result,
                  (v) => setState(() {
                    result = v;
                    if (v == 'BE') {
                      pnl.text = '0';
                      price.text = trade!.entry.toString();
                    }
                  }),
                ),
              ],
              label('Waktu ${closing ? "exit" : "entry"} · ${p.zone}'),
              DateField(time, (v) => setState(() => time = v)),
              if (!closing) ...[
                small,
                Text(
                  'Sesi ${session(time).replaceAll("_", " ")}',
                  style: c.hint,
                ),
              ],
              label(closing ? 'Harga exit' : 'Harga entry'),
              field(price, '0,00', numeric: true, changed: refresh),
              if (!closing) ...[
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label('Stop loss'),
                          field(stop, 'SL', numeric: true, changed: refresh),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          label('Take profit'),
                          field(target, 'TP', numeric: true, changed: refresh),
                        ],
                      ),
                    ),
                  ],
                ),
                gap,
                Row(
                  children: [
                    Expanded(child: Text('Risk to reward', style: c.hint)),
                    Roller(
                      ratio == null
                          ? '1 : —'
                          : '1 : ${ratio!.toStringAsFixed(2)}',
                    ),
                  ],
                ),
              ] else ...[
                label('Satuan PnL'),
                segments(units, unit, (v) => setState(() => unit = v)),
                label('PnL bersih'),
                field(pnl, 'Gunakan minus untuk rugi', numeric: true),
                gap,
                Row(
                  children: [
                    Expanded(child: Text('R dari SL awal', style: c.hint)),
                    Roller(
                      value == null
                          ? '—'
                          : '${format(trade!.multiple(value), sign: true)}R',
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        gap,
        CardBox(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!closing) ...[
                Text('Setup rating', style: heading),
                small,
                segments(ratings, rating, (v) => setState(() => rating = v)),
                label('Metode / strategi'),
                chips(
                  methods,
                  [method],
                  (v) => setState(() => method = v),
                  add: () => addOption(false),
                ),
              ],
              label(closing ? 'Emosi saat exit' : 'Emosi saat entry'),
              chips(emotions, [emotion], (v) => setState(() => emotion = v)),
              label(closing ? 'Evaluasi' : 'Catatan kecil'),
              field(
                note,
                closing
                    ? 'Apa yang kamu pelajari?'
                    : 'Alasan mengambil posisi…',
                lines: true,
              ),
              label(
                closing ? 'Foto sesudah · opsional' : 'Foto sebelum · opsional',
              ),
              Center(
                child: PhotoInput(photo, (v) => setState(() => photo = v)),
              ),
            ],
          ),
        ),
        gap,
        ActionButton(
          closing ? 'Tutup Trade' : 'Simpan Trade',
          save,
          next: () => Navigator.pop(c),
          icon: CupertinoIcons.check_mark,
        ),
        gap,
      ],
    );
  }
}
