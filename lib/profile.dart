import 'paperclip.dart';
import 'theme_picker.dart';
import 'ui.dart';

class Setup extends ConsumerStatefulWidget {
  const Setup({this.original, this.start = 0, super.key});
  final Profile? original;
  final int start;
  @override
  ConsumerState<Setup> createState() => _SetupState();
}

class _SetupState extends ConsumerState<Setup> {
  late final Profile p = widget.original?.copy() ?? Profile();
  late int step = widget.start;
  late final name = TextEditingController(text: p.name),
      username = TextEditingController(text: p.username);
  late final instruments = {...symbols, ...p.instruments};
  bool get editing => widget.original != null;
  static const titles = [
    'Pilih tampilan',
    'Siapa nama\nlengkapmu?',
    'Pilih nama\npengguna',
    'Tambahkan\nfoto profil',
    'Seberapa jauh\npengalamanmu?',
    'Apa gaya\ntradingmu?',
    'Apa instrumen\nfavoritmu?',
    'Hari apa kamu\naktif trading?',
    'Kapan kamu\nbiasa trading?',
    'Tetapkan batas\ntrade harian',
  ];
  static const subs = [
    'Kamu bisa mengubahnya kapan saja di Profil.',
    'Nama ini akan muncul di halaman Home.',
    'Gunakan satu kata tanpa spasi.',
    'Opsional. Kamu bisa menggantinya nanti.',
    'Pilih yang paling sesuai saat ini.',
    'Pilih satu gaya yang paling sering kamu gunakan.',
    'Pilih satu atau beberapa instrumen.',
    'Pilih semua hari yang sesuai.',
    'Sesuaikan jam mulai, selesai, dan zona waktu.',
    'Beri dirimu waktu untuk berpikir sebelum melewati batas.',
  ];
  bool get ready => switch (step) {
    1 => p.name.trim().isNotEmpty,
    2 => p.username.isNotEmpty && !RegExp(r'\s').hasMatch(p.username),
    4 => p.level.isNotEmpty,
    5 => p.style.isNotEmpty,
    6 => p.instruments.isNotEmpty,
    7 => p.days.isNotEmpty,
    8 => p.start != p.end,
    _ => true,
  };
  @override
  void dispose() {
    name.dispose();
    username.dispose();
    super.dispose();
  }

  void back() {
    if (step > 0 && !editing) {
      setState(() => step--);
    } else if (editing) {
      Navigator.pop(context);
    }
  }

