import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// SettingsScreen (17 · Pengaturan)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 3
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         halaman pengaturan (nada, volume, durasi snooze,
//         pengingat malam, status izin, dan tombol simpan lokal).
//         Tidak ada integrasi StorageService / backend di sini.
// ═══════════════════════════════════════════════════════════════

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _noteBg = Color(0xFFFFEFE0);
  static const Color _trackInactive = Color(0xFFEAE2D6);

  String _selectedTone = 'Pagi ceria';
  double _alarmVolume = 0.8;
  String _snoozeOption = '5 menit · maksimal 3 kali';
  bool _nightReminderEnabled = true;

  static const List<String> _toneOptions = [
    'Pagi ceria',
    'Mentari lembut',
    'Kicau burung',
  ];

  static const List<String> _snoozeOptions = [
    '5 menit · maksimal 3 kali',
    '10 menit · maksimal 2 kali',
    '3 menit · maksimal 3 kali',
  ];

  void _showSnackBar(String message) {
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

  Future<void> _pickOption({
    required String title,
    required List<String> options,
    required String currentValue,
    required ValueChanged<String> onSelected,
  }) async {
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
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: _inkDark,
                  ),
                ),
              ),
              ...options.map(
                (option) => ListTile(
                  title: Text(
                    option,
                    style: TextStyle(
                      fontWeight: option == currentValue
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: _inkDark,
                    ),
                  ),
                  trailing: option == currentValue
                      ? const Icon(Icons.check_rounded, color: _ctaOrange)
                      : null,
                  onTap: () {
                    onSelected(option);
                    Navigator.pop(ctx);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                      const SizedBox(height: 8),
                      const Text(
                        'Pagi yang nyaman, sesuai caramu.',
                        style: TextStyle(
                          fontSize: 14,
                          color: _mutedText,
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildAlarmSoundCard(),
                      const SizedBox(height: 16),
                      _buildPermissionsReminderCard(),
                      const SizedBox(height: 16),
                      _buildNoteCard(),
                      const SizedBox(height: 14),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 4),
                        child: Text(
                          'BangunYuk v1.0.0',
                          style: TextStyle(
                            fontSize: 12,
                            color: _mutedText,
                          ),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 18),
                      _buildSaveButton(),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      children: [
        InkWell(
          onTap: () => Navigator.pop(context),
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.all(6),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 19,
              color: _inkDark,
            ),
          ),
        ),
        const SizedBox(width: 8),
        const Text(
          'Pengaturan',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w800,
            color: _inkDark,
            letterSpacing: -0.4,
          ),
        ),
      ],
    );
  }

  Widget _buildAlarmSoundCard() {
    final volumePercent = (_alarmVolume * 100).round();

    return _buildSectionCard(
      sectionTitle: 'ALARM & SUARA',
      children: [
        _buildChevronRow(
          icon: Icons.wb_sunny_outlined,
          title: 'Nada default',
          subtitle: _selectedTone,
          onTap: () => _pickOption(
            title: 'Pilih nada default',
            options: _toneOptions,
            currentValue: _selectedTone,
            onSelected: (val) => setState(() => _selectedTone = val),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const Icon(
              Icons.notifications_none_rounded,
              size: 22,
              color: _inkDark,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Text(
                        'Volume alarm',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                          color: _inkDark,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        '$volumePercent%',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _mutedText,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 6,
                      activeTrackColor: _ctaOrange,
                      inactiveTrackColor: _trackInactive,
                      thumbColor: _ctaOrange,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 12,
                      ),
                      trackShape: const RoundedRectSliderTrackShape(),
                    ),
                    child: Slider(
                      value: _alarmVolume,
                      min: 0.1,
                      max: 1.0,
                      onChanged: (val) => setState(() => _alarmVolume = val),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _buildChevronRow(
          icon: Icons.access_time_rounded,
          title: 'Durasi snooze',
          subtitle: _snoozeOption,
          onTap: () => _pickOption(
            title: 'Pilih durasi snooze',
            options: _snoozeOptions,
            currentValue: _snoozeOption,
            onSelected: (val) => setState(() => _snoozeOption = val),
          ),
        ),
      ],
    );
  }

  Widget _buildPermissionsReminderCard() {
    return _buildSectionCard(
      sectionTitle: 'IZIN & PENGINGAT',
      children: [
        Row(
          children: [
            const Icon(
              Icons.notifications_none_rounded,
              size: 22,
              color: _inkDark,
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Pengingat malam',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: _inkDark,
                    ),
                  ),
                  SizedBox(height: 2),
                  Text(
                    'Siap-siap tidur pukul 22.00',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: _mutedText,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _nightReminderEnabled,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.activeGreen,
              onChanged: (val) {
                setState(() {
                  _nightReminderEnabled = val;
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildChevronRow(
          icon: Icons.camera_alt_outlined,
          title: 'Izin kamera',
          subtitle: 'Diizinkan · depan & belakang',
          onTap: () => _showSnackBar('Status izin kamera: Diizinkan.'),
        ),
        const SizedBox(height: 16),
        _buildChevronRow(
          icon: Icons.shield_outlined,
          title: 'Izin sensor gerak',
          subtitle: 'Diizinkan',
          onTap: () => _showSnackBar('Status izin sensor gerak: Diizinkan.'),
        ),
      ],
    );
  }

  Widget _buildSectionCard({
    required String sectionTitle,
    required List<Widget> children,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            sectionTitle,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: _mutedText,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _buildChevronRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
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
                      fontSize: 14.5,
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
            'Agar alarm selalu siap',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
              color: _inkDark,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Aktifkan izin notifikasi dan pengecualian optimasi baterai di pengaturan perangkat.',
            style: TextStyle(
              fontSize: 12.5,
              height: 1.45,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: () {
          _showSnackBar('Pengaturan lokal disimpan.');
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: _inkDark,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: const Text(
          'Simpan pengaturan',
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
