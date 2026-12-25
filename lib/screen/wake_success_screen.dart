import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// WakeSuccessScreen (14 · Berhasil bangun)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka layar keberhasilan
//         bangun tidur (ringkasan waktu, durasi, tantangan, streak,
//         dan tombol kembali ke beranda). Tidak ada logika storage,
//         alarm service, atau penjadwalan backend.
// ═══════════════════════════════════════════════════════════════

class WakeSuccessScreen extends StatelessWidget {
  final String wakeTimeText;
  final String durationText;
  final int completedChallenges;
  final int totalChallenges;
  final int streakDays;
  final String nextAlarmText;
  final bool isPreview;
  final VoidCallback? onBackHome;

  const WakeSuccessScreen({
    super.key,
    this.wakeTimeText = '06.02',
    this.durationText = '02:14',
    this.completedChallenges = 3,
    this.totalChallenges = 3,
    this.streakDays = 7,
    this.nextAlarmText = 'Tidak ada',
    this.isPreview = false,
    this.onBackHome,
  });

  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _badgeGreenBg = Color(0xFFE3F4EC);
  static const Color _badgeGreenText = Color(0xFF15803D);

  void _handleBackHome(BuildContext context) {
    if (onBackHome != null) {
      onBackHome!();
    } else if (!isPreview) {
      Navigator.of(context).popUntil((route) => route.isFirst);
    } else {
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: isPreview,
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
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        const SizedBox(height: 28),
                        Image.asset(
                          'assets/images/logo_bangunyuk.png',
                          width: 116,
                          height: 116,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                        const SizedBox(height: 18),
                        _buildStatusBadge(),
                        const SizedBox(height: 16),
                        const Text(
                          'Kamu berhasil bangun!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w700,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Satu kemenangan kecil untuk hari yang besar.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.4,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 24),
                        _buildSummaryCard(),
                        const SizedBox(height: 16),
                        _buildStreakCard(),
                        const SizedBox(height: 18),
                        _buildNextAlarmRow(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _buildBackHomeButton(context),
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

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
      decoration: BoxDecoration(
        color: _badgeGreenBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        '✓ ALARM BERHENTI',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.8,
          color: _badgeGreenText,
        ),
      ),
    );
  }

  Widget _buildSummaryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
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
      child: Row(
        children: [
          _buildSummaryColumn(
            value: wakeTimeText,
            label: 'Waktu bangun',
          ),
          _buildSummaryColumn(
            value: durationText,
            label: 'Durasi',
          ),
          _buildSummaryColumn(
            value: '$completedChallenges / $totalChallenges',
            label: 'Tantangan',
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryColumn({
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: _inkDark,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStreakCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$streakDays hari berturut-turut!',
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Pertahankan ritmemu. Besok kita coba lagi.',
            style: TextStyle(
              fontSize: 13.5,
              color: Color(0xFF2B303A),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextAlarmRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 18,
            color: _inkDark,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              nextAlarmText == 'Tidak ada' || nextAlarmText.isEmpty
                  ? 'Belum ada alarm berikutnya'
                  : 'Alarm berikutnya: $nextAlarmText',
              style: const TextStyle(
                fontSize: 13.5,
                color: _mutedText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackHomeButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: () => _handleBackHome(context),
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: const Text(
          'Kembali ke Beranda',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// Ilustrasi vektor matahari tersenyum di balik jam weker oranye sesuai mockup Figma 14.
class _WakeSuccessClockPainter extends CustomPainter {
  const _WakeSuccessClockPainter();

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

    // ── Lonceng kiri & kanan ──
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
