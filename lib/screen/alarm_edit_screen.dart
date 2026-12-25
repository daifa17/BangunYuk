import 'package:flutter/material.dart';
import '../models/alarm.dart';
import '../services/alarm_service.dart';
import '../services/storage_service.dart';
import '../theme.dart';
import 'challenge_selection_screen.dart';

// ═══════════════════════════════════════════════════════════════
// AlarmEditScreen (03 · Tambah alarm & 05 · Edit alarm)
//
// PERAN : Frontend Developer (Anggota 2) & System Logic (Anggota 3)
// FITUR:
//   - Mode Tambah: Jam awal otomatis jam saat ini, judul "Tambah alarm".
//   - Mode Edit: Judul "Edit alarm", tombol teks merah "Hapus alarm".
//   - Drum-wheel interaktif jam & menit.
//   - Terhubung dengan Page 04 (Pilih tantangan).
//   - Menyimpan permanen ke SharedPreferences via StorageService.
// ═══════════════════════════════════════════════════════════════

class AlarmEditScreen extends StatefulWidget {
  final Alarm? existingAlarm;
  final int? alarmIndex;

  const AlarmEditScreen({
    super.key,
    this.existingAlarm,
    this.alarmIndex,
  });

  bool get isEditMode => existingAlarm != null;

  @override
  State<AlarmEditScreen> createState() => _AlarmEditScreenState();
}

class _AlarmEditScreenState extends State<AlarmEditScreen> {
  late TextEditingController _labelController;
  late FixedExtentScrollController _hourScrollController;
  late FixedExtentScrollController _minuteScrollController;

  int _selectedHour = 6;
  int _selectedMinute = 0;
  final ValueNotifier<int> _hourNotifier = ValueNotifier<int>(6);
  final ValueNotifier<int> _minuteNotifier = ValueNotifier<int>(0);

