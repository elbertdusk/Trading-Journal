import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter/widgets.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'database.dart';
import 'domain.dart';

final journalProvider = ChangeNotifierProvider<JournalStore>(
  (ref) => throw StateError('Jurnal belum dibuka'),
);

class JournalStore extends ChangeNotifier {
  JournalStore(this.db, this.directory, this.data);
  final JournalDb db;
  final Directory directory;
  Journal data;
  Profile get user => data.profile!;
  final reminders = Reminders();

  // These preferences belong to the device, independent of journal imports.
  late final _prefs = SharedPreferencesAsync();
  ThemeMode themeMode = ThemeMode.system;
  bool privateHome = false;

  Future<void> loadPreferences() async {
    final name = await _prefs.getString('appearance');
    themeMode =
        ThemeMode.values.where((v) => v.name == name).firstOrNull ??
        ThemeMode.system;
    privateHome = await _prefs.getBool('private_home') ?? false;
  }

  Future<void> setTheme(ThemeMode value) async {
    if (themeMode == value) return;
    await _prefs.setString('appearance', value.name);
    themeMode = value;
    notifyListeners();
  }

  Future<void> togglePrivacy() async {
    final value = !privateHome;
    await _prefs.setBool('private_home', value);
    privateHome = value;
    notifyListeners();
  }

  static Future<JournalStore> open() async {
    final directory = await getApplicationDocumentsDirectory();
    final db = JournalDb.local(directory);
    try {
      final store = JournalStore(db, directory, await db.load());
      await store.loadPreferences();
      await store.syncFlag();
      return store;
    } catch (_) {
      await db.close();
      rethrow;
    }
  }

  Future<void> syncFlag() async {
    const key = 'has_completed_onboarding';
    final prefs = _prefs;
    final complete = data.profile != null;
    if (await prefs.getBool(key) != complete) {
      await prefs.setBool(key, complete);
    }
  }

  Future<void> reload() async {
    data = await db.load();
    notifyListeners();
  }

  Future<void> save(Profile p) async {
    final old = data.profile;
    if (p.reminder || (old?.reminder ?? false)) {
      await reminders.set(p, request: p.reminder && old?.reminder != true);
    }
    await db.saveProfile(p);
    await reload();
    await syncFlag();
  }

  Future<String?> pickPhoto(ImageSource source, {bool profile = false}) async {
    final cap = profile ? 1024 : 1280;
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: cap.toDouble(),
      maxHeight: cap.toDouble(),
      imageQuality: 90,
      requestFullMetadata: false,
    );
    if (file == null) {
      return null;
    }
    final bytes = await compute(_compress, (await file.readAsBytes(), cap));
    final dest = File(
      path.join(
        directory.path,
        'foto_${DateTime.now().microsecondsSinceEpoch}.jpg',
      ),
    );
    await dest.writeAsBytes(bytes, flush: true);
    return dest.path;
  }

  Future<void> share(bool backup, Rect origin) async {
    final text = backup ? await db.backup() : csv(data);
    if (text.isEmpty) {
      throw const FormatException('Belum ada trade untuk diekspor.');
    }
    final output = File(
      path.join(
        (await getTemporaryDirectory()).path,
        'jurnal-${DateTime.now().millisecondsSinceEpoch}.${backup ? "json" : "csv"}',
      ),
    );
    await output.writeAsString(text, encoding: utf8, flush: true);
    await SharePlus.instance.share(
      ShareParams(files: [XFile(output.path)], sharePositionOrigin: origin),
    );
  }

  Future<String?> pickBackup() async {
    final selected = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (selected.isEmpty) {
      return null;
    }
    return File(selected.single.path!).readAsString();
  }

  Future<void> restore(String text) async {
    await db.restore(text, directory);
    await reload();
    await syncFlag();
    try {
      await reminders.set(user, request: user.reminder);
    } catch (_) {
      await db.saveProfile(user.copy()..reminder = false);
      await reload();
      throw const FormatException(
        'Data dipulihkan. Aktifkan lagi pengingat di Profil.',
      );
    }
  }
}

Uint8List _compress((Uint8List, int) input) {
  final image = img.decodeImage(input.$1);
  if (image == null) {
    throw const FormatException('Foto tidak bisa dibaca. Pilih JPEG atau PNG.');
  }
  var rotated = img.bakeOrientation(image);
  final cap = input.$2;
  if (rotated.width > cap || rotated.height > cap) {
    rotated = rotated.width >= rotated.height
        ? img.copyResize(rotated, width: cap)
        : img.copyResize(rotated, height: cap);
  }
  return img.encodeJpg(rotated, quality: 82);
}

class Reminders {
  final plugin = FlutterLocalNotificationsPlugin();
  bool initialized = false;

  Future<void> set(Profile p, {required bool request}) async {
    if (!initialized) {
      tzdata.initializeTimeZones();
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_reminder'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      initialized = true;
    }
    if (!p.reminder) {
      await plugin.cancel(id: 7);
      return;
    }
    if (request) {
      final granted = Platform.isAndroid
          ? await plugin
                .resolvePlatformSpecificImplementation<
                  AndroidFlutterLocalNotificationsPlugin
                >()
                ?.requestNotificationsPermission()
          : await plugin
                .resolvePlatformSpecificImplementation<
                  IOSFlutterLocalNotificationsPlugin
                >()
                ?.requestPermissions(alert: true, sound: true);
      if (granted != true) {
        throw const FormatException(
          'Aktifkan izin notifikasi Paperclip di pengaturan perangkat.',
        );
      }
    }
    final zone = tz.getLocation(
      p.wib
          ? 'Asia/Jakarta'
          : (await FlutterTimezone.getLocalTimezone()).identifier,
    );
    final now = tz.TZDateTime.now(zone);
    tz.TZDateTime sunday(int days) => tz.TZDateTime(
      zone,
      now.year,
      now.month,
      now.day + days,
      p.reminderTime ~/ 60,
      p.reminderTime % 60,
    );
    var next = sunday(7 - now.weekday);
    if (!next.isAfter(now)) {
      next = sunday(14 - now.weekday);
    }
    await plugin.zonedSchedule(
      id: 7,
      title: 'Waktunya review mingguan',
      body: 'Lihat hasil minggu ini dan tulis refleksimu.',
      scheduledDate: next,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'weekly_review',
          'Review mingguan',
          channelDescription: 'Pengingat setiap hari Minggu',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }
}
