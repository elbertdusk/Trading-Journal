import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';

import 'profile.dart';
import 'statistics.dart';
import 'trade_form.dart';
import 'trades.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LiquidGlassWidgets.initialize();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  runApp(
    LiquidGlassWidgets.wrap(
      theme: const GlassThemeData.ios27(),
      adaptiveQuality: true,
      brightnessResolver: Theme.maybeBrightnessOf,
      child: const Bootstrap(),
    ),
  );
}

class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<JournalStore> opening = JournalStore.open();
  @override
  Widget build(BuildContext c) => FutureBuilder(
    future: opening,
    builder: (context, result) {
      if (result.hasData) {
        return ProviderScope(
          overrides: [
            journalProvider.overrideWith((ref) => result.requireData),
          ],
          child: const JournalApp(),
        );
      }
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          body: Sky(
            child: Center(
              child: result.hasError
                  ? Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('Jurnal belum bisa dibuka.'),
                        TextButton(
                          onPressed: () =>
                              setState(() => opening = JournalStore.open()),
                          child: const Text('Coba lagi'),
                        ),
                      ],
                    )
                  : const Orb(),
            ),
          ),
        ),
      );
    },
  );
}

class JournalApp extends StatelessWidget {
  const JournalApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'Jurnal Trading',
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID')],
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: blue,
        primary: blue,
        onSurface: ink,
        surface: Colors.white,
      ),
      dividerColor: pale,
      dividerTheme: const DividerThemeData(color: pale),
      textTheme: Typography.blackMountainView.apply(
        bodyColor: ink,
        displayColor: ink,
      ),
    ),
    home: const Gate(),
  );
}

class Gate extends ConsumerWidget {
  const Gate({super.key});
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final ready = ref.watch(
      journalProvider.select((s) => s.data.profile != null),
    );
    return AnimatedSwitcher(
      duration: motion(c),
      reverseDuration: leave,
      child: ready ? const Shell() : const Setup(),
    );
  }
}

