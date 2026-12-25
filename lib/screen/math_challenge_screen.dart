import 'dart:async';
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// MathChallengeScreen (07 · Matematika)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 2
// ATURAN: File ini HANYA mengatur antarmuka & state lokal UI
//         tantangan matematika (input keypad, progres soal,
//         dan feedback visual benar/salah). Tidak ada logika
//         storage, alarm service, atau sensor di sini.
// ═══════════════════════════════════════════════════════════════

class _MathQuestion {
  final String expression;
  final int answer;

  const _MathQuestion({
    required this.expression,
    required this.answer,
  });
}

enum _AnswerFeedback { none, correct, wrong }

class MathChallengeScreen extends StatefulWidget {
  final int challengeIndex;
  final int totalChallenges;
  final int requiredCorrectCount;
  final bool isPreview;
  final VoidCallback? onCompleted;

  const MathChallengeScreen({
    super.key,
    this.challengeIndex = 1,
    this.totalChallenges = 3,
    this.requiredCorrectCount = 3,
    this.isPreview = false,
    this.onCompleted,
  });

  @override
  State<MathChallengeScreen> createState() => _MathChallengeScreenState();
}

class _MathChallengeScreenState extends State<MathChallengeScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _correctGreenBg = Color(0xFFE0F5EA);
  static const Color _correctGreenText = Color(0xFF15803D);
  static const Color _wrongRed = Color(0xFFDC2626);
  static const Color _wrongRedBg = Color(0xFFFEE2E2);

  final math.Random _random = math.Random();
  final Set<String> _askedExpressions = {};
  late _MathQuestion _currentQuestion;

  int _correctCount = 0;
  String _input = '';
  _AnswerFeedback _feedback = _AnswerFeedback.none;
  bool _isTransitioning = false;
  Timer? _feedbackTimer;

  @override
  void initState() {
    super.initState();
    _currentQuestion = _generateQuestion();
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  _MathQuestion _generateQuestion() {
    for (var attempt = 0; attempt < 10; attempt++) {
      final q = _buildRandomQuestion();
      if (_askedExpressions.add(q.expression) || attempt == 9) {
        return q;
      }
    }
    return _buildRandomQuestion();
  }

  _MathQuestion _buildRandomQuestion() {
    final op = _random.nextInt(5);
    if (op == 0) {
      final a = 12 + _random.nextInt(45);
      final b = 8 + _random.nextInt(35);
      return _MathQuestion(expression: '$a + $b = ?', answer: a + b);
    } else if (op == 1) {
      final a = 25 + _random.nextInt(55);
      final b = 6 + _random.nextInt(20);
      return _MathQuestion(expression: '$a - $b = ?', answer: a - b);
    } else if (op == 2) {
      final a = 3 + _random.nextInt(10);
      final b = 3 + _random.nextInt(9);
      return _MathQuestion(expression: '$a × $b = ?', answer: a * b);
    } else if (op == 3) {
      final divisor = 2 + _random.nextInt(8);
      final quotient = 3 + _random.nextInt(10);
      final dividend = divisor * quotient;
      return _MathQuestion(
        expression: '$dividend ÷ $divisor = ?',
        answer: quotient,
      );
    } else {
      final a = 2 + _random.nextInt(7);
      final b = 2 + _random.nextInt(6);
      final c = 3 + _random.nextInt(15);
      return _MathQuestion(
        expression: '$a × $b + $c = ?',
        answer: a * b + c,
      );
    }
  }

  void _onDigitTap(String digit) {
    if (_isTransitioning) return;
    if (_input.length >= 4) return;
    setState(() {
      if (_feedback == _AnswerFeedback.wrong) {
        _feedback = _AnswerFeedback.none;
      }
      _input += digit;
    });
  }

  void _onBackspaceTap() {
    if (_isTransitioning || _input.isEmpty) return;
    setState(() {
      if (_feedback == _AnswerFeedback.wrong) {
        _feedback = _AnswerFeedback.none;
      }
      _input = _input.substring(0, _input.length - 1);
    });
  }

  void _onSubmitTap() {
    if (_isTransitioning || _input.isEmpty) return;
    final parsed = int.tryParse(_input);
    if (parsed == null) return;

    _feedbackTimer?.cancel();

    if (parsed == _currentQuestion.answer) {
      final nextCorrect = _correctCount + 1;
      setState(() {
        _correctCount = nextCorrect;
        _feedback = _AnswerFeedback.correct;
        _isTransitioning = true;
      });

      _feedbackTimer = Timer(const Duration(milliseconds: 550), () {
        if (!mounted) return;
        if (nextCorrect >= widget.requiredCorrectCount) {
          if (widget.onCompleted != null) {
            widget.onCompleted!();
          } else {
            Navigator.pop(context, true);
          }
          return;
        }

        setState(() {
          _currentQuestion = _generateQuestion();
          _input = '';
          _feedback = _AnswerFeedback.none;
          _isTransitioning = false;
        });
      });
    } else {
      setState(() {
        _correctCount = 0;
        _feedback = _AnswerFeedback.wrong;
        _isTransitioning = true;
      });

      _feedbackTimer = Timer(const Duration(milliseconds: 700), () {
        if (!mounted) return;
        setState(() {
          _currentQuestion = _generateQuestion();
          _input = '';
          _feedback = _AnswerFeedback.none;
          _isTransitioning = false;
        });
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final progressValue =
        widget.totalChallenges > 0 ? widget.challengeIndex / widget.totalChallenges : 1.0;

    return PopScope(
      canPop: widget.isPreview,
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, constraints) {
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: IntrinsicHeight(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 12),
                        _buildTopBar(),
                        const SizedBox(height: 10),
                        _buildProgressBar(progressValue.clamp(0.0, 1.0)),
                        const SizedBox(height: 18),
                        const Text(
                          'Otaknya pemanasan dulu.',
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.w700,
                            color: _inkDark,
                            letterSpacing: -0.4,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Jawab ${widget.requiredCorrectCount} soal dengan benar berturut-turut.',
                          style: const TextStyle(
                            fontSize: 14,
                            color: _mutedText,
                          ),
                        ),
                        const SizedBox(height: 16),
                        _buildAttemptPills(),
                        const SizedBox(height: 16),
                        _buildQuestionCard(),
                        const SizedBox(height: 14),
                        _buildAnswerBox(),
                        const SizedBox(height: 10),
                        _buildStatusHint(),
                        const Spacer(),
                        const SizedBox(height: 12),
                        _buildKeypad(),
                        const SizedBox(height: 16),
                        _buildSubmitButton(),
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

  Widget _buildProgressBar(double progressValue) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: LinearProgressIndicator(
        value: progressValue,
        minHeight: 4,
        backgroundColor: const Color(0xFFEAE2D6),
        valueColor: const AlwaysStoppedAnimation<Color>(_ctaOrange),
      ),
    );
  }

  Widget _buildAttemptPills() {
    return Row(
      children: List.generate(widget.requiredCorrectCount, (index) {
        final isDone = index < _correctCount;
        final isCurrent = index == _correctCount;

        Color bgColor = AppColors.surface;
        Color borderColor = AppColors.cardBorder;
        Color textColor = _mutedText;
        String label = '${index + 1}';

        if (isDone) {
          bgColor = _correctGreenBg;
          borderColor = _correctGreenBg;
          textColor = _correctGreenText;
          label = '✓ Benar';
        } else if (isCurrent) {
          bgColor = AppColors.primarySoft;
          borderColor = _ctaOrange;
          textColor = _inkDark;
          label = '${index + 1}';
        }

        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              right: index == widget.requiredCorrectCount - 1 ? 0 : 8,
            ),
            child: Container(
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: borderColor,
                  width: isCurrent ? 1.5 : 1.0,
                ),
              ),
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isDone || isCurrent ? FontWeight.w600 : FontWeight.w500,
                  color: textColor,
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildQuestionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 46),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Text(
        _currentQuestion.expression,
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontSize: 38,
          fontWeight: FontWeight.w700,
          color: _inkDark,
          letterSpacing: -0.5,
        ),
      ),
    );
  }

  Widget _buildAnswerBox() {
    Color borderColor = _ctaOrange;
    Color bgColor = AppColors.surface;
    Color textColor = _inkDark;

    if (_feedback == _AnswerFeedback.correct) {
      borderColor = _correctGreenText;
      bgColor = _correctGreenBg;
      textColor = _correctGreenText;
    } else if (_feedback == _AnswerFeedback.wrong) {
      borderColor = _wrongRed;
      bgColor = _wrongRedBg;
      textColor = _wrongRed;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: double.infinity,
      height: 68,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.6),
      ),
      child: Text(
        _input.isEmpty ? '?' : _input,
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: _input.isEmpty ? AppColors.textSecondary : textColor,
        ),
      ),
    );
  }

  Widget _buildStatusHint() {
    if (_feedback == _AnswerFeedback.wrong) {
      return const Text(
        'Jawaban belum tepat · Hitungan diulang dari 0',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: _wrongRed,
        ),
      );
    }

    if (_feedback == _AnswerFeedback.correct) {
      return const Text(
        'Benar! Lanjut ke soal berikutnya...',
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: _correctGreenText,
        ),
      );
    }

    return Text(
      '$_correctCount dari ${widget.requiredCorrectCount} benar · Salah? Hitungan diulang',
      style: const TextStyle(
        fontSize: 12.5,
        color: _mutedText,
      ),
    );
  }

  Widget _buildKeypad() {
    return Column(
      children: [
        _buildKeypadRow(['1', '2', '3']),
        const SizedBox(height: 10),
        _buildKeypadRow(['4', '5', '6']),
        const SizedBox(height: 10),
        _buildKeypadRow(['7', '8', '9']),
        const SizedBox(height: 10),
        Row(
          children: [
            const Expanded(child: SizedBox(height: 52)),
            const SizedBox(width: 10),
            Expanded(child: _buildKeyButton(label: '0', onTap: () => _onDigitTap('0'))),
            const SizedBox(width: 10),
            Expanded(
              child: _buildKeyButton(
                icon: Icons.backspace_outlined,
                onTap: _onBackspaceTap,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> digits) {
    return Row(
      children: List.generate(digits.length, (index) {
        final digit = digits[index];
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index == digits.length - 1 ? 0 : 10),
            child: _buildKeyButton(
              label: digit,
              onTap: () => _onDigitTap(digit),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildKeyButton({
    String? label,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 52,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: AppColors.shadow,
                blurRadius: 6,
                offset: Offset(0, 2),
              ),
            ],
          ),
          child: label != null
              ? Text(
                  label,
                  style: const TextStyle(
                    fontSize: 21,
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

  Widget _buildSubmitButton() {
    final canSubmit = _input.isNotEmpty && !_isTransitioning;
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: canSubmit ? _onSubmitTap : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: _ctaOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _ctaOrange.withValues(alpha: 0.55),
          disabledForegroundColor: Colors.white,
          elevation: 0,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(16)),
          ),
        ),
        child: const Text(
          'Periksa jawaban',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