  void advance() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => step++);
  }

  Widget choices(
    List<String> values,
    String selected,
    ValueChanged<String> choose,
  ) => Column(
    children: [
      for (final v in values)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Press(
            AnimatedContainer(
              duration: leave,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 17),
              decoration: BoxDecoration(
                color: selected == v
                    ? context.blue.withValues(alpha: .12)
                    : context.card,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      v,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: selected == v ? context.blue : context.ink,
                      ),
                    ),
                  ),
                  Icon(
                    selected == v
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.circle,
                    color: selected == v ? context.blue : context.muted,
                  ),
                ],
              ),
            ),
            onTap: () => setState(() => choose(v)),
          ),
        ),
    ],
  );
  Widget question() => switch (step) {
    0 => const ThemePicker(preview: true),
    1 => CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nama lengkap', style: heading),
          gap,
          field(
            name,
            'Contoh, Dimas Pratama',
            changed: (v) => setState(() => p.name = v),
          ),
        ],
      ),
    ),
    2 => CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Username', style: heading),
          gap,
          field(
            username,
            'namapengguna',
            prefix: Text('@'),
            changed: (v) => setState(() => p.username = v),
          ),
          if (p.username.isNotEmpty && !ready)
            Text(
              'Username tidak boleh mengandung spasi.',
              style: TextStyle(color: context.red),
            ),
        ],
      ),
    ),
    3 => CardBox(
      Column(
        children: [
          if (p.photo == null)
            CircleAvatar(
              radius: 52,
              backgroundColor: context.pale,
              child: Icon(
                CupertinoIcons.person,
                size: 48,
                color: context.muted,
              ),
            ),
          PhotoInput(
            p.photo,
            (v) => setState(() => p.photo = v),
            profile: true,
          ),
        ],
      ),
    ),
    4 => choices(levels, p.level, (v) => p.level = v),
    5 => choices(styles, p.style, (v) => p.style = v),
    6 => CardBox(
      chips(
        instruments,
        p.instruments,
        (v) => setState(() {
          if (!p.instruments.remove(v)) {
            p.instruments.add(v);
          }
        }),
        add: () async {
          final value = (await askText(
            context,
            'Tambah instrumen',
          ))?.toUpperCase();
          if (value != null && mounted) {
            setState(() {
              instruments.add(value);
              if (!p.instruments.contains(value)) {
                p.instruments.add(value);
              }
            });
          }
        },
      ),
    ),
    7 => CardBox(
      chips(
        weekdays,
        p.days.map((d) => weekdays[d - 1]),
        (v) => setState(() {
          final index = weekdays.indexOf(v) + 1;
          if (!p.days.remove(index)) {
            p.days.add(index);
          }
        }),
      ),
    ),
    8 => CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          segments(
            ['WIB', 'Lokal'],
            p.zone,
            (v) => setState(() => p.wib = v == 'WIB'),
          ),
          label('Mulai'),
          DateField(
            DateTime.utc(2026, 1, 1, 0, p.start),
            (v) => setState(() => p.start = v.hour * 60 + v.minute),
            timeOnly: true,
          ),
          label('Selesai'),
          DateField(
            DateTime.utc(2026, 1, 1, 0, p.end),
            (v) => setState(() => p.end = v.hour * 60 + v.minute),
            timeOnly: true,
          ),
          if (!ready)
            Text(
              'Pilih jam selesai yang berbeda.',
              style: TextStyle(color: context.red),
            ),
        ],
      ),
    ),
    _ => CardBox(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Roller(
                  '${p.limit} trade',
                  style: titleStyle.copyWith(fontSize: 24),
                ),
              ),
              GlassStepper(
                value: p.limit.toDouble(),
                min: 1,
                max: 100,
                onChanged: (v) => setState(() => p.limit = v.toInt()),
              ),
            ],
          ),
          const Divider(height: 36),
          Row(
            children: [
              Expanded(child: Text('Strict Mode', style: heading)),
              GlassSwitch(
                value: p.strict,
                activeColor: const Color(0xff34c759),
                onChanged: (v) => setState(() => p.strict = v),
              ),
            ],
          ),
          small,
          Text(
            p.strict
                ? 'Saat mencapai batas, tunggu 10 detik lalu tahan tombol selama 3 detik untuk lanjut.'
                : 'Trade yang melewati batas tetap tercatat sebagai overtrade.',
            style: context.hint,
          ),
        ],
      ),
    ),
  };
  @override
  Widget build(BuildContext c) {
    final finish = editing || step == titles.length - 1;
    return PopScope(
      canPop: editing || step == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          back();
        }
      },
      child: Scaffold(
        body: Sky(
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 540),
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 12, 22, 0),
                      child: Row(
                        children: [
                          if (step > 0 || editing)
                            TextButton.icon(
                              onPressed: back,
                              icon: Icon(CupertinoIcons.chevron_left, size: 17),
                              label: Text('Kembali'),
                            )
                          else
                            Expanded(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Brand(),
                                    SizedBox(width: 10),
                                    Text(
                                      paperclipName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 16,
                                        letterSpacing: -.4,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (step > 0 || editing) const Spacer(),
                          if (!editing)
                            Roller(
                              '${two(step + 1)} / ${titles.length}',
                              style: c.hint,
                            ),
                        ],
                      ),
                    ),
                    if (!editing)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 18, 24, 0),
                        child: GlassProgressIndicator.linear(
                          value: (step + 1) / titles.length,
                          color: c.blue,
                          backgroundColor: c.tones.outlineVariant,
                          height: 5,
                        ),
                      ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: AnimatedSwitcher(
                          duration: motion(c),
                          reverseDuration: leave,
                          child: Column(
                            key: ValueKey(step),
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              SizedBox(
                                height: MediaQuery.sizeOf(c).height * .064,
                              ),
                              Stack(
                                alignment: Alignment.centerRight,
                                children: [
                                  if (step != 0 &&
                                      MediaQuery.sizeOf(c).width > 352)
                                    const Orb(size: 88),
                                  Padding(
                                    padding: EdgeInsets.only(
                                      right:
                                          step == 0 ||
                                              MediaQuery.sizeOf(c).width <= 352
                                          ? 0
                                          : 76,
                                    ),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        titles[step],
                                        style: titleStyle.copyWith(
                                          fontSize: step == 0 ? 34 : 30,
                                          fontFamily: displayFont,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              small,
                              Text(subs[step], style: c.hint),
                              const SizedBox(height: 30),
                              question(),
                              gap,
                            ],
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 18),
                      child: Column(
                        children: [
                          if (step == 3 && !editing)
                            TextButton(
                              onPressed: advance,
                              child: Text('Lewati'),
                            ),
                          if (step == 0 && !editing)
                            Padding(
                              padding: EdgeInsets.only(bottom: 20),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    CupertinoIcons.lock_shield,
                                    size: 16,
                                    color: c.muted,
                                  ),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'Data hanya tersimpan di perangkat ini',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: c.muted,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (finish)
                            ActionButton(
                              editing ? 'Simpan perubahan' : 'Mulai Jurnal',
                              ready
                                  ? () async {
                                      await ref.read(journalProvider).save(p);
                                    }
                                  : null,
                              next: editing ? () => Navigator.pop(c) : null,
                            )
                          else
                            Press(
                              Container(
                                height: 56,
                                decoration: BoxDecoration(
                                  color: ready
                                      ? actionBlue
                                      : const Color(0xff646f86),
                                  borderRadius: BorderRadius.circular(30),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                ),
                                child: const Row(
                                  children: [
                                    Text(
                                      'Lanjut',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Spacer(),
                                    Icon(
                                      CupertinoIcons.arrow_right,
                                      color: Colors.white,
                                    ),
                                  ],
                                ),
                              ),
                              onTap: ready ? advance : null,
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider), p = store.user;
    void edit(int i) => pushPage(c, Setup(original: p, start: i));
    Widget tile(IconData icon, String title, String value, VoidCallback tap) =>
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: c.blue.withValues(alpha: .13),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: c.blue, size: 19),
          ),
          title: Text(
            title,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
          subtitle: value.isEmpty
              ? null
              : Text(
                  value,
                  style: c.hint,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
          trailing: Icon(
            CupertinoIcons.chevron_right,
            size: 16,
            color: c.muted,
          ),
          onTap: tap,
        );
    Future<void> methods() async {
      final draft = p.copy();
      final ok = await sheet<bool>(
        c,
        StatefulBuilder(
          builder: (context, update) => Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Metode trading', style: heading),
              small,
              Text(
                'Ketuk metode untuk menghapusnya dari pilihan. Riwayat tetap tersimpan.',
                style: c.hint,
              ),
              gap,
              chips(
                draft.methods,
                draft.methods,
                (v) => update(() => draft.methods.remove(v)),
                add: () async {
                  final input = await askText(context, 'Metode baru');
                  if (input != null &&
                      context.mounted &&
                      !draft.methods.contains(input)) {
                    update(() => draft.methods.add(input));
                  }
                },
              ),
              gap,
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Simpan'),
              ),
            ],
          ),
        ),
      );
      if (ok == true && c.mounted) {
        await attempt(c, () => store.save(draft));
      }
    }

    Rect origin() {
      final box = c.findRenderObject()! as RenderBox;
      return box.localToGlobal(Offset.zero) & box.size;
    }

    return Screen('Profil', back: false, [
      const ThemePicker(),
      gap,
      CardBox(
        Column(
          children: [
            Press(Avatar(p, radius: 42), onTap: () => edit(3)),
            small,
            Text(p.name, style: heading, textAlign: TextAlign.center),
            Text('@${p.username}', style: c.hint),
            const Divider(height: 28),
            tile(CupertinoIcons.person, 'Nama lengkap', p.name, () => edit(1)),
            tile(CupertinoIcons.at, 'Username', p.username, () => edit(2)),
            tile(CupertinoIcons.photo, 'Foto profil', '', () => edit(3)),
            tile(
              CupertinoIcons.chart_bar,
              'Pengalaman',
              p.level,
              () => edit(4),
            ),
            tile(CupertinoIcons.bolt, 'Gaya trading', p.style, () => edit(5)),
          ],
        ),
      ),
      label('Preferensi trading'),
      CardBox(
        Column(
          children: [
            tile(
              CupertinoIcons.star,
              'Instrumen',
              p.instruments.join(', '),
              () => edit(6),
            ),
            tile(
              CupertinoIcons.square_grid_2x2,
              'Metode',
              p.methods.isEmpty ? 'Tambah metode' : p.methods.join(', '),
              methods,
            ),
            tile(
              CupertinoIcons.calendar,
              'Hari aktif',
              p.days.map((d) => weekdays[d - 1].substring(0, 3)).join(', '),
              () => edit(7),
            ),
            tile(
              CupertinoIcons.clock,
              'Jam & zona waktu sesi',
              '${hour(p.start)} – ${hour(p.end)} · ${p.zone}',
              () => edit(8),
            ),
            tile(
              CupertinoIcons.shield,
              'Aturan disiplin',
              '${p.limit} trade per hari · Strict Mode ${p.strict ? "aktif" : "nonaktif"}',
              () => edit(9),
            ),
          ],
        ),
      ),
      label('Review mingguan'),
      CardBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Pengingat hari Minggu',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
                GlassSwitch(
                  value: p.reminder,
                  activeColor: const Color(0xff34c759),
                  onChanged: (v) =>
                      attempt(c, () => store.save(p.copy()..reminder = v)),
                ),
              ],
            ),
            gap,
            DateField(
              DateTime.utc(2026, 1, 1, 0, p.reminderTime),
              (d) => attempt(
                c,
                () =>
                    store.save(p.copy()..reminderTime = d.hour * 60 + d.minute),
              ),
              timeOnly: true,
            ),
            small,
            Text(
              'Zona waktu ${p.zone}. Di Android 13 atau lebih baru, buka Pengaturan → Aplikasi → Paperclip → Notifikasi jika izin tidak muncul.',
              style: c.hint,
            ),
          ],
        ),
      ),
      label('Data lokal'),
      CardBox(
        Column(
          children: [
            tile(
              CupertinoIcons.share,
              'Ekspor CSV',
              'Bagikan semua trade',
              () => attempt(c, () => store.share(false, origin())),
            ),
            tile(
              CupertinoIcons.tray_arrow_up,
              'Cadangkan JSON',
              'Termasuk foto. Simpan berkas di tempat aman.',
              () => attempt(c, () => store.share(true, origin())),
            ),
            tile(
              CupertinoIcons.tray_arrow_down,
              'Pulihkan JSON',
              'Ganti data dengan salinan cadangan',
              () => attempt(c, () async {
                final input = await store.pickBackup();
                if (input == null || !c.mounted) {
                  return;
                }
                if (await confirm(
                  c,
                  'Pulihkan jurnal?',
                  'Seluruh data jurnal saat ini akan diganti dengan isi cadangan.',
                  'Pulihkan',
                )) {
                  try {
                    await store.restore(input);
                  } on FormatException catch (e) {
                    if (e.message.startsWith('Data dipulihkan')) {
                      rethrow;
                    }
                    throw const FormatException(
                      'Cadangan tidak valid. Data lama tetap tersedia.',
                    );
                  }
                  if (c.mounted) {
                    message(c, 'Jurnal berhasil dipulihkan.');
                  }
                }
              }),
            ),
          ],
        ),
      ),
    ]);
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.p, {this.radius = 20, super.key});
  final Profile p;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: context.blue.withValues(alpha: .13),
    foregroundImage: p.photo == null ? null : FileImage(File(p.photo!)),
    onForegroundImageError: p.photo == null ? null : (_, error) {},
    child: Text(
      p.name.characters.first.toUpperCase(),
      style: TextStyle(
        color: context.blue,
        fontSize: radius * .85,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
