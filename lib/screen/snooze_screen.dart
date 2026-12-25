import 'dart:async';
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// SnoozeScreen (13 · Snooze)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         layar snooze (hitungan mundur lokal, status pil snooze,
//         dan tombol aksi). Tidak ada logika background alarm,
//         storage, atau penjadwalan backend.
// ═══════════════════════════════════════════════════════════════

class SnoozeScreen extends StatefulWidget {
  final Duration remainingDuration;
  final String nextAlarmTimeText;
  final int snoozeUsed;
  final int maxSnooze;
  final bool isPreview;
  final bool autoStartTimer;
  final VoidCallback? onWakeNow;
  final VoidCallback? onSnoozeAgain;
  final VoidCallback? onTimerFinished;

  const SnoozeScreen({
    super.key,
    this.remainingDuration = const Duration(minutes: 4, seconds: 59),
    this.nextAlarmTimeText = '06.15',
    this.snoozeUsed = 3,
    this.maxSnooze = 3,
    this.isPreview = false,
    this.autoStartTimer = true,
    this.onWakeNow,
    this.onSnoozeAgain,
    this.onTimerFinished,
  });

  @override
  State<SnoozeScreen> createState() => _SnoozeScreenState();
}

class _SnoozeScreenState extends State<SnoozeScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _disabledBtnBg = Color(0xFFE8E5DF);
  static const Color _donePillBg = Color(0xFFE3F4EC);
  static const Color _activePillBg = Color(0xFFFFEFE0);
  static const Color _idlePillBg = Color(0xFFF1EDE6);
  static const Color _badgeYellow = Color(0xFFFAD15B);

  late Duration _remaining;
  late int _snoozeUsed;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.remainingDuration.isNegative
        ? Duration.zero
        : widget.remainingDuration;
    _snoozeUsed = widget.snoozeUsed.clamp(1, widget.maxSnooze);

    if (widget.autoStartTimer && _remaining > Duration.zero) {
      _startTimer();
    }
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remaining.inSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remaining = Duration.zero;
        });
        widget.onTimerFinished?.call();
      } else {
        setState(() {
          _remaining = Duration(seconds: _remaining.inSeconds - 1);
        });
      }
    });
  }

  bool get _isLastSnooze => _snoozeUsed >= widget.maxSnooze;

  String get _formattedCountdown {
    final totalSeconds = _remaining.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  void _handleSnoozeAgain() {
    if (_isLastSnooze) return;
    setState(() {
      _snoozeUsed = (_snoozeUsed + 1).clamp(1, widget.maxSnooze);
      _remaining = widget.remainingDuration;
    });
    if (widget.autoStartTimer) {
      _startTimer();
    }
    widget.onSnoozeAgain?.call();
  }

  void _handleWakeNow() {
    _countdownTimer?.cancel();
    if (widget.onWakeNow != null) {
      widget.onWakeNow!();
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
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
                        _buildCountdownCard(),
                        const SizedBox(height: 22),
                        Text(
                          _isLastSnooze
                              ? 'Ini snooze terakhir, ya.'
                              : 'Istirahat sebentar, ya.',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Setelah waktu habis, selesaikan tantangan agar alarm berhenti.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildSnoozePills(),
                        const SizedBox(height: 14),
                        _buildSnoozeLimitButton(),
                        const SizedBox(height: 16),
                        _buildLockNotice(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _buildWakeNowButton(),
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
          Icons.access_time_rounded,
          size: 20,
          color: _inkDark,
        ),
        SizedBox(width: 10),
        Text(
          'Snooze aktif',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _inkDark,
          ),
        ),
      ],
    );
  }

  Widget _buildCountdownCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BoxDecoration(
        color: _inkDark,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        children: [
          const Text(
            'TARIK NAPAS SEBENTAR',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: Color(0xFFFAD86B),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _formattedCountdown,
            style: const TextStyle(
              fontSize: 54,
              fontWeight: FontWeight.w800,
              color: Colors.white,
              height: 1.05,
              letterSpacing: -1.0,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Alarm kembali pukul ${widget.nextAlarmTimeText}',
            style: const TextStyle(
              fontSize: 13.5,
              color: Color(0xFFCBD5E1),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            decoration: BoxDecoration(
              color: _badgeYellow,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'Snooze $_snoozeUsed dari ${widget.maxSnooze} terpakai',
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: _inkDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSnoozePills() {
    final total = widget.maxSnooze < 1 ? 1 : widget.maxSnooze;
    return Row(
      children: List.generate(total, (index) {
        final step = index + 1;
        final isCompleted = step < _snoozeUsed;
        final isActive = step == _snoozeUsed;

        Color bgColor = _idlePillBg;
        Color textColor = _mutedText;
        String label = 'Snooze $step';

        if (isCompleted) {
          bgColor = _donePillBg;
          textColor = _inkDark;
          label = '✓ Snooze $step';
        } else if (isActive) {
          bgColor = _activePillBg;
          textColor = _inkDark;
          label = '$step · Aktif';
        }

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == total - 1 ? 0 : 8),
            child: Container(
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w600,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSnoozeLimitButton() {
    final remaining = (widget.maxSnooze - _snoozeUsed).clamp(0, widget.maxSnooze);

    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        onPressed: _isLastSnooze ? null : _handleSnoozeAgain,
        style: ElevatedButton.styleFrom(
          backgroundColor: _activePillBg,
          foregroundColor: _inkDark,
          disabledBackgroundColor: _disabledBtnBg,
          disabledForegroundColor: _mutedText,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: Text(
          _isLastSnooze
              ? 'Snooze lagi · batas tercapai'
              : 'Snooze lagi · $remaining kesempatan tersisa',
          style: const TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
          ),
        ),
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
            color: _inkDark,
          ),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Tantangan tidak dilewati saat snooze.',
              style: TextStyle(
                fontSize: 13,
                color: _mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWakeNowButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _handleWakeNow,
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: const Text(
          'Bangun sekarang',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
