import 'dart:io';
import 'package:camera/camera.dart';
import 'package:material_ui/material_ui.dart';
import '../services/alarm_service.dart';
import '../services/camera_service.dart';
import '../services/mlkit_service.dart';
import '../services/top_toast.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// PhotoObjectChallengeScreen (11 · Foto objek)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan foto objek (viewfinder preview, bingkai panduan,
//         simulasi pengambilan foto lokal, dan tombol aksi).
//         Tidak ada integrasi kamera backend, storage, atau alarm.
// ═══════════════════════════════════════════════════════════════

class PhotoObjectChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final String targetObject;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const PhotoObjectChallengeScreen({
    super.key,
    this.challengeIndex = 1,
    this.totalChallenges = 1,
    this.targetObject = 'gelas',
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<PhotoObjectChallengeScreen> createState() =>
      _PhotoObjectChallengeScreenState();
}

class _PhotoObjectChallengeScreenState
    extends State<PhotoObjectChallengeScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _statusGreen = Color(0xFF22C55E);
  static const Color _guideYellow = Color(0xFFF4C542);
  static const Color _noteBg = Color(0xFFFFF0D8);

  bool _isCaptured = false;
  bool _isVerifying = false;
  late String _currentTargetObject;
  CameraController? _cameraController;
  String? _capturedPhotoPath;
  String? _cameraError;

  @override
  void initState() {
    super.initState();
    _currentTargetObject = widget.targetObject;
    _initCamera();
  }

  Future<void> _initCamera() async {
    var result = await CameraService.initController(CameraLensDirection.back);
    if (CameraService.isSupportedPlatform &&
        result.controller == null &&
        mounted) {
      await Future.delayed(const Duration(milliseconds: 350));
      if (!mounted) return;
      result = await CameraService.initController(CameraLensDirection.back);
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
        // Tampilkan live preview dulu setelah kamera siap.
        return;
      }

      final path = await CameraService.capturePhoto(_cameraController);
      if (!mounted) return;
      if (CameraService.isSupportedPlatform && path == null) {
        TopToast.show(context, 'Gagal mengambil foto. Coba lagi.');
        return;
      }

      if (CameraService.isSupportedPlatform && path != null) {
        setState(() => _isVerifying = true);
        final verification =
            await MlkitService.verifyObject(path, _currentTargetObject);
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

  void _handleSwitchTargetObject() {
    const options = MlkitService.availableTargetObjects;
    final currentIndex =
        options.indexOf(_currentTargetObject.trim().toLowerCase());
    final nextIndex = (currentIndex + 1) % options.length;
    setState(() {
      _currentTargetObject = options[nextIndex];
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
                        Text(
                          'Cari $_currentTargetObject di sekitarmu.',
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Arahkan kamera belakang ke $_currentTargetObject. Seluruh objek harus terlihat.',
                          style: const TextStyle(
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
                        if (!_isCaptured) ...[
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed:
                                  _isVerifying ? null : _handleSwitchTargetObject,
                              child: const Text(
                                'Barang tidak ada? Ganti objek lain',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _mutedText,
                                ),
                              ),
                            ),
                          ),
                        ],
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
                'KAMERA BELAKANG',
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
            width: 176,
            height: 164,
            child: CustomPaint(
              painter: _CornerBracketPainter(
                color: _isCaptured ? _statusGreen : _guideYellow,
              ),
              child: const Center(
                child: _GlassOutlineIcon(size: 76),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _isCaptured
                ? 'Objek terdeteksi: $_currentTargetObject'
                : 'Panduan objek: $_currentTargetObject',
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Benda nyata, bukan foto layar',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Ambil foto saat $_currentTargetObject berada di dalam bingkai.',
            style: const TextStyle(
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
              ? 'Memeriksa objek...'
              : (_isCaptured ? 'Selesaikan tantangan' : 'Ambil foto'),
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Bingkai sudut kuning di keempat sudut area viewfinder.
class _CornerBracketPainter extends CustomPainter {
  final Color color;

  const _CornerBracketPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    const len = 34.0;
    final w = size.width;
    final h = size.height;

    // Kiri atas
    canvas.drawPath(
      Path()
        ..moveTo(0, len)
        ..lineTo(0, 0)
        ..lineTo(len, 0),
      paint,
    );

    // Kanan atas
    canvas.drawPath(
      Path()
        ..moveTo(w - len, 0)
        ..lineTo(w, 0)
        ..lineTo(w, len),
      paint,
    );

    // Kiri bawah
    canvas.drawPath(
      Path()
        ..moveTo(0, h - len)
        ..lineTo(0, h)
        ..lineTo(len, h),
      paint,
    );

    // Kanan bawah
    canvas.drawPath(
      Path()
        ..moveTo(w - len, h)
        ..lineTo(w, h)
        ..lineTo(w, h - len),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _CornerBracketPainter oldDelegate) =>
      oldDelegate.color != color;
}

/// Ilustrasi garis gelas sesuai mockup Figma 11.
class _GlassOutlineIcon extends StatelessWidget {
  final double size;

  const _GlassOutlineIcon({this.size = 76});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: const CustomPaint(
        painter: _GlassOutlinePainter(),
      ),
    );
  }
}

class _GlassOutlinePainter extends CustomPainter {
  const _GlassOutlinePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;

    final topLeftX = w * 0.24;
    final topRightX = w * 0.76;
    final bottomLeftX = w * 0.32;
    final bottomRightX = w * 0.68;
    final topY = h * 0.14;
    final bottomY = h * 0.86;

    // Sisi kiri, alas melengkung, dan sisi kanan gelas
    final bodyPath = Path()
      ..moveTo(topLeftX, topY)
      ..lineTo(bottomLeftX, bottomY)
      ..quadraticBezierTo(w * 0.5, h * 0.93, bottomRightX, bottomY)
      ..lineTo(topRightX, topY);
    canvas.drawPath(bodyPath, stroke);

    // Bibir atas melengkung & garis alas datar bagian dalam
    final rimPath = Path()
      ..moveTo(topLeftX, topY)
      ..quadraticBezierTo(w * 0.5, h * 0.25, topRightX, topY);
    canvas.drawPath(rimPath, stroke);

    canvas.drawLine(
      Offset(bottomLeftX, bottomY),
      Offset(bottomRightX, bottomY),
      stroke,
    );

    // Garis permukaan air di dalam gelas
    final waterY = h * 0.37;
    final t = (waterY - topY) / (bottomY - topY);
    final waterLeftX = topLeftX + (bottomLeftX - topLeftX) * t;
    final waterRightX = topRightX + (bottomRightX - topRightX) * t;
    canvas.drawLine(
      Offset(waterLeftX, waterY),
      Offset(waterRightX, waterY),
      stroke,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
