import 'dart:io';
import 'package:flutter/material.dart';
import '../models/wake_history.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';
import '../services/top_toast.dart';
import '../theme.dart';
import 'settings_screen.dart';

// ═══════════════════════════════════════════════════════════════
// ProfileScreen (16 · Profil)
//
// PERAN : Frontend (Anggota 2) & System Logic (Anggota 3) - Flow 3
// FUNGSI: Mengatur nama sapaan lokal, melihat ringkasan streak,
//         cadangan data offline (ekspor/impor JSON & reset data),
//         panduan FAQ, serta navigasi ke Pengaturan.
// ═══════════════════════════════════════════════════════════════

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _bannerBg = Color(0xFFFFEFE0);

  String _name = 'Sobat Pagi';
  int _streakDays = 0;
  int _totalWakeCount = 0;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    final profile = await StorageService.loadProfile();
    final history = await StorageService.loadWakeHistory();
    if (!mounted) return;
    setState(() {
      _name = profile.name;
      _streakDays =
          history.isEmpty ? 0 : StorageService.getCurrentStreak(history);
      _totalWakeCount =
          history.isEmpty ? 0 : StorageService.getTotalSuccessDays(history);
    });
  }

  void _showFeedbackSnackBar(String message) {
    if (!mounted) return;
    TopToast.show(context, message);
  }

  Future<void> _showEditProfileDialog() async {
    final nameController = TextEditingController(text: _name);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Edit nama sapaan',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: TextField(
          controller: nameController,
          decoration: const InputDecoration(
            labelText: 'Nama panggilan',
            hintText: 'Contoh: Budi',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              FocusScope.of(ctx).unfocus();
              Navigator.pop(ctx);
            },
            child: const Text(
              'Batal',
              style: TextStyle(color: _mutedText),
            ),
          ),
          TextButton(
            onPressed: () async {
              final nextName = nameController.text.trim();
              FocusScope.of(ctx).unfocus();
              if (nextName.isNotEmpty) {
                setState(() => _name = nextName);
                await StorageService.saveProfile(UserProfile(name: _name));
              }
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              _showFeedbackSnackBar('Nama sapaan disimpan.');
            },
            child: const Text(
              'Simpan',
              style: TextStyle(
                color: Color(0xFFFF8A34),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    // Tunda dispose agar animasi tutup dialog & EditableText selesai melepas dependensi.
    Future<void>.delayed(
      const Duration(milliseconds: 300),
      nameController.dispose,
    );
  }

  Future<void> _showBackupAndDataSheet() async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  'Cadangan & Data Lokal',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: _inkDark,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.upload_file_rounded, color: _inkDark),
                title: const Text('Ekspor cadangan (.json)'),
                subtitle: const Text(
                    'Simpan semua data sebagai file .json'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handleExportBackup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_rounded, color: _inkDark),
                title: const Text('Impor cadangan (.json)'),
                subtitle: const Text(
                    'Pilih file .json untuk memulihkan data'),
                onTap: () async {
                  Navigator.pop(ctx);
                  await _handleImportBackup();
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline_rounded,
                    color: Color(0xFFDC2626)),
                title: const Text(
                  'Reset semua data lokal',
                  style: TextStyle(color: Color(0xFFDC2626)),
                ),
                subtitle: const Text(
                    'Hapus semua alarm, riwayat, pengaturan, dan profil'),
                onTap: () {
                  Navigator.pop(ctx);
                  _showResetDataDialog();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleExportBackup() async {
    final jsonText = await StorageService.exportBackupJson();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final fileName = 'bangunyuk_backup_$stamp.json';

    final pickedUri = await AlarmService.exportBackupFilePicker(
      fileName: fileName,
      content: jsonText,
    );
    if (!mounted) return;
    if (pickedUri != null) {
      _showFeedbackSnackBar('File cadangan .json berhasil disimpan.');
      return;
    }

    final savedPath = await StorageService.exportBackupToFile();
    if (!mounted) return;
    if (savedPath != null) {
      _showFeedbackSnackBar('File cadangan disimpan di $savedPath');
    }
  }

  Future<void> _handleImportBackup() async {
    if (Platform.isAndroid) {
      final raw = await AlarmService.importBackupFilePicker();
      if (!mounted) return;
      if (raw == null || raw.trim().isEmpty) return;

      final ok = await StorageService.importBackupJson(raw);
      if (!mounted) return;
      if (ok) {
        await _loadProfileData();
        _showFeedbackSnackBar('Data berhasil dipulihkan dari file .json.');
      } else {
        _showFeedbackSnackBar('File cadangan .json tidak valid.');
      }
      return;
    }
    await _showImportBackupDialog();
  }

  Future<void> _showImportBackupDialog() async {
    final inputController = TextEditingController();

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Impor cadangan',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: TextField(
          controller: inputController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Masukkan path file .json',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: _mutedText)),
          ),
          TextButton(
            onPressed: () async {
              var raw = inputController.text.trim();
              if (raw.isEmpty) return;

              if (!raw.startsWith('{')) {
                final file = File(raw);
                if (await file.exists()) {
                  raw = await file.readAsString();
                }
              }

              final ok = await StorageService.importBackupJson(raw);
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              if (ok) {
                await _loadProfileData();
                _showFeedbackSnackBar('Data cadangan berhasil dipulihkan.');
              } else {
                _showFeedbackSnackBar('Format cadangan JSON tidak valid.');
              }
            },
            child: const Text(
              'Impor',
              style: TextStyle(
                color: Color(0xFFFF8A34),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );

    Future<void>.delayed(
      const Duration(milliseconds: 300),
      inputController.dispose,
    );
  }

  Future<void> _showHelpDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Panduan BangunYuk',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '1. Agar alarm berbunyi saat layar mati',
                style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
              ),
              SizedBox(height: 4),
              Text(
                'Izinkan Notifikasi, Alarm & pengingat, dan nonaktifkan optimasi baterai untuk BangunYuk di setelan HP.',
                style: TextStyle(fontSize: 13, color: _mutedText),
              ),
              SizedBox(height: 12),
              Text(
                '2. Cara kerja tantangan & streak',
                style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
              ),
              SizedBox(height: 4),
              Text(
                'Selesaikan semua misi saat alarm berbunyi agar suara berhenti otomatis dan streak harianmu bertambah.',
                style: TextStyle(fontSize: 13, color: _mutedText),
              ),
              SizedBox(height: 12),
              Text(
                '3. Cadangan offline',
                style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
              ),
              SizedBox(height: 4),
              Text(
                'Gunakan menu Privasi & cadangan data untuk ekspor/impor data dalam format file .json tanpa akun online.',
                style: TextStyle(fontSize: 13, color: _mutedText),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Mengerti',
              style: TextStyle(
                color: Color(0xFFFF8A34),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showResetDataDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Reset semua data?',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: const Text(
          'Semua alarm, riwayat bangun, streak, pengaturan, dan nama sapaan akan dihapus dari perangkat ini.',
          style: TextStyle(color: _mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text(
              'Batal',
              style: TextStyle(color: _mutedText),
            ),
          ),
          TextButton(
            onPressed: () async {
              await StorageService.clearAllData();
              if (!ctx.mounted) return;
              Navigator.pop(ctx);
              await _loadProfileData();
              _showFeedbackSnackBar('Semua data lokal telah direset.');
            },
            child: const Text(
              'Reset',
              style: TextStyle(
                color: Color(0xFFDC2626),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Profil',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: _inkDark,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 18),
              _buildProfileHeroCard(),
              const SizedBox(height: 14),
              _buildMetricRow(),
              const SizedBox(height: 16),
              _buildMenuCard(),
              const SizedBox(height: 16),
              _buildMotivationBanner(),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileHeroCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.wb_sunny_outlined,
              size: 32,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            _name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _inkDark,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Penyimpanan lokal · Offline',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow() {
    return Row(
      children: [
        Expanded(
          child: _buildMetricCard(
            value: '$_streakDays hari',
            label: 'Streak saat ini',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            value: '$_totalWakeCount kali',
            label: 'Berhasil bangun',
          ),
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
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
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _inkDark,
              letterSpacing: -0.3,
            ),
          ),
          const SizedBox(height: 4),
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

  Widget _buildMenuCard() {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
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
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _buildMenuItem(
              icon: Icons.person_outline_rounded,
              title: 'Edit profil',
              subtitle: 'Ubah nama sapaan',
              onTap: _showEditProfileDialog,
            ),
            _buildMenuItem(
              icon: Icons.wb_sunny_outlined,
              title: 'Pengaturan',
              subtitle: 'Alarm, notifikasi, dan izin',
              onTap: () async {
                final saved = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
                if (saved == true && mounted) {
                  TopToast.show(context, 'Pengaturan disimpan.');
                }
              },
            ),
            _buildMenuItem(
              icon: Icons.shield_outlined,
              title: 'Privasi & cadangan data',
              subtitle: 'Ekspor, impor, dan reset data',
              onTap: _showBackupAndDataSheet,
            ),
            _buildMenuItem(
              icon: Icons.help_outline_rounded,
              title: 'Bantuan',
              subtitle: 'Panduan & pertanyaan umum',
              onTap: _showHelpDialog,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: _inkDark),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: _inkDark,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: _mutedText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 22,
              color: _inkDark,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMotivationBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: _bannerBg,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Bukan sekadar bangun pagi.',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          SizedBox(height: 4),
          Text(
            'Bangun kebiasaan yang lebih baik.',
            style: TextStyle(
              fontSize: 13,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }
}
