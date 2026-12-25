// ═══════════════════════════════════════════════════════════════
// Storage Service — BangunYuk
// PERAN : System & Logic Developer (Anggota 3) - Flow 1
// ═══════════════════════════════════════════════════════════════

import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/alarm.dart';
import '../models/wake_history.dart';
import 'alarm_service.dart';

class NextAlarmInfo {
  final Alarm alarm;
  final Duration remaining;
  final String relativeTimeText; // contoh: "Besok · 8 jam 15 menit lagi"

  NextAlarmInfo({
    required this.alarm,
    required this.remaining,
    required this.relativeTimeText,
  });
}

class StorageService {
  /// Notifier versi daftar alarm agar layar Beranda otomatis sinkron saat status alarm berubah.
  static final ValueNotifier<int> alarmsVersion = ValueNotifier<int>(0);

  static const String _alarmStorageKey = 'bangunyuk_alarms_v1';
  static const String _historyStorageKey = 'bangunyuk_wake_history_v1';
  static const String _settingsStorageKey = 'bangunyuk_user_settings_v1';
  static const String _profileStorageKey = 'bangunyuk_user_profile_v1';

  /// 1. Mengambil semua alarm yang tersimpan dari SharedPreferences.
  /// Otomatis diurutkan berdasarkan jam dan menit (paling pagi di atas).
  static Future<List<Alarm>> loadAlarms() async {
    final prefs = await SharedPreferences.getInstance();
    final jsonString = prefs.getString(_alarmStorageKey);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> decoded = jsonDecode(jsonString);
      final alarms = decoded
          .map((item) => Alarm.fromJson(item as Map<String, dynamic>))
          .toList();

      // Urutkan dari jam paling awal
      alarms.sort((a, b) {
        final timeA = a.hour * 60 + a.minute;
        final timeB = b.hour * 60 + b.minute;
        return timeA.compareTo(timeB);
      });

      return alarms;
    } catch (e) {
      // Jika terjadi kegagalan parsing, kembalikan list kosong
      return [];
    }
  }

  /// 2. Menyimpan alarm baru atau memperbarui alarm yang sudah ada (berdasarkan ID).
  static Future<void> saveAlarm(Alarm alarm) async {
    final alarms = await loadAlarms();
    final index = alarms.indexWhere((a) => a.id == alarm.id);

    if (index >= 0) {
      alarms[index] = alarm; // Update mode
    } else {
      alarms.add(alarm); // Tambah baru
    }

    await _saveAll(alarms);
    alarmsVersion.value++;
    await AlarmService.scheduleAlarm(alarm);
  }

  /// 3. Mengubah status aktif/nonaktif alarm (toggle Switch di HomeScreen).
  static Future<void> toggleAlarm(int id, bool isActive) async {
    final alarms = await loadAlarms();
    final index = alarms.indexWhere((a) => a.id == id);
    if (index >= 0) {
      alarms[index] = alarms[index].copyWith(isActive: isActive);
      await _saveAll(alarms);
      alarmsVersion.value++;
      if (isActive) {
        await AlarmService.scheduleAlarm(alarms[index]);
      } else {
        await AlarmService.cancelAlarm(id);
      }
    }
  }

  /// 4. Menghapus alarm berdasarkan ID uniknya.
  static Future<void> deleteAlarm(int id) async {
    final alarms = await loadAlarms();
    alarms.removeWhere((a) => a.id == id);
    await _saveAll(alarms);
    alarmsVersion.value++;
    await AlarmService.cancelAlarm(id);
  }

  /// 5. Menghitung dan mencari alarm aktif berikutnya yang paling dekat dengan waktu saat ini.
  static NextAlarmInfo? getNextAlarm(List<Alarm> alarms) {
    final activeAlarms = alarms.where((a) => a.isActive).toList();
    if (activeAlarms.isEmpty) return null;

    final now = DateTime.now();
    Alarm? closestAlarm;
    DateTime? closestTime;
    Duration? minDiff;

    for (final alarm in activeAlarms) {
      final scheduled = calculateNextTriggerTime(alarm, now);
      final diff = scheduled.difference(now);

      if (minDiff == null || diff < minDiff) {
        minDiff = diff;
        closestTime = scheduled;
        closestAlarm = alarm;
      }
    }

    if (closestAlarm == null || closestTime == null || minDiff == null) {
      return null;
    }

    // Bangun teks deskripsi selisih waktu
    final hours = minDiff.inHours;
    final minutes = minDiff.inMinutes % 60;
    String timeDiffText = '';
    if (hours > 0) {
      timeDiffText = '$hours jam ${minutes > 0 ? '$minutes menit ' : ''}lagi';
    } else {
      timeDiffText = '${minutes.clamp(1, 60)} menit lagi';
    }

    String dayPrefix = 'Hari ini';
    if (closestTime.day != now.day) {
      final tomorrow = now.add(const Duration(days: 1));
      if (closestTime.day == tomorrow.day && closestTime.month == tomorrow.month) {
        dayPrefix = 'Besok';
      } else {
        const hariList = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
        dayPrefix = hariList[closestTime.weekday - 1];
      }
    }

    return NextAlarmInfo(
      alarm: closestAlarm,
      remaining: minDiff,
      relativeTimeText: '$dayPrefix · $timeDiffText',
    );
  }

  // ── Helper Publik: Hitung waktu berdering berikutnya untuk sebuah alarm ──
  static DateTime calculateNextTriggerTime(Alarm alarm, DateTime now) {
    if (alarm.repeatDays.isEmpty) {
      // Alarm sekali bunyi:
      var candidate = DateTime(now.year, now.month, now.day, alarm.hour, alarm.minute);
      if (candidate.isBefore(now) || candidate.isAtSameMomentAs(now)) {
        // Jika jamnya sudah lewat hari ini, jadwalkan besok
        candidate = candidate.add(const Duration(days: 1));
      }
      return candidate;
    }

    // Alarm berulang: cari hari terdekat yang ada di repeatDays (1 = Senin ... 7 = Minggu)
    for (int dayOffset = 0; dayOffset <= 7; dayOffset++) {
      final candidateDate = now.add(Duration(days: dayOffset));
      final candidateWeekday = candidateDate.weekday;

      if (alarm.repeatDays.contains(candidateWeekday)) {
        final candidate = DateTime(
          candidateDate.year,
          candidateDate.month,
          candidateDate.day,
          alarm.hour,
          alarm.minute,
        );
        if (candidate.isAfter(now)) {
          return candidate;
        }
      }
    }

    // Fallback default: besok pada jam yang sama
    return now.add(const Duration(days: 1));
  }

  // ── Helper Privat: Simpan daftar alarm ke SharedPreferences ──
  static Future<void> _saveAll(List<Alarm> alarms) async {
    final prefs = await SharedPreferences.getInstance();
    final jsonList = alarms.map((a) => a.toJson()).toList();
    await prefs.setString(_alarmStorageKey, jsonEncode(jsonList));
  }

  // ═══════════════════════════════════════════════════════════════
  // FLOW 3: Riwayat Bangun, Streak, Pengaturan, dan Profil
  // ═══════════════════════════════════════════════════════════════

  static Future<List<WakeHistoryRecord>> loadWakeHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_historyStorageKey);
    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      final records = decoded
          .map((e) => WakeHistoryRecord.fromJson(e as Map<String, dynamic>))
          .toList();
      records.sort((a, b) => a.completedAt.compareTo(b.completedAt));
      return records;
    } catch (_) {
      return [];
    }
  }

  static Future<void> saveWakeHistory(WakeHistoryRecord record) async {
    final history = await loadWakeHistory();
    history.add(record);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _historyStorageKey,
      jsonEncode(history.map((r) => r.toJson()).toList()),
    );
  }

  static int getCurrentStreak(List<WakeHistoryRecord> history) {
    final successDays = history
        .where((r) => r.onTime)
        .map((r) => DateTime(r.completedAt.year, r.completedAt.month, r.completedAt.day))
        .toSet();
    if (successDays.isEmpty) return 0;

    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    if (!successDays.contains(cursor)) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!successDays.contains(cursor)) return 0;
    }

    var streak = 0;
    while (successDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  static int getLongestStreak(List<WakeHistoryRecord> history) {
    final days = history
        .where((r) => r.onTime)
        .map((r) => DateTime(r.completedAt.year, r.completedAt.month, r.completedAt.day))
        .toSet()
        .toList()
      ..sort();
    if (days.isEmpty) return 0;

    var longest = 1;
    var current = 1;
    for (var i = 1; i < days.length; i++) {
      if (days[i].difference(days[i - 1]).inDays == 1) {
        current++;
        if (current > longest) longest = current;
      } else {
        current = 1;
      }
    }
    return longest;
  }

  static int getTotalSuccessDays(List<WakeHistoryRecord> history) {
    return history
        .where((r) => r.onTime)
        .map((r) => DateTime(r.completedAt.year, r.completedAt.month, r.completedAt.day))
        .toSet()
        .length;
  }

  static String getAverageWakeTimeText(List<WakeHistoryRecord> history) {
    if (history.isEmpty) return '--.--';
    final totalMinutes = history.fold<int>(
      0,
      (sum, r) => sum + (r.completedAt.hour * 60 + r.completedAt.minute),
    );
    final avg = (totalMinutes / history.length).round();
    final h = (avg ~/ 60).toString().padLeft(2, '0');
    final m = (avg % 60).toString().padLeft(2, '0');
    return '$h.$m';
  }

  static Future<UserSettings> loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_settingsStorageKey);
    if (raw == null || raw.isEmpty) return const UserSettings();
    try {
      return UserSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const UserSettings();
    }
  }

  static Future<void> saveSettings(UserSettings settings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_settingsStorageKey, jsonEncode(settings.toJson()));
  }

  static Future<UserProfile> loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileStorageKey);
    if (raw == null || raw.isEmpty) return const UserProfile();
    try {
      return UserProfile.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return const UserProfile();
    }
  }

  static Future<void> saveProfile(UserProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_profileStorageKey, jsonEncode(profile.toJson()));
    alarmsVersion.value++;
  }

  /// Mengekspor seluruh data lokal menjadi JSON string terformat.
  static Future<String> exportBackupJson() async {
    final alarms = await loadAlarms();
    final history = await loadWakeHistory();
    final settings = await loadSettings();
    final profile = await loadProfile();

    final payload = {
      'app': 'BangunYuk',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'profile': profile.toJson(),
      'settings': settings.toJson(),
      'alarms': alarms.map((a) => a.toJson()).toList(),
      'wakeHistory': history.map((h) => h.toJson()).toList(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  /// Menyimpan file cadangan `.json` ke folder Download (atau temp jika gagal).
  static Future<String?> exportBackupToFile() async {
    final jsonText = await exportBackupJson();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName = 'bangunyuk_backup_$stamp.json';

    final candidates = <Directory>[
      if (Platform.isAndroid) Directory('/storage/emulated/0/Download'),
      Directory.systemTemp,
    ];

    for (final dir in candidates) {
      try {
        if (await dir.exists()) {
          final file = File('${dir.path}${Platform.pathSeparator}$fileName');
          await file.writeAsString(jsonText);
          return file.path;
        }
      } catch (_) {
        // Lanjut ke fallback berikutnya.
      }
    }
    return null;
  }

  /// Memulihkan data dari JSON cadangan dan menyinkronkan alarm native.
  static Future<bool> importBackupJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();

      if (decoded['profile'] is Map<String, dynamic>) {
        final profile =
            UserProfile.fromJson(decoded['profile'] as Map<String, dynamic>);
        await prefs.setString(
            _profileStorageKey, jsonEncode(profile.toJson()));
      }

      if (decoded['settings'] is Map<String, dynamic>) {
        final settings =
            UserSettings.fromJson(decoded['settings'] as Map<String, dynamic>);
        await prefs.setString(
            _settingsStorageKey, jsonEncode(settings.toJson()));
      }

      if (decoded['alarms'] is List<dynamic>) {
        final alarms = (decoded['alarms'] as List<dynamic>)
            .map((e) => Alarm.fromJson(e as Map<String, dynamic>))
            .toList();
        await _saveAll(alarms);
        await AlarmService.syncAllAlarms(alarms);
      }

      if (decoded['wakeHistory'] is List<dynamic>) {
        final history = (decoded['wakeHistory'] as List<dynamic>)
            .map((e) => WakeHistoryRecord.fromJson(e as Map<String, dynamic>))
            .toList();
        await prefs.setString(
          _historyStorageKey,
          jsonEncode(history.map((r) => r.toJson()).toList()),
        );
      }

      return true;
    } catch (_) {
      return false;
    }
  }

  /// Menghapus seluruh data lokal & membatalkan semua alarm terjadwal.
  static Future<void> clearAllData() async {
    final alarms = await loadAlarms();
    for (final alarm in alarms) {
      await AlarmService.cancelAlarm(alarm.id);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_alarmStorageKey);
    await prefs.remove(_historyStorageKey);
    await prefs.remove(_settingsStorageKey);
    await prefs.remove(_profileStorageKey);
  }
}