// ═══════════════════════════════════════════════════════════════
// Model Data Riwayat Bangun, Pengaturan & Profil — BangunYuk
// PERAN : System & Logic Developer (Anggota 3) - Flow 3
// ═══════════════════════════════════════════════════════════════

class WakeHistoryRecord {
  final String id;
  final int alarmId;
  final DateTime completedAt;
  final int durationSeconds;
  final int completedChallenges;
  final bool onTime;

  const WakeHistoryRecord({
    required this.id,
    required this.alarmId,
    required this.completedAt,
    required this.durationSeconds,
    required this.completedChallenges,
    this.onTime = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'alarmId': alarmId,
        'completedAt': completedAt.toIso8601String(),
        'durationSeconds': durationSeconds,
        'completedChallenges': completedChallenges,
        'onTime': onTime,
      };

  factory WakeHistoryRecord.fromJson(Map<String, dynamic> json) {
    return WakeHistoryRecord(
      id: json['id']?.toString() ?? '',
      alarmId: (json['alarmId'] as num?)?.toInt() ?? 0,
      completedAt: DateTime.tryParse(json['completedAt']?.toString() ?? '') ??
          DateTime.now(),
      durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
      completedChallenges: (json['completedChallenges'] as num?)?.toInt() ?? 0,
      onTime: json['onTime'] as bool? ?? true,
    );
  }
}

class UserSettings {
  final String tone;
  final double volume;
  final String snoozeOption;
  final bool bedtimeReminderEnabled;
  final int bedtimeHour;
  final int bedtimeMinute;

  const UserSettings({
    this.tone = 'Pagi ceria',
    this.volume = 0.8,
    this.snoozeOption = '5 menit · maksimal 3 kali',
    this.bedtimeReminderEnabled = true,
    this.bedtimeHour = 22,
    this.bedtimeMinute = 0,
  });

  String get bedtimeText =>
      '${bedtimeHour.toString().padLeft(2, '0')}.${bedtimeMinute.toString().padLeft(2, '0')}';

  int get snoozeMinutes {
    final match = RegExp(r'^(\d+)\s*menit').firstMatch(snoozeOption);
    return int.tryParse(match?.group(1) ?? '') ?? 5;
  }

  int get maxSnooze {
    final match = RegExp(r'maksimal\s*(\d+)\s*kali').firstMatch(snoozeOption);
    return int.tryParse(match?.group(1) ?? '') ?? 3;
  }

  Map<String, dynamic> toJson() => {
        'tone': tone,
        'volume': volume,
        'snoozeOption': snoozeOption,
        'bedtimeReminderEnabled': bedtimeReminderEnabled,
        'bedtimeHour': bedtimeHour,
        'bedtimeMinute': bedtimeMinute,
      };

  factory UserSettings.fromJson(Map<String, dynamic> json) {
    return UserSettings(
      tone: json['tone'] as String? ?? 'Pagi ceria',
      volume: (json['volume'] as num?)?.toDouble() ?? 0.8,
      snoozeOption:
          json['snoozeOption'] as String? ?? '5 menit · maksimal 3 kali',
      bedtimeReminderEnabled:
          json['bedtimeReminderEnabled'] as bool? ?? true,
      bedtimeHour: (json['bedtimeHour'] as num?)?.toInt() ?? 22,
      bedtimeMinute: (json['bedtimeMinute'] as num?)?.toInt() ?? 0,
    );
  }
}

class UserProfile {
  final String name;

  const UserProfile({
    this.name = 'Sobat Pagi',
  });

  Map<String, dynamic> toJson() => {
        'name': name,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawName = (json['name'] as String?)?.trim() ?? '';
    return UserProfile(
      name: rawName.isNotEmpty ? rawName : 'Sobat Pagi',
    );
  }
}
