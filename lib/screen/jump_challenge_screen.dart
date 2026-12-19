import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// JumpChallengeScreen (10 · Lompat)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan lompat (animasi ikon, progres segmen hitungan,
//         dan feedback visual). Tidak ada logika storage, alarm
//         service, atau pemrosesan sensor backend.
// ═══════════════════════════════════════════════════════════════

class JumpChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final int targetJumps;
  final int initialCount;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const JumpChallengeScreen({
    super.key,
    this.challengeIndex = 1,
    this.totalChallenges = 1,
    this.targetJumps = 10,
    this.initialCount = 0,
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<JumpChallengeScreen> createState() => _JumpChallengeScreenState();
}

class _JumpChallengeScreenState extends State<JumpChallengeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _statusGreen = Color(0xFF15803D);
  static const Color _disabledBtnBg = Color(0xFFE8E5DF);

  static const double _freeFallThreshold = 6.5; // fase melayang
  static const double _impactThreshold = 16.5; // mendarat setelah melayang
  static const double _strongJumpImpact = 20.5; // lonjakan langsung jika sampling melewatkan fase melayang
  static const Duration _freeFallWindow = Duration(milliseconds: 1000);
  static const Duration _jumpCooldown = Duration(milliseconds: 550);

  late int _jumpCount;
  late AnimationController _jumpController;
  StreamSubscription<AccelerometerEvent>? _jumpSub;
  DateTime? _freeFallAt;
  DateTime _lastJumpAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _jumpCount = widget.initialCount.clamp(0, widget.targetJumps);
    _jumpController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _startJumpSensor();
  }

  void _startJumpSensor() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    try {
      _jumpSub = accelerometerEventStream().listen(
        (event) {
          if (!mounted || _isCompleted) return;
          final magnitude = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          final now = DateTime.now();

          if (magnitude < _freeFallThreshold) {
            _freeFallAt = now;
            return;
          }

          final isFreeFallImpact = _freeFallAt != null &&
              now.difference(_freeFallAt!) <= _freeFallWindow &&
              magnitude > _impactThreshold;
          final isStrongImpact = magnitude > _strongJumpImpact;

          if (isFreeFallImpact || isStrongImpact) {
            _freeFallAt = null;
            if (now.difference(_lastJumpAt) < _jumpCooldown) return;
            _lastJumpAt = now;
            _incrementJump();
            if (_isCompleted) {
              _jumpSub?.cancel();
            }
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      // Abaikan jika sensor tidak tersedia di lingkungan uji.
    }
  }

  @override
  void dispose() {
    _jumpSub?.cancel();
    _jumpController.dispose();
    super.dispose();
  }

  bool get _isCompleted => _jumpCount >= widget.targetJumps;

  bool get _allowTapSimulation =>
      widget.isPreview || kIsWeb || (!Platform.isAndroid && !Platform.isIOS);

  void _incrementJump() {
    if (_isCompleted) return;
    _jumpController.forward(from: 0);
    setState(() {
      _jumpCount = (_jumpCount + 1).clamp(0, widget.targetJumps);
    });
  }

  void _handleComplete() {
    if (!_isCompleted) return;
    if (widget.onCompleted != null) {
      widget.onCompleted!();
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
                        _buildTopBar(),
                        const SizedBox(height: 10),
                        _buildProgressSegments(),
                        const SizedBox(height: 20),
                        const Text(
                          'Lompat kecil,\nenergi besar.',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            height: 1.18,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Berdiri di tempat aman. Pegang ponsel, lalu lompat perlahan ${widget.targetJumps} kali.',
                          style: const TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildJumpCounterCard(),
                        const SizedBox(height: 18),
                        _buildSensorStatusRow(),
                        const SizedBox(height: 16),
                        _buildSafetyCard(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _buildBottomButton(),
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

  Widget _buildTopBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'TANTANGAN ${widget.challengeIndex} DARI ${widget.totalChallenges}',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.9,
            color: _mutedText,
          ),
        ),
        const Icon(
          Icons.lock_outline_rounded,
          size: 19,
          color: _inkDark,
        ),
      ],
    );
  }

  Widget _buildProgressSegments() {
    final total = widget.totalChallenges < 1 ? 1 : widget.totalChallenges;
    return Row(
      children: List.generate(total, (index) {
        final isFilled = index < widget.challengeIndex;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == total - 1 ? 0 : 6),
            child: Container(
              height: 4,
              decoration: BoxDecoration(
                color: isFilled ? _ctaOrange : const Color(0xFFEAE2D6),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildJumpCounterCard() {
    return GestureDetector(
      onTap: _allowTapSimulation ? _incrementJump : null,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 34, 24, 28),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          children: [
            AnimatedBuilder(
              animation: _jumpController,
              builder: (context, child) {
                final dy = -math.sin(_jumpController.value * math.pi) * 10;
                return Transform.translate(
                  offset: Offset(0, dy),
                  child: child,
                );
              },
              child: const _JumpPersonIcon(
                color: _inkDark,
                size: 54,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '$_jumpCount / ${widget.targetJumps}',
              style: const TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w800,
                color: _inkDark,
                height: 1.05,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'lompatan terdeteksi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B303A),
              ),
            ),
            const SizedBox(height: 18),
            _buildJumpStepPills(),
          ],
        ),
      ),
    );
  }

  Widget _buildJumpStepPills() {
    final total = widget.targetJumps < 1 ? 1 : widget.targetJumps;
    return Row(
      children: List.generate(total, (index) {
        final isFilled = index < _jumpCount;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: total > 12 ? 2 : 3.5),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 6.5,
              decoration: BoxDecoration(
                color: isFilled ? _inkDark : const Color(0xFFE7B844),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSensorStatusRow() {
    final remaining = (widget.targetJumps - _jumpCount).clamp(0, widget.targetJumps);
    final statusText = _isCompleted
        ? 'Target tercapai · siap menyelesaikan tantangan'
        : 'Sensor aktif · $remaining lompatan lagi';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          const Icon(
            Icons.check_rounded,
            size: 18,
            color: _inkDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              statusText,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _statusGreen,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Ruang aman, gerak nyaman.',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Jauhkan benda di sekitar. Mendarat perlahan.',
            style: TextStyle(
              fontSize: 13,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isCompleted ? _handleComplete : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: _inkDark,
          disabledBackgroundColor: _disabledBtnBg,
          disabledForegroundColor: _mutedText,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: Text(
          _isCompleted ? 'Selesaikan tantangan' : 'Mendeteksi lompatan...',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Ikon vektor orang melompat sesuai mockup Figma 10.
class _JumpPersonIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _JumpPersonIcon({
    required this.color,
    this.size = 54,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _JumpPersonPainter(color: color),
      ),
    );
  }
}

class _JumpPersonPainter extends CustomPainter {
  final Color color;

  const _JumpPersonPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.072
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width * 0.5;

    // Kepala
    canvas.drawCircle(
      Offset(cx, size.height * 0.19),
      size.width * 0.085,
      stroke,
    );

    // Tangan terentang sedikit ke atas
    canvas.drawLine(
      Offset(cx - size.width * 0.28, size.height * 0.36),
      Offset(cx, size.height * 0.42),
      stroke,
    );
    canvas.drawLine(
      Offset(cx + size.width * 0.28, size.height * 0.36),
      Offset(cx, size.height * 0.42),
      stroke,
    );

    // Badan tegak
    final hipY = size.height * 0.62;
    canvas.drawLine(
      Offset(cx, size.height * 0.38),
      Offset(cx, hipY),
      stroke,
    );

    // Kaki terbuka melompat
    canvas.drawLine(
      Offset(cx, hipY),
      Offset(cx - size.width * 0.22, size.height * 0.85),
      stroke,
    );
    canvas.drawLine(
      Offset(cx, hipY),
      Offset(cx + size.width * 0.22, size.height * 0.85),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _JumpPersonPainter oldDelegate) =>
      oldDelegate.color != color;
}
