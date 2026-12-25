import 'dart:io';
import 'dart:math' as math;
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import '../services/alarm_service.dart';
import '../services/camera_service.dart';
import '../services/mlkit_service.dart';
import '../services/top_toast.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// SelfieChallengeScreen (12 · Selfie)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan selfie (viewfinder kamera depan, panduan oval
//         putus-putus, simulasi pengambilan selfie lokal, dan tombol
//         aksi). Tidak ada integrasi kamera backend atau alarm.
// ═══════════════════════════════════════════════════════════════

class SelfieChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const SelfieChallengeScreen({
    super.key,
    this.challengeIndex = 1,
    this.totalChallenges = 1,
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<SelfieChallengeScreen> createState() => _SelfieChallengeScreenState();
}

class _SelfieChallengeScreenState extends State<SelfieChallengeScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _statusGreen = Color(0xFF22C55E);
  static const Color _guideYellow = Color(0xFFF4C542);
  static const Color _noteBg = Color(0xFFFFF0D8);

  bool _isCaptured = false;
  bool _isVerifying = false;
  CameraController? _cameraController;
  String? _capturedPhotoPath;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    var result =
        await CameraService.initController(CameraLensDirection.front);
    if (CameraService.isSupportedPlatform &&
        result.controller == null &&
        mounted) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      result = await CameraService.initController(CameraLensDirection.front);
    }
    if (!mounted) {
      await result.controller?.dispose();
      return;
    }
    setState(() {
      _cameraController = result.controller;
      _cameraError = result.errorMessage;
    });
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  Future<void> _handleCaptureOrComplete() async {
    if (!_isCaptured) {
      if (CameraService.isSupportedPlatform &&
          (_cameraController == null ||
              !_cameraController!.value.isInitialized)) {
        await _initCamera();
        if (!mounted) return;
        if (_cameraController == null ||
            !_cameraController!.value.isInitialized) {
          TopToast.show(
            context,
            _cameraError ?? 'Kamera belum siap. Periksa izin kamera di Setelan.',
          );
          if (_cameraError != null && _cameraError!.contains('Izin')) {
            await AlarmService.openAppSettings();
          }
          return;
        }
        // Tampilkan live preview wajah dulu setelah kamera siap.
        return;
      }

      final path = await CameraService.capturePhoto(_cameraController);
      if (!mounted) return;
      if (CameraService.isSupportedPlatform && path == null) {
        TopToast.show(context, 'Gagal mengambil selfie. Coba lagi.');
        return;
      }

      if (CameraService.isSupportedPlatform && path != null) {
        setState(() => _isVerifying = true);
        final verification = await MlkitService.verifySelfie(path);
        if (!mounted) return;
        setState(() => _isVerifying = false);

        if (!verification.verified) {
          TopToast.show(context, verification.message);
          return;
        }
      }

      setState(() {
        _capturedPhotoPath = path;
        _isCaptured = true;
      });
      return;
    }

    await _cameraController?.dispose();
    _cameraController = null;
    if (!mounted) return;
    if (widget.onCompleted != null) {
      widget.onCompleted!();
    } else {
      Navigator.pop(context, true);
    }
  }

  void _handleRetake() {
    setState(() {
      _capturedPhotoPath = null;
      _isCaptured = false;
    });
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
                          'Senyum dulu, yuk!',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Posisikan wajah di dalam oval. Pastikan ruangan cukup terang.',
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.45,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 18),
                        _buildViewfinderCard(),
                        const SizedBox(height: 16),
                        _buildNoteCard(),
                        const SizedBox(height: 16),
                        _buildPrivacyRow(),
                        const Spacer(),
                        const SizedBox(height: 20),
                        _buildBottomButton(),
                        if (_isCaptured) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: _handleRetake,
                              child: const Text(
                                'Foto ulang',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _mutedText,
                                ),
                              ),
                            ),
                          ),
                        ],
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

  Widget _buildViewfinderCard() {
    final hasCamera =
        _cameraController != null && _cameraController!.value.isInitialized;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: _inkDark,
        borderRadius: BorderRadius.circular(24),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (_capturedPhotoPath != null)
            Positioned.fill(
              child: Image.file(
                File(_capturedPhotoPath!),
                fit: BoxFit.cover,
              ),
            )
          else if (hasCamera)
            Positioned.fill(
              child: CameraService.buildProportionalPreview(_cameraController!),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
            child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: _statusGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                'KAMERA DEPAN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.9,
                  color: Color(0xFFCBD5E1),
                ),
              ),
              const Spacer(),
              if (_isCaptured)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: _statusGreen.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.check_circle_rounded,
                        size: 13,
                        color: _statusGreen,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'Terverifikasi',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _statusGreen,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 146,
            height: 178,
            child: CustomPaint(
              painter: _DashedOvalFacePainter(
                ovalColor: _isCaptured ? _statusGreen : _guideYellow,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _isCaptured
                ? 'Wajah terdeteksi · senyum terverifikasi'
                : 'Panduan posisi wajah',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: _isCaptured ? _statusGreen : const Color(0xFFCBD5E1),
            ),
          ),
        ],
      ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: _noteBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Lepas penutup wajah',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Lihat kamera, lalu ketuk Ambil selfie.',
            style: TextStyle(
              fontSize: 13,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrivacyRow() {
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
              'Foto hanya untuk verifikasi tantangan.',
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

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isVerifying ? null : _handleCaptureOrComplete,
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: Text(
          _isVerifying
              ? 'Memeriksa wajah...'
              : (_isCaptured ? 'Selesaikan tantangan' : 'Ambil selfie'),
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Menggambar panduan oval putus-putus kuning & ekspresi wajah tersenyum minimalis.
class _DashedOvalFacePainter extends CustomPainter {
  final Color ovalColor;

  const _DashedOvalFacePainter({required this.ovalColor});

  @override
  void paint(Canvas canvas, Size size) {
    final ovalPaint = Paint()
      ..color = ovalColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final ovalPath = Path()
      ..addOval(Rect.fromLTWH(2, 2, size.width - 4, size.height - 4));

    const dashLength = 7.0;
    const gapLength = 7.0;
    for (final metric in ovalPath.computeMetrics()) {
      double distance = 0;
      while (distance < metric.length) {
        final next = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), ovalPaint);
        distance += dashLength + gapLength;
      }
    }

    // Ekspresi wajah tersenyum minimalis di dalam oval
    final facePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round;

    final cx = size.width * 0.5;
    final eyeY = size.height * 0.44;
    const eyeHalfWidth = 6.0;
    const eyeOffsetX = 22.0;

    // Mata kiri & kanan (garis horizontal pendek)
    canvas.drawLine(
      Offset(cx - eyeOffsetX - eyeHalfWidth, eyeY),
      Offset(cx - eyeOffsetX + eyeHalfWidth, eyeY),
      facePaint,
    );
    canvas.drawLine(
      Offset(cx + eyeOffsetX - eyeHalfWidth, eyeY),
      Offset(cx + eyeOffsetX + eyeHalfWidth, eyeY),
      facePaint,
    );

    // Mulut tersenyum
    canvas.drawArc(
      Rect.fromCenter(
        center: Offset(cx, size.height * 0.54),
        width: 34,
        height: 24,
      ),
      0.2,
      math.pi - 0.4,
      false,
      facePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _DashedOvalFacePainter oldDelegate) =>
      oldDelegate.ovalColor != ovalColor;
}
