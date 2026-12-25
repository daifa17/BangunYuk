import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// TypingChallengeScreen (08 · Mengetik)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan mengetik (keypad QWERTY/angka virtual,
//         pencocokan karakter real-time, dan tombol aksi).
//         Tidak ada logika storage, alarm service, atau sensor.
// ═══════════════════════════════════════════════════════════════

class TypingChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final String? targetSentence;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const TypingChallengeScreen({
    super.key,
    this.challengeIndex = 2,
    this.totalChallenges = 3,
    this.targetSentence,
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<TypingChallengeScreen> createState() => _TypingChallengeScreenState();
}

class _TypingChallengeScreenState extends State<TypingChallengeScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _matchGreen = Color(0xFF15803D);
  static const Color _wrongRed = Color(0xFFDC2626);
  static const Color _keyMutedBg = Color(0xFFE7E3DC);
  static const Color _disabledBtnBg = Color(0xFFE8E5DF);

  static const List<String> _sampleSentences = [
    'Aku siap menyambut pagi yang luar biasa.',
    'Hari ini penuh peluang untuk bertumbuh.',
    'Bangun lebih awal, melangkah lebih pasti.',
    'Setiap pagi adalah kesempatan baru yang berharga.',
    'Fokus pada langkah kecil yang membuatmu maju.',
    'Pikiran tenang membawa energi baik sepanjang hari.',
    'Mulai hari dengan senyum dan semangat baru.',
    'Disiplin pagi ini adalah hadiah untuk dirimu.',
    'Tubuh segar, pikiran jernih, siap berkarya.',
    'Jangan tunda mimpi besarmu hari ini.',
  ];

  static const List<String> _row1Letters = [
    'q', 'w', 'e', 'r', 't', 'y', 'u', 'i', 'o', 'p',
  ];
  static const List<String> _row2Letters = [
    'a', 's', 'd', 'f', 'g', 'h', 'j', 'k', 'l',
  ];
  static const List<String> _row3Letters = [
    'z', 'x', 'c', 'v', 'b', 'n', 'm',
  ];

  static const List<String> _row1Numbers = [
    '1', '2', '3', '4', '5', '6', '7', '8', '9', '0',
  ];
  static const List<String> _row2Symbols = [
    ',', '.', '!', '?', '-', ':', ';', "'", '"',
  ];
  static const List<String> _row3Symbols = [
    '(', ')', '/', '@', '&', '+', '=',
  ];

  late final String _target;
  String _typedText = '';
  bool _isShiftActive = true; // Huruf awal kapital untuk kalimat pembuka
  bool _isSymbolMode = false;

  @override
  void initState() {
    super.initState();
    final custom = widget.targetSentence?.trim();
    _target = (custom != null && custom.isNotEmpty)
        ? custom
        : _sampleSentences[math.Random().nextInt(_sampleSentences.length)];
  }

  bool get _isExactMatch => _typedText == _target;

  bool get _isPrefixMatch =>
      _typedText.isNotEmpty && _target.startsWith(_typedText);

  void _onCharTap(String char) {
    if (_typedText.length >= _target.length + 10) return;
    final outputChar =
        (!_isSymbolMode && _isShiftActive) ? char.toUpperCase() : char;

    setState(() {
      _typedText += outputChar;
      if (!_isSymbolMode && _isShiftActive) {
        _isShiftActive = false;
      }
    });
  }

  void _onSpaceTap() {
    if (_typedText.length >= _target.length + 10) return;
    setState(() {
      _typedText += ' ';
    });
  }

  void _onBackspaceTap() {
    if (_typedText.isEmpty) return;
    setState(() {
      _typedText = _typedText.substring(0, _typedText.length - 1);
    });
  }

  void _onToggleShift() {
    setState(() {
      _isShiftActive = !_isShiftActive;
    });
  }

  void _onToggleSymbolMode() {
    setState(() {
      _isSymbolMode = !_isSymbolMode;
    });
  }

  void _onContinueTap() {
    if (!_isExactMatch) return;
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
                        const SizedBox(height: 18),
                        const Text(
                          'Ketik, lalu yakini.',
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Salin kalimat di bawah persis seperti contoh.',
                          style: TextStyle(
                            fontSize: 14,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildTargetSentenceCard(),
                        const SizedBox(height: 14),
                        _buildTypingInputCard(),
                        const SizedBox(height: 12),
                        _buildMatchStatusRow(),
                        const SizedBox(height: 14),
                        _buildQwertyKeypad(),
                        const Spacer(),
                        const SizedBox(height: 16),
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

  Widget _buildTargetSentenceCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KALIMAT HARI INI',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.9,
              color: Color(0xFF2B303A),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _target,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: _inkDark,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTypingInputCard() {
    Color borderColor = const Color(0xFFFDBA74);
    if (_typedText.isNotEmpty && !_isPrefixMatch) {
      borderColor = _wrongRed;
    } else if (_isExactMatch) {
      borderColor = _matchGreen;
    }

    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 102),
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            _typedText.isEmpty ? 'Ketik kalimat di sini...' : _typedText,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: _typedText.isEmpty ? AppColors.textSecondary : _inkDark,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${_typedText.length} / ${_target.length} karakter',
            style: const TextStyle(
              fontSize: 12,
              color: _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatchStatusRow() {
    if (_typedText.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: Text(
          'Gunakan papan ketik di bawah untuk menyalin kalimat.',
          style: TextStyle(
            fontSize: 12.5,
            color: _mutedText,
          ),
        ),
      );
    }

    if (_isExactMatch) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: Row(
          children: [
            Icon(Icons.check_rounded, size: 17, color: _matchGreen),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Kalimat sudah cocok sempurna! Tekan lanjutkan.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _matchGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_isPrefixMatch) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 2),
        child: Row(
          children: [
            Icon(Icons.check_rounded, size: 17, color: _inkDark),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sejauh ini cocok. Lanjutkan!',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _matchGreen,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded, size: 17, color: _wrongRed),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Ada karakter yang belum sesuai. Periksa lagi ya!',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: _wrongRed,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQwertyKeypad() {
    final row1 = _isSymbolMode ? _row1Numbers : _row1Letters;
    final row2 = _isSymbolMode ? _row2Symbols : _row2Letters;
    final row3 = _isSymbolMode ? _row3Symbols : _row3Letters;

    return Container(
      padding: const EdgeInsets.fromLTRB(6, 10, 6, 10),
      decoration: BoxDecoration(
        color: const Color(0xFFF3EFE8),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          _buildCharRow(row1),
          const SizedBox(height: 9),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: _isSymbolMode ? 6 : 12),
            child: _buildCharRow(row2),
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              if (!_isSymbolMode) ...[
                _buildUtilityKey(
                  width: 46,
                  icon: _isShiftActive
                      ? Icons.arrow_upward_rounded
                      : Icons.arrow_upward_outlined,
                  bgColor:
                      _isShiftActive ? const Color(0xFFFFE4B8) : _keyMutedBg,
                  onTap: _onToggleShift,
                ),
                const SizedBox(width: 5),
              ],
              Expanded(child: _buildCharRow(row3)),
              if (!_isSymbolMode) ...[
                const SizedBox(width: 5),
                _buildCharKey('.', width: 38),
              ],
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              _buildUtilityKey(
                width: 62,
                label: _isSymbolMode ? 'ABC' : '123',
                bgColor: _keyMutedBg,
                onTap: _onToggleSymbolMode,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: _buildUtilityKey(
                  label: 'spasi',
                  bgColor: AppColors.surface,
                  onTap: _onSpaceTap,
                ),
              ),
              const SizedBox(width: 6),
              _buildUtilityKey(
                width: 62,
                icon: Icons.backspace_outlined,
                bgColor: _keyMutedBg,
                onTap: _onBackspaceTap,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCharRow(List<String> chars) {
    return Row(
      children: List.generate(chars.length, (index) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == chars.length - 1 ? 0 : 4),
            child: _buildCharKey(chars[index]),
          ),
        );
      }),
    );
  }

  Widget _buildCharKey(String rawChar, {double? width}) {
    final displayChar =
        (!_isSymbolMode && _isShiftActive) ? rawChar.toUpperCase() : rawChar;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: () => _onCharTap(rawChar),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: width,
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 3,
                offset: Offset(0, 1),
              ),
            ],
          ),
          child: Text(
            displayChar,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w500,
              color: _inkDark,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUtilityKey({
    double? width,
    String? label,
    IconData? icon,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: width,
          height: 52,
          alignment: Alignment.center,
          child: label != null
              ? Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: _inkDark,
                  ),
                )
              : Icon(
                  icon,
                  size: 22,
                  color: _inkDark,
                ),
        ),
      ),
    );
  }

  Widget _buildBottomButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isExactMatch ? _onContinueTap : null,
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
          _isExactMatch ? 'Lanjutkan' : 'Lanjutkan · lengkapi kalimat',
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