class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> with WidgetsBindingObserver {
  int index = 0;
  late Timer rollover;
  DateTime? lastDay;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    lastDay = day(ref.read(journalProvider).user.now);
    rollover = Timer.periodic(const Duration(seconds: 20), (_) => checkDay());
  }

  void checkDay() {
    final today = day(ref.read(journalProvider).user.now);
    if (today != lastDay) {
      setState(() => lastDay = today);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkDay();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    rollover.cancel();
    super.dispose();
  }

  void tab(int i) => setState(() => index = i);
  @override
  Widget build(BuildContext c) {
    final store = ref.watch(journalProvider);
    final simple = reduced(c);
    final pages = [
      Home(tab),
      const History(),
      const Statistics(),
      const ProfilePage(),
    ];
    return Material(
      type: MaterialType.transparency,
      child: GlassScaffold(
        contentAwareBrightness: true,
        backgroundColor: paper,
        edgeFade: false,
        resizeToAvoidBottomInset: true,
        body: AnimatedSwitcher(
          duration: motion(c),
          reverseDuration: leave,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.expand,
            children: [
              for (final old in previous)
                HeroMode(enabled: false, child: IgnorePointer(child: old)),
              ?current,
            ],
          ),
          child: pages[index],
        ),
        bottomBar: MediaQuery.viewInsetsOf(c).bottom > 0
            ? const SizedBox.shrink()
            : SafeArea(
                top: false,
                minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: GlassTabBar.bottom(
                        tabs: const [
                          GlassTab(
                            icon: Icon(CupertinoIcons.house),
                            activeIcon: Icon(CupertinoIcons.house_fill),
                            label: 'Home',
                          ),
                          GlassTab(
                            icon: Icon(CupertinoIcons.clock),
                            label: 'Riwayat',
                          ),
                          GlassTab(
                            icon: Icon(CupertinoIcons.chart_bar),
                            label: 'Statistik',
                          ),
                          GlassTab(
                            icon: Icon(CupertinoIcons.person),
                            label: 'Profil',
                          ),
                        ],
                        selectedIndex: index,
                        onTabSelected: tab,
                        adaptiveBrightness: true,
                        verticalPadding: 0,
                        horizontalPadding: 0,
                        iconSize: 21,
                        labelFontSize: 10,
                        selectedLabelStyle: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 10,
                        ),
                        selectedIconColor: blue,
                        selectedLabelColor: blue,
                        unselectedIconColor: ink,
                        unselectedLabelColor: ink,
                        quality: simple ? GlassQuality.minimal : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    GlassMorphTrigger(
                      builder: (context, anchor) => DecoratedBox(
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              Color(0xff659fff),
                              Color(0xff135aec),
                              Color(0xff082a93),
                            ],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Color(0x44205be0),
                              offset: Offset(0, 6),
                              blurRadius: 16,
                            ),
                          ],
                        ),
                        child: GlassButton(
                          icon: const Icon(
                            CupertinoIcons.plus,
                            size: 28,
                            color: Colors.white,
                          ),
                          label: 'Tambah trade',
                          width: 60,
                          height: 60,
                          onTap: () => newTrade(context, store, anchor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class Home extends ConsumerWidget {
  const Home(this.tab, {super.key});
  final ValueChanged<int> tab;
  @override
  Widget build(BuildContext c, WidgetRef ref) {
    final store = ref.watch(journalProvider);
    final p = store.user, now = p.now;
    final journal = store.data,
        today = journal.entries(now),
        stats = Stats.period(journal, now, 0);
    final open = journal.trades.where((t) => t.open).toList();
    final finished = today.where((t) => !t.open).toList();
    final week = journal.review(now) != null;
    final over = today.length >= p.limit;
    final pnl = stats.totals;
    return Sky(
      child: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 148),
          children: [
            Row(
              children: [
                const Brand(),
                const SizedBox(width: 9),
                Press(
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 8,
                      horizontal: 12,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          p.strict
                              ? CupertinoIcons.shield_fill
                              : CupertinoIcons.shield,
                          size: 15,
                          color: blue,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          p.strict ? 'Strict Mode' : 'Mode bebas',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onTap: () => pushPage(c, Setup(original: p, start: 8)),
                ),
                const Spacer(),
                GlassButton(
                  label: 'Review mingguan',
                  icon: Icon(
                    week
                        ? CupertinoIcons.check_mark_circled
                        : CupertinoIcons.calendar,
                    color: ink,
                    size: 21,
                  ),
                  onTap: () => pushPage(c, WeeklyReview(now)),
                ),
                const SizedBox(width: 10),
                Press(Avatar(p), label: 'Buka profil', onTap: () => tab(3)),
              ],
            ),
            if (now.weekday == DateTime.sunday) ...[gap, ReviewLink(now)],
            const SizedBox(height: 34),
            Text(
              'Halo, ${p.name.split(" ").first}',
              style: titleStyle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const Text('Ringkasan hari ini', style: titleStyle),
            const SizedBox(height: 25),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Roller(
                    '${two(today.length)} / ${two(p.limit)}',
                    style: titleStyle.copyWith(
                      fontSize: 36,
                      fontWeight: FontWeight.w600,
                      color: over ? red : ink,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                const Text('Trade\nharian', style: hint),
                const Spacer(),
                Text(
                  '${weekdays[now.weekday - 1]}\n${now.day} ${months[now.month - 1].substring(0, 3)} · ${p.zone}',
                  textAlign: TextAlign.right,
                  style: hint,
                ),
              ],
            ),
            const SizedBox(height: 26),
            CardBox(
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Net PnL', style: hint),
                            small,
                            if (pnl.isEmpty)
                              const Roller('—', style: titleStyle)
                            else
                              for (final e in pnl.entries)
                                Roller(
                                  '${format(e.value, sign: true)} ${e.key}',
                                  style: titleStyle.copyWith(
                                    fontSize: 28,
                                    color: e.value < 0 ? red : ink,
                                  ),
                                ),
                            small,
                            Roller(
                              '${stats.closed.length} trade ditutup',
                              style: hint,
                            ),
                          ],
                        ),
                      ),
                      const Orb(size: 102),
                    ],
                  ),
                  const Divider(height: 32),
                  Press(
                    Row(
                      children: [
                        const Expanded(
                          child: Text(
                            'Lihat statistik',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const Icon(CupertinoIcons.arrow_right, size: 20),
                      ],
                    ),
                    onTap: () => tab(2),
                  ),
                ],
              ),
            ),
            gap,
            Row(
              children: [
                Expanded(
                  child: metric(
                    'Win rate',
                    rateOf(stats),
                    CupertinoIcons.scope,
                    const Color(0xfffff5e3),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: metric(
                    'Net R',
                    '${format(stats.netR, sign: true)}R',
                    CupertinoIcons.chart_bar,
                    const Color(0xffeaf1ff),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 26),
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
            TradeList(open),
            if (open.isEmpty)
              const CardBox(
                Text(
                  'Belum ada posisi aktif. Ketuk + untuk mencatat trade.',
                  style: hint,
                ),
              ),
            if (finished.isNotEmpty) ...[
              gap,
              const Text('Trade hari ini', style: heading),
              gap,
              TradeList(finished),
            ],
          ],
        ),
      ),
    );
  }

  Widget metric(String name, String value, IconData icon, Color color) =>
      CardBox(
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text(name, style: hint)),
                Icon(icon, size: 17, color: muted),
              ],
            ),
            gap,
            Roller(value, style: titleStyle.copyWith(fontSize: 26)),
          ],
        ),
        color: color,
        padding: 16,
      );
}
