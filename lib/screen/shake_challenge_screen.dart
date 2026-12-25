import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sensors_plus/sensors_plus.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// ShakeChallengeScreen (09 · Goyang ponsel)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan goyang ponsel (animasi ikon, progres hitungan,
//         dan feedback visual). Tidak ada logika storage, alarm
//         service, atau pemrosesan sensor backend.
// ═══════════════════════════════════════════════════════════════

class ShakeChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final int targetShakes;
  final int initialCount;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const ShakeChallengeScreen({
    super.key,
    this.challengeIndex = 3,
    this.totalChallenges = 3,
    this.targetShakes = 20,
    this.initialCount = 0,
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<ShakeChallengeScreen> createState() => _ShakeChallengeScreenState();
}

class _ShakeChallengeScreenState extends State<ShakeChallengeScreen>
    with SingleTickerProviderStateMixin {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _statusGreen = Color(0xFF15803D);
  static const Color _disabledBtnBg = Color(0xFFE8E5DF);

  static const double _shakeThreshold = 12.0;
  static const Duration _shakeDebounce = Duration(milliseconds: 220);

  late int _shakeCount;
  late AnimationController _shakeController;
  StreamSubscription<UserAccelerometerEvent>? _shakeSub;
  DateTime _lastShakeAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void initState() {
    super.initState();
    _shakeCount = widget.initialCount.clamp(0, widget.targetShakes);
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _startShakeSensor();
  }

  void _startShakeSensor() {
    if (kIsWeb || (!Platform.isAndroid && !Platform.isIOS)) return;
    try {
      _shakeSub = userAccelerometerEventStream().listen(
        (event) {
          if (!mounted || _isCompleted) return;
          final magnitude = math.sqrt(
            event.x * event.x + event.y * event.y + event.z * event.z,
          );
          if (magnitude <= _shakeThreshold) return;

          final now = DateTime.now();
          if (now.difference(_lastShakeAt) < _shakeDebounce) return;
          _lastShakeAt = now;
          _incrementShake();
          if (_isCompleted) {
            _shakeSub?.cancel();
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
    _shakeSub?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  bool get _isCompleted => _shakeCount >= widget.targetShakes;

  bool get _allowTapSimulation =>
      widget.isPreview || kIsWeb || (!Platform.isAndroid && !Platform.isIOS);

  void _incrementShake() {
    if (_isCompleted) return;
    _shakeController.forward(from: 0);
    setState(() {
      _shakeCount = (_shakeCount + 1).clamp(0, widget.targetShakes);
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
                          'Goyang rasa kantukmu!',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Pegang ponsel dengan erat, lalu goyangkan\nperlahan.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 20),
                        _buildShakeCounterCard(),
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

  Widget _buildShakeCounterCard() {
    final progress = widget.targetShakes > 0
        ? (_shakeCount / widget.targetShakes).clamp(0.0, 1.0)
        : 1.0;

    return GestureDetector(
      onTap: _allowTapSimulation ? _incrementShake : null,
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
              animation: _shakeController,
              builder: (context, child) {
                final dx = math.sin(_shakeController.value * math.pi * 4) * 5;
                return Transform.translate(
                  offset: Offset(dx, 0),
                  child: child,
                );
              },
              child: const _PhoneShakeIcon(
                color: _inkDark,
                size: 54,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              '$_shakeCount / ${widget.targetShakes}',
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
              'goyangan terdeteksi',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Color(0xFF2B303A),
              ),
            ),
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 7,
                backgroundColor: const Color(0xFFE7B844),
                valueColor: const AlwaysStoppedAnimation<Color>(_inkDark),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSensorStatusRow() {
    final remaining = (widget.targetShakes - _shakeCount).clamp(0, widget.targetShakes);
    final statusText = _isCompleted
        ? 'Target tercapai · siap menyelesaikan tantangan'
        : 'Sensor aktif · $remaining goyangan lagi';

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
            'Tetap aman, ya.',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Goyang secukupnya. Jangan lempar ponsel.',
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
          foregroundColor: Colors.white,
          disabledBackgroundColor: _disabledBtnBg,
          disabledForegroundColor: _mutedText,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: Text(
          _isCompleted ? 'Selesaikan tantangan' : 'Mendeteksi gerakan...',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Ikon vektor ponsel dengan garis getar di kiri & kanan sesuai mockup Figma 09.
class _PhoneShakeIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _PhoneShakeIcon({
    required this.color,
    this.size = 54,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PhoneShakePainter(color: color),
      ),
    );
  }
}

class _PhoneShakePainter extends CustomPainter {
  final Color color;

  const _PhoneShakePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.068
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = size.width / 2;
    final cy = size.height / 2;

    // Badan ponsel tegak di tengah
    final phoneWidth = size.width * 0.44;
    final phoneHeight = size.height * 0.78;
    final phoneRect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: phoneWidth,
        height: phoneHeight,
      ),
      Radius.circular(size.width * 0.08),
    );
    canvas.drawRRect(phoneRect, stroke);

    // Garis home-bar kecil di bagian bawah layar ponsel
    final barY = cy + phoneHeight * 0.28;
    final barHalfWidth = phoneWidth * 0.22;
    canvas.drawLine(
      Offset(cx - barHalfWidth, barY),
      Offset(cx + barHalfWidth, barY),
      stroke,
    );

    // Garis getar vertikal di kiri & kanan ponsel
    final lineOffset = phoneWidth * 0.5 + size.width * 0.14;
    final lineHalfHeight = phoneHeight * 0.28;
    canvas.drawLine(
      Offset(cx - lineOffset, cy - lineHalfHeight),
      Offset(cx - lineOffset, cy + lineHalfHeight),
      stroke,
    );
    canvas.drawLine(
      Offset(cx + lineOffset, cy - lineHalfHeight),
      Offset(cx + lineOffset, cy + lineHalfHeight),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant _PhoneShakePainter oldDelegate) =>
      oldDelegate.color != color;
}
