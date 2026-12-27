import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'
    show LicenseRegistry, LicenseEntryWithLineBreaks;

import 'home.dart';
import 'paperclip.dart';
import 'profile.dart';
import 'statistics.dart';
import 'trade_form.dart';
import 'trades.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Inter',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  await LiquidGlassWidgets.initialize();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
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
  const Bootstrap({super.key, this.open = JournalStore.open});
  final Future<JournalStore> Function() open;

  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<JournalStore> opening = widget.open();

  @override
  Widget build(BuildContext context) => FutureBuilder<JournalStore>(
    future: opening,
    builder: (context, result) => PaperclipLaunch(
      ready: result.hasData,
      failed: result.hasError && result.connectionState == ConnectionState.done,
      retry: () => setState(() {
        opening = widget.open();
      }),
      child: result.hasData
          ? ProviderScope(
              overrides: [
                journalProvider.overrideWith((ref) => result.requireData),
              ],
              child: const JournalApp(),
            )
          : const SizedBox.shrink(),
    ),
  );
}

class JournalApp extends ConsumerWidget {
  const JournalApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: paperclipName,
    locale: const Locale('id', 'ID'),
    supportedLocales: const [Locale('id', 'ID')],
    // ignore: deprecated_member_use
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: journalTheme(Brightness.light),
    darkTheme: journalTheme(Brightness.dark),
    themeMode: ref.watch(journalProvider.select((store) => store.themeMode)),
    themeAnimationDuration: reduced(context)
        ? Duration.zero
        : const Duration(milliseconds: 220),
    builder: (c, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: (c.dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
          .copyWith(
            systemNavigationBarColor: Colors.transparent,
            statusBarColor: Colors.transparent,
          ),
      child: child!,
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
  DateTime? lastMinute;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    lastMinute = ref
        .read(journalProvider)
        .user
        .now
        .copyWith(second: 0, millisecond: 0, microsecond: 0);
    rollover = Timer.periodic(const Duration(seconds: 20), (_) => checkTime());
  }

  void checkTime() {
    final today = ref
        .read(journalProvider)
        .user
        .now
        .copyWith(second: 0, millisecond: 0, microsecond: 0);
    if (today != lastMinute) {
      setState(() => lastMinute = today);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      checkTime();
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
        contentAwareBrightness: false,
        backgroundColor: c.paper,
        edgeFade: true,
        bottomBarHeight: 76,
        bottomEdgeFadeExtent: 24,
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
                            activeIcon: Icon(CupertinoIcons.clock_fill),
                            label: 'Riwayat',
                          ),
                          GlassTab(
                            icon: Icon(CupertinoIcons.chart_bar),
                            activeIcon: Icon(CupertinoIcons.chart_bar_fill),
                            label: 'Statistik',
                          ),
                          GlassTab(
                            icon: Icon(CupertinoIcons.person),
                            activeIcon: Icon(CupertinoIcons.person_fill),
                            label: 'Profil',
                          ),
                        ],
                        selectedIndex: index,
                        onTabSelected: tab,
                        adaptiveBrightness: false,
                        verticalPadding: 0,
                        horizontalPadding: 0,
                        iconSize: 23,
                        labelFontSize: 11,
                        selectedLabelStyle: TextStyle(
                          fontFamily: appFont,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                        unselectedLabelStyle: TextStyle(
                          fontFamily: appFont,
                          fontSize: 11,
                        ),
                        selectedIconColor: c.blue,
                        selectedLabelColor: c.blue,
                        unselectedIconColor: c.ink,
                        unselectedLabelColor: c.ink,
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
