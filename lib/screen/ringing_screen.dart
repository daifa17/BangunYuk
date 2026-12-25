import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/alarm.dart';
import '../models/wake_history.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import 'jump_challenge_screen.dart';
import 'math_challenge_screen.dart';
import 'photo_object_challenge_screen.dart';
import 'selfie_challenge_screen.dart';
import 'shake_challenge_screen.dart';
import 'snooze_screen.dart';
import 'typing_challenge_screen.dart';
import 'wake_success_screen.dart';

// ═══════════════════════════════════════════════════════════════
// RingingScreen (06 · Alarm berbunyi)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka layar alarm berbunyi.
//         Logika pemutaran audio, pengunci volume, dan evaluasi
//         tantangan disambungkan lewat callback oleh System Developer.
// ═══════════════════════════════════════════════════════════════

class _ChallengeDisplayInfo {
  final IconData icon;
  final String label;

  const _ChallengeDisplayInfo({
    required this.icon,
    required this.label,
  });
}

class RingingScreen extends StatefulWidget {
  final Alarm? alarm;
  final String userName;
  final int initialSnoozeCount;
  final bool isPreview;
  final VoidCallback? onStartChallenge;
  final VoidCallback? onSnooze;

  const RingingScreen({
    super.key,
    this.alarm,
    this.userName = 'Sobat Pagi',
    this.initialSnoozeCount = 3,
    this.isPreview = false,
    this.onStartChallenge,
    this.onSnooze,
  });

  @override
  State<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends State<RingingScreen> {
  late int _snoozeRemaining;
  late int _maxSnooze;
  int _snoozeMinutes = 5;
  late String _resolvedUserName;
  DateTime? _challengeStartTime;

  static const List<String> _hari = [
    'SENIN',
    'SELASA',
    'RABU',
    'KAMIS',
    'JUMAT',
    'SABTU',
    'MINGGU',
  ];

  static const List<String> _bulan = [
    'JANUARI',
    'FEBRUARI',
    'MARET',
    'APRIL',
    'MEI',
    'JUNI',
    'JULI',
    'AGUSTUS',
    'SEPTEMBER',
    'OKTOBER',
    'NOVEMBER',
    'DESEMBER',
  ];

  @override
  void initState() {
    super.initState();
    final snoozeEnabled = widget.alarm?.snoozeEnabled ?? true;
    _maxSnooze = widget.initialSnoozeCount < 1 ? 1 : widget.initialSnoozeCount;
    _snoozeRemaining = snoozeEnabled ? _maxSnooze : 0;
    _resolvedUserName = widget.userName;
    _loadProfileAndSettings();
  }

  Future<void> _loadProfileAndSettings() async {
    final profile = await StorageService.loadProfile();
    final settings = await StorageService.loadSettings();
    if (!mounted) return;
    final snoozeEnabled = widget.alarm?.snoozeEnabled ?? true;
    setState(() {
      _resolvedUserName = profile.name;
      _snoozeMinutes = settings.snoozeMinutes;
      _maxSnooze = settings.maxSnooze;
      if (snoozeEnabled && _snoozeRemaining == widget.initialSnoozeCount) {
        _snoozeRemaining = _maxSnooze;
      }
    });
  }

  String get _formattedUpperDate {
    final now = DateTime.now();
    return '${_hari[now.weekday - 1]}, ${now.day} ${_bulan[now.month - 1]}';
  }

  String get _greeting {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'pagi';
    if (hour < 15) return 'siang';
    if (hour < 18) return 'sore';
    return 'malam';
  }

  String get _displayTime => widget.alarm?.formattedTime ?? '06.00';

  List<String> get _taskIds {
    final ids = widget.alarm?.taskIds;
    if (ids == null || ids.isEmpty) {
      return const ['math', 'typing', 'shake'];
    }
    return ids;
  }

  _ChallengeDisplayInfo _resolveChallenge(String rawId) {
    switch (rawId.trim().toLowerCase()) {
      case 'math':
      case 'matematika':
        return const _ChallengeDisplayInfo(
          icon: Icons.exposure_rounded,
          label: '3 soal matematika',
        );
      case 'typing':
      case 'mengetik kalimat':
        return const _ChallengeDisplayInfo(
          icon: Icons.title_rounded,
          label: 'Ketik kalimat positif',
        );
      case 'shake':
      case 'goyang ponsel':
        return const _ChallengeDisplayInfo(
          icon: Icons.vibration_rounded,
          label: 'Goyang ponsel 20×',
        );
      case 'jump':
      case 'lompat':
        return const _ChallengeDisplayInfo(
          icon: Icons.directions_run_rounded,
          label: 'Lompat 10×',
        );
      case 'photo':
      case 'foto objek':
        return const _ChallengeDisplayInfo(
          icon: Icons.camera_alt_outlined,
          label: 'Foto objek',
        );
      case 'selfie':
        return const _ChallengeDisplayInfo(
          icon: Icons.person_outline_rounded,
          label: 'Selfie pagi',
        );
      default:
        return _ChallengeDisplayInfo(
          icon: Icons.check_circle_outline_rounded,
          label: rawId,
        );
    }
  }

  void _handleStartChallenge() {
    if (widget.onStartChallenge != null) {
      widget.onStartChallenge!();
      return;
    }

    _startChallengePreviewFlow(0);
  }

  Future<void> _startChallengePreviewFlow(int index) async {
    _challengeStartTime ??= DateTime.now();
    final tasks = _taskIds
        .where((id) => _isSupportedTask(id))
        .toList(growable: false);

    if (tasks.isEmpty || index >= tasks.length) {
      int streakDays = 1;
      if (!widget.isPreview) {
        await AlarmService.stopAlarmAndRescheduleIfNeeded(widget.alarm);
        streakDays = await _recordWakeCompletion(0);
      }
      final nextAlarmText = await _loadNextAlarmText();
      if (!mounted) return;
      final finished = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => WakeSuccessScreen(
            wakeTimeText: _displayTime,
            durationText: _formatDurationText(),
            completedChallenges: tasks.length,
            totalChallenges: tasks.length,
            streakDays: streakDays,
            nextAlarmText: nextAlarmText,
            isPreview: widget.isPreview,
          ),
        ),
      );
      if (finished == true && mounted) {
        if (widget.isPreview) {
          Navigator.of(context).pop(true);
        } else {
          Navigator.of(context).popUntil((route) => route.isFirst);
        }
      }
      return;
    }

