// ═══════════════════════════════════════════════════════════════
// Camera Service — BangunYuk
// PERAN : System & Logic Developer (Anggota 3) - Flow 2
// FUNGSI: Inisialisasi kamera belakang/depan dan tangkap foto
//         verifikasi tantangan ke direktori cache sementara.
// ═══════════════════════════════════════════════════════════════

import 'dart:io' show Platform;
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class CameraInitResult {
  final CameraController? controller;
  final String? errorMessage;

  const CameraInitResult({this.controller, this.errorMessage});
}

class CameraService {
  CameraService._();

  static bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  /// Menginisialisasi [CameraController] untuk arah lensa tertentu.
  static Future<CameraInitResult> initController(
    CameraLensDirection direction, {
    ResolutionPreset resolution = ResolutionPreset.medium,
    ImageFormatGroup? imageFormatGroup,
  }) async {
    if (!isSupportedPlatform) {
      return const CameraInitResult();
    }

    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        return const CameraInitResult(
          errorMessage: 'Kamera tidak ditemukan di perangkat ini.',
        );
      }

      final selected = cameras.firstWhere(
        (c) => c.lensDirection == direction,
        orElse: () => cameras.first,
      );

      final controller = CameraController(
        selected,
        resolution,
        enableAudio: false,
        imageFormatGroup: imageFormatGroup,
      );
      await controller.initialize();
      return CameraInitResult(controller: controller);
    } on CameraException catch (e) {
      debugPrint('CameraService.initController CameraException: ${e.code}');
      if (e.code == 'CameraAccessDenied' ||
          e.code == 'CameraAccessDeniedWithoutPrompt') {
        return const CameraInitResult(
          errorMessage: 'Izin kamera ditolak. Aktifkan izin kamera di Setelan HP.',
        );
      }
      return CameraInitResult(
        errorMessage: 'Gagal membuka kamera (${e.description ?? e.code}).',
      );
    } catch (e) {
      debugPrint('CameraService.initController error: $e');
      return const CameraInitResult(
        errorMessage: 'Kamera gagal diinisialisasi.',
      );
    }
  }

  /// Menampilkan [CameraPreview] dengan rasio aspek alami (tidak melebar/gepeng).
  static Widget buildProportionalPreview(CameraController controller) {
    final aspect = controller.value.aspectRatio;
    return ClipRect(
      child: FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: 100,
          height: 100 * aspect,
          child: CameraPreview(controller),
        ),
      ),
    );
  }

  /// Mengambil foto dan menyimpannya sementara ke cache oleh plugin camera.
  static Future<String?> capturePhoto(CameraController? controller) async {
    if (controller == null || !controller.value.isInitialized) return null;
    if (controller.value.isTakingPicture) return null;

    try {
      final file = await controller.takePicture();
      return file.path;
    } catch (e) {
      debugPrint('CameraService.capturePhoto error: $e');
      return null;
    }
  }
}
