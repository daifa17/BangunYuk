// ═══════════════════════════════════════════════════════════════
// Alarm Service — BangunYuk
// PERAN : System & Logic Developer (Anggota 3) - Flow 2
// FUNGSI: Engine alarm native (package:alarm), penjadwalan
//         background/lockscreen, pengunci volume 100%, snooze,
//         dan navigasi otomatis ke RingingScreen.
// ═══════════════════════════════════════════════════════════════

import 'dart:async';
import 'dart:io' show Platform;

import 'package:alarm/alarm.dart' as native_alarm;
import 'package:alarm/utils/alarm_set.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/alarm.dart';
import '../screen/ringing_screen.dart';
import 'storage_service.dart';

class AlarmService {
  AlarmService._();

  static const MethodChannel _launchChannel =
      MethodChannel('com.bangunyuk/alarm_launch');

  static GlobalKey<NavigatorState>? _navigatorKey;
  static StreamSubscription<AlarmSet>? _ringSubscription;
  static bool _initialized = false;
  static int? _currentlyPresentedAlarmId;
  static int? _pendingAlarmIdToPresent;

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  static bool get hasRingingAlarm {
    if (!isSupportedPlatform) return false;
    try {
      return native_alarm.Alarm.ringing.value.alarms.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  static bool isAlarmRinging(int alarmId) {
    if (!isSupportedPlatform) return false;
    try {
      final safeId = _normalizeId(alarmId);
      return native_alarm.Alarm.ringing.value.alarms
          .any((a) => a.id == safeId);
    } catch (_) {
      return false;
    }
  }

  /// Inisialisasi engine alarm native & pasang listener layar berdering.
  static Future<void> initialize({
    GlobalKey<NavigatorState>? navigatorKey,
  }) async {
    if (navigatorKey != null) {
      _navigatorKey = navigatorKey;
    }
    if (!isSupportedPlatform || _initialized) return;

    try {
      await native_alarm.Alarm.init();
      _initialized = true;

      _launchChannel.setMethodCallHandler((call) async {
        if (call.method == 'onAlarmLaunch' && call.arguments is int) {
          await _presentRingingScreenById(call.arguments as int);
        }
      });

      _ringSubscription = native_alarm.Alarm.ringing.listen((alarmSet) async {
        if (alarmSet.alarms.isEmpty) {
          _currentlyPresentedAlarmId = null;
          _pendingAlarmIdToPresent = null;
          await _setKeepScreenOn(false);
          return;
        }
        final firstRinging = alarmSet.alarms.first;
        await _presentRingingScreenById(firstRinging.id);
      });

      // Sinkronkan alarm aktif di StorageService dengan AlarmManager native.
      final savedAlarms = await StorageService.loadAlarms();
      await syncAllAlarms(savedAlarms);

      await checkAndPresentRingingScreen();
    } catch (e) {
      debugPrint('AlarmService.initialize skipped/error: $e');
    }
  }

  /// Dipanggil setelah frame pertama & saat aplikasi kembali ke foreground
  /// untuk memastikan layar tantangan langsung muncul jika ada alarm berbunyi.
  static Future<void> checkAndPresentRingingScreen() async {
    if (!isSupportedPlatform) return;
    try {
      if (_pendingAlarmIdToPresent != null) {
        await _presentRingingScreenById(_pendingAlarmIdToPresent!);
        return;
      }

      final pendingId =
          await _launchChannel.invokeMethod<int>('consumePendingAlarmId');
      if (pendingId != null) {
        await _presentRingingScreenById(pendingId);
        return;
      }

      final currentlyRinging = native_alarm.Alarm.ringing.value.alarms;
      if (currentlyRinging.isNotEmpty) {
        await _presentRingingScreenById(currentlyRinging.first.id);
        return;
      }

      final scheduled = await native_alarm.Alarm.getAlarms();
      for (final item in scheduled) {
        if (await native_alarm.Alarm.isRinging(item.id)) {
          await _presentRingingScreenById(item.id);
          return;
        }
      }
    } catch (e) {
      debugPrint('AlarmService.checkAndPresentRingingScreen error: $e');
    }
  }

  /// Menjadwalkan atau memperbarui alarm di sistem native Android/iOS.
  static Future<void> scheduleAlarm(
    Alarm alarm, {
    DateTime? overrideDateTime,
  }) async {
    if (!isSupportedPlatform) return;

    final safeId = _normalizeId(alarm.id);
    if (!alarm.isActive && overrideDateTime == null) {
      await cancelAlarm(safeId);
      return;
    }

    final triggerTime = overrideDateTime ??
        StorageService.calculateNextTriggerTime(alarm, DateTime.now());
    final userSettings = await StorageService.loadSettings();
    final enforcedVolume = userSettings.volume.clamp(0.1, 1.0);
    final resolvedTone =
        alarm.tone.isNotEmpty ? alarm.tone : userSettings.tone;
    final audioPath = resolveAssetAudioPath(resolvedTone);

    final settings = native_alarm.AlarmSettings(
      id: safeId,
      dateTime: triggerTime,
      assetAudioPath: audioPath,
      loopAudio: true,
      vibrate: true,
      warningNotificationOnKill: Platform.isIOS,
      androidFullScreenIntent: true,
      androidStopAlarmOnTermination: false,
      androidAlarmClock: true,
      // Volume Lock: paksa sesuai volume Pengaturan dan kembalikan otomatis jika diturunkan.
      volumeSettings: native_alarm.VolumeSettings.fixed(
        volume: enforcedVolume,
        volumeEnforced: true,
        showSystemUI: false,
      ),
      notificationSettings: native_alarm.NotificationSettings(
        title: 'BangunYuk · ${alarm.formattedTime}',
        body: '${alarm.label} — Selesaikan misi untuk mematikan alarm',
        // Tidak ada stopButton & tidak bisa di-swipe dismiss agar anti-cheat.
        androidStopAlarmOnDismiss: false,
      ),
    );

    try {
      await native_alarm.Alarm.set(alarmSettings: settings);
    } catch (e) {
      debugPrint('AlarmService.scheduleAlarm error: $e');
    }
  }

  /// Membatalkan alarm terjadwal dari sistem native.
  static Future<void> cancelAlarm(int alarmId) async {
    if (!isSupportedPlatform) return;
    try {
      await native_alarm.Alarm.stop(_normalizeId(alarmId));
    } catch (e) {
      debugPrint('AlarmService.cancelAlarm error: $e');
    }
  }

  /// Menghentikan bunyi alarm setelah misi selesai, lalu jadwalkan ulang jika berulang.
  static Future<void> stopAlarmAndRescheduleIfNeeded(Alarm? alarm) async {
    _currentlyPresentedAlarmId = null;
    _pendingAlarmIdToPresent = null;
    if (!isSupportedPlatform) return;

    await _setKeepScreenOn(false);
    try {
      if (alarm != null) {
        final safeId = _normalizeId(alarm.id);
        await native_alarm.Alarm.stop(safeId);
        if (alarm.repeatDays.isNotEmpty && alarm.isActive) {
          await scheduleAlarm(alarm);
        } else if (alarm.repeatDays.isEmpty && alarm.isActive) {
          await StorageService.toggleAlarm(alarm.id, false);
        }
      } else {
        await native_alarm.Alarm.stopAll();
      }
    } catch (e) {
      debugPrint('AlarmService.stopAlarmAndRescheduleIfNeeded error: $e');
    }
  }

  /// Menunda alarm (Snooze) selama durasi tertentu (default 5 menit).
  static Future<void> snoozeAlarm(
    Alarm? alarm, {
    Duration duration = const Duration(minutes: 5),
  }) async {
    _currentlyPresentedAlarmId = null;
    if (!isSupportedPlatform || alarm == null) return;

    try {
      final safeId = _normalizeId(alarm.id);
      await native_alarm.Alarm.stop(safeId);
      final snoozeTime = DateTime.now().add(duration);
      await scheduleAlarm(
        alarm.copyWith(isActive: true),
        overrideDateTime: snoozeTime,
      );
    } catch (e) {
      debugPrint('AlarmService.snoozeAlarm error: $e');
    }
  }

  /// Memastikan semua alarm aktif di StorageService sinkron dengan AlarmManager.
  static Future<void> syncAllAlarms(List<Alarm> alarms) async {
    if (!isSupportedPlatform) return;
    try {
      final scheduledNative = await native_alarm.Alarm.getAlarms();
      final activeIds = alarms
          .where((a) => a.isActive)
          .map((a) => _normalizeId(a.id))
          .toSet();

      for (final nativeItem in scheduledNative) {
        if (!activeIds.contains(nativeItem.id)) {
          await native_alarm.Alarm.stop(nativeItem.id);
        }
      }

      for (final alarm in alarms) {
        if (alarm.isActive) {
          final safeId = _normalizeId(alarm.id);
          final alreadyScheduled = scheduledNative.any((n) => n.id == safeId);
          if (!alreadyScheduled) {
            await scheduleAlarm(alarm);
          }
        }
      }
    } catch (e) {
      debugPrint('AlarmService.syncAllAlarms error: $e');
    }
  }

  static Future<void> _presentRingingScreenById(int alarmId) async {
    final safeId = _normalizeId(alarmId);
    if (_currentlyPresentedAlarmId == safeId) return;

    final navigator = _navigatorKey?.currentState;
    if (navigator == null) {
      _pendingAlarmIdToPresent = safeId;
      return;
    }

    // Tandai langsung sebelum await agar tidak terjadi push ganda saat startup/resume.
    _currentlyPresentedAlarmId = safeId;
    _pendingAlarmIdToPresent = null;
    try {
      final alarms = await StorageService.loadAlarms();
      Alarm? matched;
      for (final item in alarms) {
        if (_normalizeId(item.id) == safeId) {
          matched = item;
          break;
        }
      }

      await _setKeepScreenOn(true);
      navigator.push(
        MaterialPageRoute(
          builder: (_) => RingingScreen(alarm: matched),
        ),
      );
    } catch (_) {
      _currentlyPresentedAlarmId = null;
    }
  }

  static Future<void> _setKeepScreenOn(bool enabled) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _launchChannel.invokeMethod('setKeepScreenOn', {
        'enabled': enabled,
      });
    } catch (_) {}
  }