    final firstScreen = _buildQueuedChallengeScreen(index, tasks);
    final finished = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => firstScreen),
    );

    if (finished == true && mounted) {
      if (widget.isPreview) {
        Navigator.of(context).pop(true);
      } else {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }

  bool _isSupportedTask(String rawId) {
    switch (rawId.trim().toLowerCase()) {
      case 'math':
      case 'matematika':
      case 'typing':
      case 'mengetik kalimat':
      case 'shake':
      case 'goyang ponsel':
      case 'jump':
      case 'lompat':
      case 'photo':
      case 'foto objek':
      case 'selfie':
        return true;
      default:
        return false;
    }
  }

  Future<String> _loadNextAlarmText() async {
    final alarms = await StorageService.loadAlarms();
    final nextInfo = StorageService.getNextAlarm(alarms);
    if (nextInfo == null) {
      return 'Tidak ada';
    }
    final nextTime = DateTime.now().add(nextInfo.remaining);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(nextTime.year, nextTime.month, nextTime.day);
    final diffDays = targetDay.difference(today).inDays;

    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    final dayLabel = diffDays == 0
        ? 'Hari ini'
        : (diffDays == 1 ? 'Besok' : hari[nextTime.weekday - 1]);
    final hh = nextInfo.alarm.hour.toString().padLeft(2, '0');
    final mm = nextInfo.alarm.minute.toString().padLeft(2, '0');
    return '$dayLabel, $hh.$mm';
  }

  Future<int> _recordWakeCompletion(int challengeCount) async {
    final durationSec = _challengeStartTime == null
        ? 0
        : DateTime.now().difference(_challengeStartTime!).inSeconds.clamp(0, 3600);
    await StorageService.saveWakeHistory(
      WakeHistoryRecord(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        alarmId: widget.alarm?.id ?? 0,
        completedAt: DateTime.now(),
        durationSeconds: durationSec,
        completedChallenges: challengeCount,
        onTime: true,
      ),
    );
    final history = await StorageService.loadWakeHistory();
    final streak = StorageService.getCurrentStreak(history);
    return streak < 1 ? 1 : streak;
  }

  String _formatDurationText() {
    final sec = _challengeStartTime == null
        ? 0
        : DateTime.now().difference(_challengeStartTime!).inSeconds.clamp(0, 3600);
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  Widget _buildQueuedChallengeScreen(int index, List<String> tasks) {
    Future<void> advanceToNext() async {
      if (!mounted) return;
      if (index + 1 < tasks.length) {
        final nextScreen = _buildQueuedChallengeScreen(index + 1, tasks);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => nextScreen),
        );
      } else {
        int streakDays = 1;
        if (!widget.isPreview) {
          await AlarmService.stopAlarmAndRescheduleIfNeeded(widget.alarm);
          streakDays = await _recordWakeCompletion(tasks.length);
        }
        final nextAlarmText = await _loadNextAlarmText();
        if (!mounted) return;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => WakeSuccessScreen(
              wakeTimeText: _displayTime,
              durationText: _formatDurationText(),
              completedChallenges: tasks.length,
              totalChallenges: tasks.length,
              streakDays: streakDays,
              nextAlarmText: nextAlarmText,
              isPreview: widget.isPreview,
            ),
          ),
        );
      }
    }

    final taskKey = tasks[index].trim().toLowerCase();
    switch (taskKey) {
      case 'math':
      case 'matematika':
        return MathChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
      case 'typing':
      case 'mengetik kalimat':
        return TypingChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
      case 'shake':
      case 'goyang ponsel':
        return ShakeChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
      case 'jump':
      case 'lompat':
        return JumpChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
      case 'photo':
      case 'foto objek':
        return PhotoObjectChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
      case 'selfie':
      default:
        return SelfieChallengeScreen(
          challengeIndex: index + 1,
          totalChallenges: tasks.length,
          isPreview: false,
          onCompleted: advanceToNext,
        );
    }
  }

  String _computeNextSnoozeTimeText() {
    final baseHour = widget.alarm?.hour ?? DateTime.now().hour;
    final baseMinute = widget.alarm?.minute ?? DateTime.now().minute;
    final totalMinutes =
        (baseHour * 60 + baseMinute + _snoozeMinutes) % (24 * 60);
    final h = (totalMinutes ~/ 60).toString().padLeft(2, '0');
    final m = (totalMinutes % 60).toString().padLeft(2, '0');
    return '$h.$m';
  }

  Future<void> _handleSnooze() async {
    if (_snoozeRemaining <= 0) return;

    setState(() {
      _snoozeRemaining--;
    });

    if (widget.onSnooze != null) {
      widget.onSnooze!();
      return;
    }

    if (!widget.isPreview) {
      AlarmService.snoozeAlarm(
        widget.alarm,
        duration: Duration(minutes: _snoozeMinutes),
      );
    }

    final maxSnooze = _maxSnooze < 1 ? 1 : _maxSnooze;
    final usedSnooze = (maxSnooze - _snoozeRemaining).clamp(1, maxSnooze);

    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => SnoozeScreen(
          remainingDuration: Duration(minutes: _snoozeMinutes),
          nextAlarmTimeText: _computeNextSnoozeTimeText(),
          snoozeUsed: usedSnooze,
          maxSnooze: maxSnooze,
          isPreview: widget.isPreview,
          onSnoozeAgain: () {
            if (!widget.isPreview) {
              AlarmService.snoozeAlarm(
                widget.alarm,
                duration: Duration(minutes: _snoozeMinutes),
              );
            }
            if (mounted && _snoozeRemaining > 0) {
              setState(() {
                _snoozeRemaining--;
              });
            }
          },
          onWakeNow: () {
            Navigator.of(context).pop(true);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tasks = _taskIds;

    return PopScope(
      canPop: widget.isPreview,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildHeader(),
                        const SizedBox(height: 16),
                        _buildHeroCard(),
                        const SizedBox(height: 24),
                        Text(
                          'Selamat $_greeting, $_resolvedUserName!',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1E2538),
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Selesaikan ${tasks.length} tantangan untuk mematikan alarm.\nKamu pasti bisa.',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildChallengesCard(tasks),
                        const SizedBox(height: 16),
                        _buildLockNotice(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _buildPrimaryButton(),
                        const SizedBox(height: 10),
                        _buildSnoozeFooter(),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      children: [
        Icon(
          Icons.wb_sunny_outlined,
          size: 24,
          color: Color(0xFF1E2538),
        ),
        SizedBox(width: 10),
        Text(
          'BangunYuk',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E2538),
          ),
        ),
        Spacer(),
        Text(
          'ALARM AKTIF',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.0,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            _formattedUpperDate,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.4,
              color: Color(0xFF47371A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _displayTime,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 64,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1E2538),
              height: 1.05,
              letterSpacing: -1.5,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Waktunya jadi versi pagimu.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF3A2E18),
            ),
          ),
          const SizedBox(height: 16),
          Image.asset(
            'assets/images/logo_bangunyuk.png',
            width: 108,
            height: 108,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }

  Widget _buildChallengesCard(List<String> tasks) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: List.generate(tasks.length, (index) {
          final info = _resolveChallenge(tasks[index]);
          return Padding(
            padding: EdgeInsets.only(
              top: index == 0 ? 2 : 10,
              bottom: index == tasks.length - 1 ? 2 : 10,
            ),
            child: Row(
              children: [
                SizedBox(
                  width: 22,
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  info.icon,
                  size: 20,
                  color: const Color(0xFF1E2538),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    info.label,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E2538),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildLockNotice() {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(
            Icons.lock_outline_rounded,
            size: 18,
            color: Color(0xFF334155),
          ),
          SizedBox(width: 10),
          Text(
            'Alarm belum bisa dimatikan.',
            style: TextStyle(
              fontSize: 13.5,
              color: Color(0xFF64748B),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrimaryButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _handleStartChallenge,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF8533),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: const Text(
          'Mulai tantangan',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Widget _buildSnoozeFooter() {
    final canSnooze = _snoozeRemaining > 0;

    return Center(
      child: InkWell(
        onTap: canSnooze ? _handleSnooze : null,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            canSnooze
                ? 'Snooze $_snoozeMinutes menit · $_snoozeRemaining kesempatan tersisa'
                : 'Kesempatan snooze habis',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: canSnooze
                  ? const Color(0xFF64748B)
                  : const Color(0xFF94A3B8),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ilustrasi vektor jam alarm & matahari tersenyum sesuai mockup Figma 06.
class _MorningClockPainter extends CustomPainter {
  const _MorningClockPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = const Color(0xFF1E2538)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width * 0.5;
    final clockCenter = Offset(cx, size.height * 0.62);
    const clockRadius = 24.0;

    // ── Matahari tersenyum di belakang atas jam ──
    final sunCenter = Offset(cx, size.height * 0.34);
    const sunRadius = 17.0;

    final sunFill = Paint()
      ..color = const Color(0xFFFFDE6B)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(sunCenter, sunRadius, sunFill);
    canvas.drawCircle(sunCenter, sunRadius, stroke);

    // Sinar matahari
    for (int i = 0; i < 9; i++) {
      final angle = -math.pi * 0.92 + (i * math.pi * 0.84 / 8);
      final p1 = Offset(
        sunCenter.dx + math.cos(angle) * (sunRadius + 4),
        sunCenter.dy + math.sin(angle) * (sunRadius + 4),
      );
      final p2 = Offset(
        sunCenter.dx + math.cos(angle) * (sunRadius + 9),
        sunCenter.dy + math.sin(angle) * (sunRadius + 9),
      );
      canvas.drawLine(p1, p2, stroke);
    }

    // Wajah matahari
    final eyePaint = Paint()
      ..color = const Color(0xFF1E2538)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(
      Offset(sunCenter.dx - 5, sunCenter.dy - 3),
      1.6,
      eyePaint,
    );
    canvas.drawCircle(
      Offset(sunCenter.dx + 5, sunCenter.dy - 3),
      1.6,
      eyePaint,
    );
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(sunCenter.dx, sunCenter.dy + 0.5),
        width: 8,
        height: 6,
      ),
      0.15,
      math.pi - 0.3,
      false,
      stroke,
    );

    // ── Kaki jam ──
    canvas.drawLine(
      Offset(clockCenter.dx - 13, clockCenter.dy + 20),
      Offset(clockCenter.dx - 17, clockCenter.dy + 27),
      stroke..strokeWidth = 2.4,
    );
    canvas.drawLine(
      Offset(clockCenter.dx + 13, clockCenter.dy + 20),
      Offset(clockCenter.dx + 17, clockCenter.dy + 27),
      stroke,
    );
    stroke.strokeWidth = 2.0;

    // ── Lonceng kiri & kanan jam ──
    final bellFill = Paint()
      ..color = const Color(0xFFFF8533)
      ..style = PaintingStyle.fill;
    final leftBell = Offset(clockCenter.dx - 18, clockCenter.dy - 19);
    final rightBell = Offset(clockCenter.dx + 18, clockCenter.dy - 19);
    canvas.drawCircle(leftBell, 6.5, bellFill);
    canvas.drawCircle(leftBell, 6.5, stroke);
    canvas.drawCircle(rightBell, 6.5, bellFill);
    canvas.drawCircle(rightBell, 6.5, stroke);

    // ── Badan jam oranye ──
    canvas.drawCircle(clockCenter, clockRadius, bellFill);
    canvas.drawCircle(clockCenter, clockRadius, stroke);

    // ── Muka jam putih ──
    final faceFill = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(clockCenter, clockRadius - 5.5, faceFill);
    canvas.drawCircle(clockCenter, clockRadius - 5.5, stroke);

    // Tanda jam kecil (12, 3, 6, 9)
    canvas.drawLine(
      Offset(clockCenter.dx, clockCenter.dy - 15),
      Offset(clockCenter.dx, clockCenter.dy - 13),
      stroke,
    );
    canvas.drawLine(
      Offset(clockCenter.dx, clockCenter.dy + 13),
      Offset(clockCenter.dx, clockCenter.dy + 15),
      stroke,
    );
    canvas.drawLine(
      Offset(clockCenter.dx - 15, clockCenter.dy),
      Offset(clockCenter.dx - 13, clockCenter.dy),
      stroke,
    );
    canvas.drawLine(
      Offset(clockCenter.dx + 13, clockCenter.dy),
      Offset(clockCenter.dx + 15, clockCenter.dy),
      stroke,
    );

    // Jarum jam
    canvas.drawLine(
      clockCenter,
      Offset(clockCenter.dx, clockCenter.dy - 10),
      stroke,
    );
    canvas.drawLine(
      clockCenter,
      Offset(clockCenter.dx + 7, clockCenter.dy + 5),
      stroke,
    );
    canvas.drawCircle(clockCenter, 1.8, eyePaint);

    // ── Awan kecil di kiri ──
    final cloudPath = Path()
      ..moveTo(clockCenter.dx - 40, clockCenter.dy + 4)
      ..cubicTo(
        clockCenter.dx - 45,
        clockCenter.dy + 4,
        clockCenter.dx - 45,
        clockCenter.dy - 5,
        clockCenter.dx - 38,
        clockCenter.dy - 5,
      )
      ..cubicTo(
        clockCenter.dx - 36,
        clockCenter.dy - 11,
        clockCenter.dx - 26,
        clockCenter.dy - 11,
        clockCenter.dx - 24,
        clockCenter.dy - 4,
      )
      ..cubicTo(
        clockCenter.dx - 19,
        clockCenter.dy - 4,
        clockCenter.dx - 19,
        clockCenter.dy + 4,
        clockCenter.dx - 24,
        clockCenter.dy + 4,
      )
      ..close();
    canvas.drawPath(cloudPath, faceFill);
    canvas.drawPath(cloudPath, stroke);

    // ── Daun hijau kecil di kanan ──
    final leafFill = Paint()
      ..color = const Color(0xFF4ADE80)
      ..style = PaintingStyle.fill;
    final leafPath = Path()
      ..moveTo(clockCenter.dx + 25, clockCenter.dy + 22)
      ..quadraticBezierTo(
        clockCenter.dx + 30,
        clockCenter.dy + 9,
        clockCenter.dx + 41,
        clockCenter.dy + 11,
      )
      ..quadraticBezierTo(
        clockCenter.dx + 39,
        clockCenter.dy + 22,
        clockCenter.dx + 25,
        clockCenter.dy + 22,
      )
      ..close();
    canvas.drawPath(leafPath, leafFill);
    canvas.drawPath(leafPath, stroke);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
