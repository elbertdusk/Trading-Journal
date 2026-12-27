import 'ui.dart';
import 'trade_form.dart';

String amount(Trade t) => '${format(t.pnl, sign: true)} ${t.unit}';
String price(num value) => format(value, digits: 8);

class TradeList extends StatefulWidget {
  const TradeList(this.trades, {super.key});
  final List<Trade> trades;
  @override
  State<TradeList> createState() => _TradeListState();
}

class _TradeListState extends State<TradeList> {
  final key = GlobalKey<AnimatedListState>();
  late final items = [...widget.trades];
  @override
  void didUpdateWidget(TradeList oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ids = widget.trades.map((t) => t.id).toSet();
    for (var i = items.length - 1; i >= 0; i--) {
      if (!ids.contains(items[i].id)) {
        final t = items.removeAt(i);
        key.currentState!.removeItem(
          i,
          (c, a) =>
              transition(c, a, HeroMode(enabled: false, child: TradeCard(t))),
          duration: leave,
        );
      }
    }
    for (var i = 0; i < widget.trades.length; i++) {
      final t = widget.trades[i];
      if (i == items.length || items[i].id != t.id) {
        items.insert(i, t);
        key.currentState!.insertItem(i, duration: enter);
      } else {
        items[i] = t;
      }
    }
  }

  Widget transition(BuildContext c, Animation<double> a, Widget child) {
    final fade = FadeTransition(opacity: a, child: child);
    return reduced(c)
        ? fade
        : SizeTransition(
            sizeFactor: CurvedAnimation(parent: a, curve: Curves.easeOutCubic),
            child: fade,
          );
  }

  @override
  Widget build(BuildContext c) => AnimatedList(
    key: key,
    initialItemCount: items.length,
    shrinkWrap: true,
    padding: EdgeInsets.zero,
    physics: const NeverScrollableScrollPhysics(),
    itemBuilder: (c, index, a) {
      final t = items[index];
      return transition(
        c,
        a,
        Stagger(index, TradeCard(t), key: ValueKey(t.id)),
      );
    },
  );
}

class TradeCard extends ConsumerWidget {
  const TradeCard(this.t, {this.expanded = false, super.key});
  final Trade t;
  final bool expanded;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider);
    final p = store.user;
    final color = t.side == 'BUY' ? c.green : c.red;
    final content = CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (t.before != null) ...[
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.file(
                    File(t.before!),
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                    cacheWidth: 120,
                    errorBuilder: (_, a, b) => const SizedBox.shrink(),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.instrument,
                      style: heading,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      '${t.method} · ${t.rating}',
                      style: c.hint,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  t.side,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: color,
                  ),
                ),
              ),
              if (!expanded)
                Padding(
                  padding: EdgeInsets.only(left: 8),
                  child: Icon(
                    CupertinoIcons.chevron_right,
                    color: c.muted,
                    size: 15,
                  ),
                ),
            ],
          ),
          gap,
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              Text(stamp(p.wall(t.time)), style: c.hint),
              Text(
                t.market.replaceAll('_', ' '),
                style: c.hint.copyWith(fontSize: 12, height: 1.65),
              ),
              if (t.over)
                Text(
                  'Overtrade',
                  style: TextStyle(color: c.red, fontWeight: FontWeight.w600),
                ),
            ],
          ),
          small,
          if (t.open)
            Wrap(
              spacing: 15,
              runSpacing: 6,
              children: [
                for (final (label, value) in [
                  ('Entry', t.entry),
                  ('SL', t.stop),
                  ('TP', t.target),
                ])
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: c.hint),
                      Text(
                        price(value),
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                if (t.be)
                  Text(
                    'BE aktif',
                    style: TextStyle(
                      color: c.green,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            )
          else
            Wrap(
              spacing: 14,
              children: [
                Text(
                  t.result!,
                  style: TextStyle(
                    color: t.pnl >= 0 ? c.green : c.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(amount(t)),
                Text('${format(t.r, sign: true)}R'),
              ],
            ),
          if (expanded) ...[
            const Divider(height: 28),
            Text(
              'SL awal  ${price(t.initial)}    ·    Emosi  ${t.emotion}',
              style: c.hint,
            ),
            if (t.note.isNotEmpty) ...[small, Text(t.note)],
          ],
        ],
      ),
    );
    final card = HeroMode(
      enabled: !reduced(c),
      child: Hero(
        tag: 'trade-${t.id}',
        child: Material(type: MaterialType.transparency, child: content),
      ),
    );
    if (expanded) {
      return card;
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedSize(
        duration: motion(c),
        reverseDuration: leave,
        child: Column(
          children: [
            Press(card, onTap: () => pushPage(c, Detail(t.id))),
            if (t.open) QuickActions(t),
          ],
        ),
      ),
    );
  }
}