  static String? resolveAssetAudioPath(String tone) {
    switch (tone.trim().toLowerCase()) {
      case 'pagi ceria':
        return 'assets/audio/pagi_ceria.wav';
      case 'mentari lembut':
        return 'assets/audio/mentari_lembut.wav';
      case 'kicau burung':
        return 'assets/audio/kicau_burung.wav';
      case 'nada sistem perangkat':
        return null;
      default:
        return 'assets/audio/pagi_ceria.wav';
    }
  }

  /// Membuka halaman Info Aplikasi di Setelan Android untuk mengatur izin.
  static Future<void> openAppSettings() async {
    if (!isSupportedPlatform) return;
    try {
      await _launchChannel.invokeMethod('openAppSettings');
    } catch (e) {
      debugPrint('AlarmService.openAppSettings error: $e');
    }
  }

  /// Memeriksa kesiapan izin alarm layar terkunci (notifikasi, exact alarm, full-screen, baterai).
  static Future<Map<String, bool>> checkAlarmReadiness() async {
    if (kIsWeb || !Platform.isAndroid) {
      return const {
        'notifications': true,
        'exactAlarm': true,
        'fullScreenIntent': true,
        'batteryUnrestricted': true,
      };
    }
    try {
      final raw = await _launchChannel
          .invokeMapMethod<String, bool>('checkAlarmReadiness');
      return raw ?? const {};
    } catch (_) {
      return const {};
    }
  }

