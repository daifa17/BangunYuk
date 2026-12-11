import 'package:material_ui/material_ui.dart';
import '../theme.dart';
import 'settings_screen.dart';

// ═══════════════════════════════════════════════════════════════
// ProfileScreen (16 · Profil)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 3
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         halaman profil (kartu profil, ringkasan metrik, menu
//         navigasi lokal, banner motivasi, dan aksi keluar akun).
//         Tidak ada integrasi StorageService / backend di sini.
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

  String _name = 'Naya Putri';
  String _email = 'naya.putri@email.com';

  void _showFeedbackSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
    );
  }

  Future<void> _showEditProfileDialog() async {
    final nameController = TextEditingController(text: _name);
    final emailController = TextEditingController(text: _email);

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Edit profil',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(labelText: 'Nama'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: emailController,
              decoration: const InputDecoration(labelText: 'Email'),
            ),
          ],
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
            onPressed: () {
              final nextName = nameController.text.trim();
              final nextEmail = emailController.text.trim();
              setState(() {
                if (nextName.isNotEmpty) _name = nextName;
                if (nextEmail.isNotEmpty) _email = nextEmail;
              });
              Navigator.pop(ctx);
              _showFeedbackSnackBar('Profil lokal diperbarui.');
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

    nameController.dispose();
    emailController.dispose();
  }

  Future<void> _showLogoutDialog() async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(20)),
        ),
        title: const Text(
          'Keluar akun?',
          style: TextStyle(fontWeight: FontWeight.w700, color: _inkDark),
        ),
        content: const Text(
          'Sesi preview akun lokal akan ditutup sementara.',
          style: TextStyle(color: _mutedText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: _mutedText)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _showFeedbackSnackBar('Berhasil keluar dari sesi akun lokal.');
            },
            child: const Text(
              'Keluar',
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
              const SizedBox(height: 18),
              _buildLogoutAction(),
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
          Text(
            _email,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF4B4228),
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
            value: '7 hari',
            label: 'Streak saat ini',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildMetricCard(
            value: '24 kali',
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
        children: [
          _buildMenuItem(
            icon: Icons.person_outline_rounded,
            title: 'Edit profil',
            subtitle: 'Nama, email, dan avatar',
            onTap: _showEditProfileDialog,
          ),
          _buildMenuItem(
            icon: Icons.wb_sunny_outlined,
            title: 'Pengaturan',
            subtitle: 'Alarm, notifikasi, dan izin',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          _buildMenuItem(
            icon: Icons.shield_outlined,
            title: 'Privasi & keamanan',
            subtitle: 'Kelola data tantangan',
            onTap: () => _showFeedbackSnackBar(
              'Data tantangan tersimpan aman secara lokal di perangkat.',
            ),
          ),
          _buildMenuItem(
            icon: Icons.wb_sunny_outlined,
            title: 'Bantuan',
            subtitle: 'Panduan & pertanyaan umum',
            onTap: () => _showFeedbackSnackBar(
              'Panduan penggunaan BangunYuk siap membantu pagimu.',
            ),
          ),
        ],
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

  Widget _buildLogoutAction() {
    return InkWell(
      onTap: _showLogoutDialog,
      borderRadius: BorderRadius.circular(10),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.logout_rounded,
              size: 20,
              color: _inkDark,
            ),
            SizedBox(width: 12),
            Text(
              'Keluar akun',
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w500,
                color: _mutedText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