class QuickActions extends ConsumerWidget {
  const QuickActions(this.t, {super.key});
  final Trade t;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.read(journalProvider);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 4,
      children: [
        if (!t.be)
          TextButton(
            onPressed: () => attempt(c, () async {
              await store.db.change(
                t.updateStop(t.entry, t.target, '', DateTime.now()),
              );
              await store.reload();
              if (c.mounted) {
                message(c, 'Breakeven aktif. SL sama dengan harga entry.');
              }
            }),
            child: Text('Set BE'),
          ),
        TextButton(
          onPressed: () => sheet(c, EditTrade(t)),
          child: Text('Edit SL/TP'),
        ),
        TextButton(
          onPressed: () => sheet(c, TradeForm(trade: t), large: true),
          child: Text('Tutup trade'),
        ),
      ],
    );
  }
}

class EditTrade extends ConsumerStatefulWidget {
  const EditTrade(this.t, {super.key});
  final Trade t;
  @override
  ConsumerState<EditTrade> createState() => _EditTradeState();
}

class _EditTradeState extends ConsumerState<EditTrade> {
  late final sl = TextEditingController(text: widget.t.stop.toString()),
      tp = TextEditingController(text: widget.t.target.toString());
  final note = TextEditingController();
  @override
  void dispose() {
    sl.dispose();
    tp.dispose();
    note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('Kelola ${widget.t.instrument}', style: heading),
      label('Stop loss'),
      field(sl, 'SL', numeric: true),
      label('Take profit'),
      field(tp, 'TP', numeric: true),
      label('Catatan perkembangan'),
      field(note, 'Tambahkan catatan…', lines: true),
      gap,
      ActionButton('Simpan perubahan', () async {
        final a = number(sl.text), b = number(tp.text);
        final t = widget.t;
        if (a == null ||
            b == null ||
            a <= 0 ||
            b <= 0 ||
            (t.side == 'BUY'
                ? (a >= b || b <= t.entry)
                : (a <= b || b >= t.entry))) {
          throw const FormatException('Periksa kembali posisi SL dan TP.');
        }
        final store = ref.read(journalProvider);
        await store.db.change(t.updateStop(a, b, note.text, DateTime.now()));
        await store.reload();
      }, next: () => Navigator.pop(c)),
    ],
  );
}

class Detail extends ConsumerWidget {
  const Detail(this.id, {super.key});
  final int id;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider);
    final t = store.data.trades.where((t) => t.id == id).firstOrNull;
    if (t == null) {
      return const SizedBox.shrink();
    }
    return Screen(
      'Detail trade',
      trailing: IconButton(
        tooltip: 'Hapus trade',
        onPressed: () async {
          if (await confirm(
                c,
                'Hapus ${t.instrument}?',
                'Trade serta catatannya akan dihapus dari jurnal.',
                'Hapus trade',
              ) &&
              c.mounted) {
            await attempt(c, () async {
              await store.db.remove(id);
              if (c.mounted) {
                Navigator.pop(c);
              }
              await store.reload();
            });
          }
        },
        icon: Icon(CupertinoIcons.trash, color: c.red),
      ),
      [
        TradeCard(t, expanded: true),
        if (t.open) QuickActions(t),
        if (t.notes.isNotEmpty) ...[
          label('Perkembangan posisi'),
          CardBox(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final item in t.notes)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Text('•  $item'),
                  ),
              ],
            ),
          ),
        ],
        if (!t.open) ...[
          gap,
          CardBox(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Eksekusi', style: heading),
                small,
                Text(
                  'Entry  ${price(t.entry)}    →    Exit  ${price(t.price("exit_price"))}',
                ),
                small,
                Text(
                  'SL  ${price(t.stop)}    ·    TP  ${price(t.target)}',
                  style: c.hint,
                ),
                small,
                Text(
                  'Ditutup ${stamp(store.user.wall(t.exit))} · ${store.user.zone}',
                  style: c.hint,
                ),
                gap,
                Text(
                  'Emosi saat exit · ${t.row["exit_emotion"]}',
                  style: heading,
                ),
                small,
                Text(
                  t.row['evaluation'] == ''
                      ? 'Belum ada evaluasi.'
                      : t.row['evaluation'] as String? ?? '',
                ),
              ],
            ),
          ),
        ],
        if (t.before != null || t.after != null) ...[gap, PhotoCompareView(t)],
      ],
    );
  }
}

class PhotoCompareView extends StatefulWidget {
  const PhotoCompareView(this.trade, {super.key});
  final Trade trade;
  @override
  State<PhotoCompareView> createState() => _PhotoCompareViewState();
}