  /// Membuka langsung halaman izin layar terkunci / notifikasi penuh / Info Aplikasi di Android.
  static Future<void> openLockScreenAlarmSettings() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _launchChannel.invokeMethod('openLockScreenAlarmSettings');
    } catch (e) {
      debugPrint('AlarmService.openLockScreenAlarmSettings error: $e');
    }
  }

  /// Membuka dialog sistem Android untuk menyimpan file cadangan `.json`.
  static Future<String?> exportBackupFilePicker({
    required String fileName,
    required String content,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _launchChannel.invokeMethod<String>('exportBackupFile', {
        'fileName': fileName,
        'content': content,
      });
    } catch (e) {
      debugPrint('AlarmService.exportBackupFilePicker error: $e');
      return null;
    }
  }

  /// Membuka pemilih file Android untuk membaca file cadangan `.json`.
  static Future<String?> importBackupFilePicker() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _launchChannel.invokeMethod<String>('importBackupFile');
    } catch (e) {
      debugPrint('AlarmService.importBackupFilePicker error: $e');
      return null;
    }
  }

  /// Memutar preview singkat nada alarm saat dipilih pengguna.
  static Future<void> previewTone(String tone, {double volume = 0.8}) async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _launchChannel.invokeMethod('previewTone', {
        'assetPath': resolveAssetAudioPath(tone),
        'volume': volume.clamp(0.1, 1.0),
      });
    } catch (e) {
      debugPrint('AlarmService.previewTone error: $e');
    }
  }

  /// Menghentikan preview nada alarm jika masih berputar.
  static Future<void> stopTonePreview() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _launchChannel.invokeMethod('stopTonePreview');
    } catch (_) {}
  }

  static int _normalizeId(int id) => id <= 0 ? 1 : id;

  static Future<void> dispose() async {
    await _ringSubscription?.cancel();
    _ringSubscription = null;
    _initialized = false;
  }
}