  // Visual hari: default semua nonaktif (alarm berdering sekali saja)
  final List<bool> _repeatDays = [false, false, false, false, false, false, false];
  final List<String> _dayLabels = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];

  bool _snoozeEnabled = true;
  String _selectedTone = 'Pagi ceria';
  static const List<String> _toneOptions = [
    'Pagi ceria',
    'Mentari lembut',
    'Kicau burung',
    'Nada sistem perangkat',
  ];

  // Daftar nama tantangan terpilih (visual)
  List<String> _selectedChallenges = ['Matematika', 'Mengetik kalimat', 'Goyang ponsel'];

  @override
  void initState() {
    super.initState();

    if (widget.isEditMode) {
      final alarm = widget.existingAlarm!;
      _labelController = TextEditingController(text: alarm.label);
      _selectedHour = alarm.hour;
      _selectedMinute = alarm.minute;
      _snoozeEnabled = alarm.snoozeEnabled;
      _selectedTone = alarm.tone;
      if (alarm.taskIds.isNotEmpty) {
        _selectedChallenges = List.from(alarm.taskIds);
      }

      // Parsing hari pengulangan (1 = Senin ... 7 = Minggu)
      for (int i = 0; i < 7; i++) {
        _repeatDays[i] = alarm.repeatDays.contains(i + 1);
      }
    } else {
      // Inisialisasi awal mengikuti jam dan menit saat ini
      final now = DateTime.now();
      _selectedHour = now.hour;
      _selectedMinute = now.minute;
      // Kolom label dikosongkan (default placeholder hint text)
      _labelController = TextEditingController(text: '');
    }

    _hourNotifier.value = _selectedHour;
    _minuteNotifier.value = _selectedMinute;
    _hourScrollController =
        FixedExtentScrollController(initialItem: 240 + _selectedHour);
    _minuteScrollController =
        FixedExtentScrollController(initialItem: 600 + _selectedMinute);
  }

  @override
  void dispose() {
    _labelController.dispose();
    _hourScrollController.dispose();
    _minuteScrollController.dispose();
    _hourNotifier.dispose();
    _minuteNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        behavior: HitTestBehavior.translucent,
        child: SafeArea(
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
                      _buildTopBar(context),
                      const SizedBox(height: 16),

                      // ── Interactive Drum-Wheel Time Picker Card ──
                      _buildInteractiveTimePickerCard(),

                      // ── Bagian tengah disebar seimbang mengisi 1 halaman HP ──
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Label alarm',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  _buildLabelField(),
                                ],
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Ulangi',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  _buildRepeatDayChips(),
                                ],
                              ),
                              _buildSnoozeCard(),
                              _buildChallengesCard(),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _buildSoundRow(),
                                  const SizedBox(height: 8),
                                  const Padding(
                                    padding: EdgeInsets.only(left: 4),
                                    child: Text(
                                      'Alarm mati setelah semua tantangan selesai.',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),

                      // ── Tombol Hapus Alarm (Khusus Page 05 · Edit Alarm) ──
                      if (widget.isEditMode) ...[
                        Center(
                          child: TextButton(
                            onPressed: _showDeleteConfirmDialog,
                            child: const Text(
                              'Hapus alarm',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFE53935),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],

                      // ── Tombol Simpan Alarm di paling bawah ──
                      _buildSaveButton(context),
                      const SizedBox(height: 20),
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

  // ═════════════════════════ WIDGETS KOMPONEN ═════════════════════════

  Widget _buildTopBar(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppColors.textPrimary,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(),
        ),
        const SizedBox(width: 16),
        Text(
          widget.isEditMode ? 'Edit alarm' : 'Tambah alarm',
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildInteractiveTimePickerCard() {
    return Container(
      width: double.infinity,
      height: 184,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: 260,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Wheel Jam (00 - 23) ──
              Expanded(
                child: RepaintBoundary(
                  child: ListWheelScrollView.useDelegate(
                    controller: _hourScrollController,
                    itemExtent: 68,
                    perspective: 0.0005,
                    diameterRatio: 2.2,
                    overAndUnderCenterOpacity: 0.42,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (index) {
                      final h = index % 24;
                      _selectedHour = h;
                      _hourNotifier.value = h;
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      builder: (context, index) {
                        final h = index % 24;
                        return ValueListenableBuilder<int>(
                          valueListenable: _hourNotifier,
                          builder: (_, selected, __) {
                            final isSelected = h == selected;
                            return Center(
                              child: Text(
                                h.toString().padLeft(2, '0'),
                                style: TextStyle(
                                  fontSize: isSelected ? 52 : 22,
                                  height: 1.05,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF1E293B)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: 480,
                    ),
                  ),
                ),
              ),

              // ── Titik Dua (:) ──
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Text(
                  ':',
                  style: TextStyle(
                    fontSize: 52,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1E293B),
                  ),
                ),
              ),

              // ── Wheel Menit (00 - 59) ──
              Expanded(
                child: RepaintBoundary(
                  child: ListWheelScrollView.useDelegate(
                    controller: _minuteScrollController,
                    itemExtent: 68,
                    perspective: 0.0005,
                    diameterRatio: 2.2,
                    overAndUnderCenterOpacity: 0.42,
                    physics: const FixedExtentScrollPhysics(),
                    onSelectedItemChanged: (index) {
                      final m = index % 60;
                      _selectedMinute = m;
                      _minuteNotifier.value = m;
                    },
                    childDelegate: ListWheelChildBuilderDelegate(
                      builder: (context, index) {
                        final m = index % 60;
                        return ValueListenableBuilder<int>(
                          valueListenable: _minuteNotifier,
                          builder: (_, selected, __) {
                            final isSelected = m == selected;
                            return Center(
                              child: Text(
                                m.toString().padLeft(2, '0'),
                                style: TextStyle(
                                  fontSize: isSelected ? 52 : 22,
                                  height: 1.05,
                                  fontWeight: isSelected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? const Color(0xFF1E293B)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: 1200,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabelField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFFF9538), width: 1.3),
      ),
      child: TextField(
        controller: _labelController,
        style: const TextStyle(
          fontSize: 15,
          color: Color(0xFF1E293B),
          fontWeight: FontWeight.w500,
        ),
        decoration: const InputDecoration(
          hintText: 'Nama alarm (opsional)',
          hintStyle: TextStyle(
            color: Color(0xFF9E9E9E),
            fontSize: 15,
            fontWeight: FontWeight.normal,
          ),
          contentPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _buildRepeatDayChips() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (index) {
        final isSelected = _repeatDays[index];
        return GestureDetector(
          onTap: () {
            setState(() {
              _repeatDays[index] = !_repeatDays[index];
            });
          },
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF1E293B) : AppColors.surface,
              shape: BoxShape.circle,
              boxShadow: [
                if (!isSelected)
                  const BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
              ],
            ),
            child: Center(
              child: Text(
                _dayLabels[index],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected ? Colors.white : const Color(0xFF1E293B),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSnoozeCard() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.access_time_rounded,
            size: 22,
            color: Color(0xFF1E293B),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Snooze',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  '5 menit · maksimal 3 kali',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _snoozeEnabled,
            activeThumbColor: Colors.white,
            activeTrackColor: AppColors.activeGreen,
            onChanged: (val) {
              setState(() {
                _snoozeEnabled = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildChallengesCard() {
    return GestureDetector(
      onTap: () async {
        final result = await Navigator.push<List<String>>(
          context,
          MaterialPageRoute(
            builder: (context) => ChallengeSelectionScreen(
              initialSelectedIds: _selectedChallenges,
            ),
          ),
        );
        if (!mounted) return;
        if (result != null && result.isNotEmpty) {
          setState(() {
            _selectedChallenges = result;
          });
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 18),
        decoration: BoxDecoration(
          color: const Color(0xFFFFEEDB),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.tune_rounded,
              color: Color(0xFF1E293B),
              size: 22,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${_selectedChallenges.length} tantangan dipilih',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    _selectedChallenges.join(' → '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios_rounded,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _pickTone() async {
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
                  'Pilih nada alarm',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              ..._toneOptions.map((tone) {
                final selected = tone == _selectedTone;
                return ListTile(
                  title: Text(
                    tone,
                    style: TextStyle(
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  trailing: selected
                      ? const Icon(Icons.check_rounded,
                          color: Color(0xFFFF8533))
                      : null,
                  onTap: () {
                    setState(() => _selectedTone = tone);
                    AlarmService.previewTone(tone);
                    Navigator.pop(ctx);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSoundRow() {
    return InkWell(
      onTap: _pickTone,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
        child: Row(
          children: [
            const Icon(
              Icons.wb_sunny_outlined,
              size: 22,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 12),
            Text(
              'Nada: $_selectedTone',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            const Spacer(),
            const Text(
              'Ubah',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus alarm?'),
        content: const Text('Alarm ini akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx); // Tutup dialog
              if (widget.existingAlarm != null) {
                await StorageService.deleteAlarm(widget.existingAlarm!.id);
              }
              if (!mounted) return;
              Navigator.pop(context, 'DELETE');
            },
            child: const Text('Hapus', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: () async {
          final activeDays = <int>[];
          for (int i = 0; i < 7; i++) {
            if (_repeatDays[i]) {
              activeDays.add(i + 1); // 1 = Senin ... 7 = Minggu
            }
          }

          final alarm = Alarm(
            id: widget.existingAlarm?.id ??
                (DateTime.now().millisecondsSinceEpoch % 2147483647),
            hour: _selectedHour,
            minute: _selectedMinute,
            label: _labelController.text.trim().isEmpty
                ? 'Alarm'
                : _labelController.text.trim(),
            repeatDays: activeDays,
            taskIds: _selectedChallenges,
            isActive: true,
            snoozeEnabled: _snoozeEnabled,
            tone: _selectedTone,
          );

          await StorageService.saveAlarm(alarm);

          if (!context.mounted) return;
          Navigator.pop(context, alarm);
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFFF8A2B),
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
        child: const Text(
          'Simpan alarm',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