class _PhotoCompareViewState extends State<PhotoCompareView> {
  double fraction = .5;
  Widget photo(String file) => Image.file(
    File(file),
    width: double.infinity,
    height: 230,
    fit: BoxFit.contain,
    errorBuilder: (_, a, b) => const Center(child: Text('Foto tidak tersedia')),
  );
  @override
  Widget build(BuildContext context) {
    final t = widget.trade;
    final both = t.before != null && t.after != null;
    return CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            both
                ? 'Sebelum / Sesudah'
                : t.before != null
                ? 'Sebelum'
                : 'Sesudah',
            style: heading,
          ),
          gap,
          if (!both)
            photo(t.before ?? t.after!)
          else ...[
            Stack(
              children: [
                photo(t.after!),
                ClipRect(
                  child: Align(
                    widthFactor: fraction,
                    alignment: Alignment.centerLeft,
                    child: photo(t.before!),
                  ),
                ),
                Positioned.fill(
                  child: Align(
                    alignment: Alignment(fraction * 2 - 1, 0),
                    child: Container(width: 2, color: context.blue),
                  ),
                ),
              ],
            ),
            Slider(
              value: fraction,
              onChanged: (v) => setState(() => fraction = v),
            ),
            Text('Geser untuk membandingkan foto.', style: context.hint),
          ],
        ],
      ),
    );
  }
}

class History extends ConsumerStatefulWidget {
  const History({super.key});
  @override
  ConsumerState<History> createState() => _HistoryState();
}

class _HistoryState extends ConsumerState<History> {
  final search = TextEditingController();
  Map<String, Set<String>> filter = {};
  static const fields = <String, (String, List<String>)>{
    'status': ('Status', ['OPEN', 'CLOSED']),
    'result': ('Hasil', outcomes),
    'direction': ('Arah', sides),
    'session': ('Sesi', sessions),
    'setup_rating': ('Rating', ratings),
    'is_overtrade': ('Overtrade', ['1', '0']),
  };
  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> filters(GlassMorphAnchor anchor) async {
    final draft = {
      for (final k in fields.keys) k: {...?filter[k]},
    };
    final ok = await sheet<bool>(
      context,
      StatefulBuilder(
        builder: (c, update) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Filter riwayat', style: heading)),
                TextButton(
                  onPressed: () => update(() {
                    for (final s in draft.values) {
                      s.clear();
                    }
                  }),
                  child: Text('Atur ulang'),
                ),
              ],
            ),
            for (final k in fields.keys) ...[
              label(fields[k]!.$1),
              if (k == 'is_overtrade')
                chips(
                  ['Ya', 'Tidak'],
                  draft[k]!.map((v) => v == '1' ? 'Ya' : 'Tidak'),
                  (v) => update(() {
                    final value = v == 'Ya' ? '1' : '0';
                    if (!draft[k]!.remove(value)) {
                      draft[k]!.add(value);
                    }
                  }),
                )
              else
                chips(
                  fields[k]!.$2,
                  draft[k]!,
                  (v) => update(() {
                    if (!draft[k]!.remove(v)) {
                      draft[k]!.add(v);
                    }
                  }),
                ),
            ],
            gap,
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(c, true),
                child: Text('Terapkan filter'),
              ),
            ),
          ],
        ),
      ),
      anchor: anchor,
    );
    if (ok == true && mounted) {
      setState(() => filter = draft);
    }
  }

  @override
  Widget build(BuildContext c) {
    final items = ref
        .watch(journalProvider)
        .data
        .trades
        .where((t) => t.matches(search.text, filter))
        .toList();
    return Screen(
      'Riwayat',
      back: false,
      trailing: GlassMorphTrigger(
        builder: (_, anchor) => GlassButton(
          icon: Icon(
            CupertinoIcons.slider_horizontal_3,
            color: filter.values.any((s) => s.isNotEmpty) ? c.blue : c.ink,
          ),
          label: 'Filter',
          onTap: () => filters(anchor),
        ),
      ),
      [
        GlassTextField.search(
          controller: search,
          placeholder: 'Instrumen, metode, catatan',
          onChanged: (_) => setState(() {}),
          prefixIcon: Icon(CupertinoIcons.search, size: 20),
          surfaceStyle: GlassSurfaceStyle.solid,
          color: c.card,
          textStyle: TextStyle(color: c.ink, fontFamily: appFont),
          placeholderStyle: c.hint.copyWith(fontFamily: appFont),
        ),
        gap,
        Roller('${items.length} trade', style: c.hint),
        small,
        TradeList(items),
        if (items.isEmpty)
          CardBox(Text('Tidak ada trade yang cocok.', style: c.hint)),
      ],
    );
  }
}
