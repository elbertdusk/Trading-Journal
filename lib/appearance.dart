// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;

// Flutter resolves these system families to the text and display faces on iOS.
bool get apple =>
    defaultTargetPlatform == TargetPlatform.iOS ||
    defaultTargetPlatform == TargetPlatform.macOS;
String get appFont => apple ? 'CupertinoSystemText' : 'Inter';
String get displayFont => apple ? 'CupertinoSystemDisplay' : 'Inter';

const actionBlue = Color(0xff0068e8);
const danger = Color(0xffcb3038);

extension Palette on BuildContext {
  ColorScheme get tones => Theme.of(this).colorScheme;
  bool get dark => tones.brightness == Brightness.dark;
  Color get ink => tones.onSurface;
  Color get muted => tones.onSurfaceVariant;
  Color get blue => tones.primary;
  Color get red => tones.error;
  Color get green => tones.tertiary;
  Color get pale => tones.surfaceContainer;
  Color get paper => Theme.of(this).scaffoldBackgroundColor;
  Color get card => tones.surface;
  TextStyle get hint => TextStyle(color: muted, fontSize: 14, height: 1.38);
}

ThemeData journalTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final tones = ColorScheme.fromSeed(
    brightness: brightness,
    seedColor: actionBlue,
    primary: dark ? const Color(0xff72baff) : const Color(0xff0061d5),
    onPrimary: dark ? const Color(0xff001b36) : Colors.white,
    surface: dark ? const Color(0xff1c1c20) : Colors.white,
    onSurface: dark ? const Color(0xfff8f9ff) : const Color(0xff13141b),
    onSurfaceVariant: dark ? const Color(0xffb3b5c1) : const Color(0xff5e626f),
    surfaceContainer: dark ? const Color(0xff2d2d33) : const Color(0xfff0f1f6),
    tertiary: dark ? const Color(0xff54dfa1) : const Color(0xff00754c),
    error: dark ? const Color(0xffff7972) : const Color(0xffbd2d37),
    outlineVariant: dark ? const Color(0xff3c3c43) : const Color(0xffe2e3ea),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: tones,
    fontFamily: appFont,
    scaffoldBackgroundColor: dark
        ? const Color(0xff08090d)
        : const Color(0xfff3f4f9),
    iconTheme: IconThemeData(color: tones.onSurface),
    dividerColor: tones.outlineVariant,
    dividerTheme: DividerThemeData(color: tones.outlineVariant, thickness: .6),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: actionBlue,
        foregroundColor: Colors.white,
        minimumSize: const Size(44, 48),
        textStyle: TextStyle(
          fontFamily: appFont,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: TextStyle(
          fontFamily: appFont,
          fontWeight: FontWeight.w500,
          fontSize: 15,
        ),
      ),
    ),
  );
}
