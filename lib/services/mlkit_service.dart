// ═══════════════════════════════════════════════════════════════
// ML Kit Service — BangunYuk
// PERAN : System & Logic Developer (Anggota 3) - Flow 2
// FUNGSI: Verifikasi wajah (Selfie), verifikasi objek (Foto Objek),
//         dan pelacakan posisi wajah real-time untuk Lompat.
// ═══════════════════════════════════════════════════════════════

import 'dart:io' show Platform;
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_image_labeling/google_mlkit_image_labeling.dart';

class MlkitVerificationResult {
  final bool verified;
  final String message;

  const MlkitVerificationResult({
    required this.verified,
    required this.message,
  });
}

class MlkitService {
  MlkitService._();

  static const List<String> availableTargetObjects = [
    'gelas',
    'botol',
    'bantal',
    'kursi',
    'buku',
  ];

  static const Map<String, List<String>> _objectSynonyms = {
    'gelas': [
      'cup',
      'mug',
      'glass',
      'coffee cup',
      'teacup',
      'tumbler',
      'goblet',
      'tableware',
      'drinkware',
    ],
    'botol': [
      'bottle',
      'water bottle',
      'wine bottle',
      'flask',
      'tumbler',
      'tableware',
      'drinkware',
    ],
    'bantal': [
      'pillow',
      'cushion',
    ],
    'kursi': [
      'chair',
      'armchair',
      'office chair',
    ],
    'buku': [
      'book',
      'notebook',
      'novel',
      'textbook',
    ],
  };

  /// Memverifikasi foto selfie menggunakan ML Kit Face Detection.
  static Future<MlkitVerificationResult> verifySelfie(String imagePath) async {
    final detector = FaceDetector(
      options: FaceDetectorOptions(
        enableClassification: true,
        performanceMode: FaceDetectorMode.accurate,
        minFaceSize: 0.2,
      ),
    );

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final faces = await detector.processImage(inputImage);

      if (faces.isEmpty) {
        return const MlkitVerificationResult(
          verified: false,
          message:
              'Wajah tidak terdeteksi. Pastikan seluruh wajah terlihat jelas dan cukup cahaya.',
        );
      }

      final face = faces.first;
      final leftEye = face.leftEyeOpenProbability;
      final rightEye = face.rightEyeOpenProbability;

      if (leftEye == null || rightEye == null) {
        return const MlkitVerificationResult(
          verified: false,
          message:
              'Posisikan seluruh wajah di dalam oval agar mata terlihat jelas.',
        );
      }

      if (leftEye < 0.4 || rightEye < 0.4) {
        return const MlkitVerificationResult(
          verified: false,
          message: 'Mata masih terpejam! Buka mata dan lihat ke kamera.',
        );
      }

      return const MlkitVerificationResult(
        verified: true,
        message: 'Wajah terdeteksi · verifikasi berhasil',
      );
    } catch (e) {
      debugPrint('MlkitService.verifySelfie error: $e');
      return const MlkitVerificationResult(
        verified: false,
        message: 'Gagal memproses foto selfie. Coba ambil ulang.',
      );
    } finally {
      await detector.close();
    }
  }

  /// Memverifikasi foto objek menggunakan ML Kit Image Labeling.
  static Future<MlkitVerificationResult> verifyObject(
    String imagePath,
    String targetObject,
  ) async {
    final labeler = ImageLabeler(
      options: ImageLabelerOptions(confidenceThreshold: 0.58),
    );

    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      final labels = await labeler.processImage(inputImage);

      if (labels.isEmpty) {
        return MlkitVerificationResult(
          verified: false,
          message:
              'Objek "$targetObject" belum terdeteksi. Pastikan ruangan cukup terang.',
        );
      }

      final key = targetObject.trim().toLowerCase();
      final synonyms = _objectSynonyms[key] ?? [key];

      for (final label in labels) {
        final text = label.label.trim().toLowerCase();
        final words = text.split(RegExp(r'\s+'));
        final matched = synonyms.any((s) => text == s || words.contains(s));
        if (matched) {
          return MlkitVerificationResult(
            verified: true,
            message: 'Objek terdeteksi: $targetObject (${label.label})',
          );
        }
      }

      final seen = labels.take(2).map((l) => l.label).join(', ');
      return MlkitVerificationResult(
        verified: false,
        message:
            'Belum terlihat $targetObject (terdeteksi: $seen). Arahkan ulang atau ganti objek.',
      );
    } catch (e) {
      debugPrint('MlkitService.verifyObject error: $e');
      return const MlkitVerificationResult(
        verified: false,
        message: 'Gagal memverifikasi objek. Coba ambil ulang.',
      );
    } finally {
      await labeler.close();
    }
  }

  /// Membuat [FaceDetector] ringan untuk pelacakan lompatan real-time.
  static FaceDetector createFastFaceDetector() {
    return FaceDetector(
      options: FaceDetectorOptions(
        performanceMode: FaceDetectorMode.fast,
        minFaceSize: 0.12,
      ),
    );
  }

  /// Mengembalikan posisi vertikal tengah wajah ternormalisasi (0.0 atas .. 1.0 bawah),
  /// atau `null` jika tidak ada wajah terdeteksi pada frame.
  static Future<double?> detectFaceCenterY(
    FaceDetector detector,
    CameraImage image,
    CameraDescription camera,
  ) async {
    try {
      final inputImage = _cameraImageToInputImage(image, camera);
      if (inputImage == null) return null;

      final faces = await detector.processImage(inputImage);
      if (faces.isEmpty) return null;

      final box = faces.first.boundingBox;
      final isRotated = camera.sensorOrientation == 90 ||
          camera.sensorOrientation == 270;
      final frameHeight =
          (isRotated ? image.width : image.height).toDouble();
      if (frameHeight <= 0) return null;

      final centerY = (box.top + box.height / 2) / frameHeight;
      return centerY.clamp(0.0, 1.0);
    } catch (_) {
      return null;
    }
  }

  static InputImage? _cameraImageToInputImage(
    CameraImage image,
    CameraDescription camera,
  ) {
    final rotation =
        InputImageRotationValue.fromRawValue(camera.sensorOrientation);
    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(image.format.raw);
    if (format == null) return null;

    if (Platform.isAndroid &&
        format != InputImageFormat.nv21 &&
        format != InputImageFormat.yuv_420_888) {
      return null;
    }
    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }

    if (image.planes.isEmpty) return null;
    final plane = image.planes.first;

    final bytes = image.planes.length == 1
        ? plane.bytes
        : _concatenatePlanes(image.planes);

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: image.planes.length == 1 ? format : InputImageFormat.nv21,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  static Uint8List _concatenatePlanes(List<Plane> planes) {
    final allBytes = WriteBuffer();
    for (final plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }
}
