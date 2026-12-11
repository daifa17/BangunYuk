import 'package:material_ui/material_ui.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// StatsScreen (15 · Statistik)
//
// PERAN : Frontend Developer (Anggota 2) - Flow 3
// ATURAN: File ini HANYA mengatur antarmuka & data contoh lokal UI
//         halaman statistik (kartu ringkasan, grafik batang durasi,
//         grafik garis tren bangun, dan kalender bulanan).
//         Tidak ada integrasi StorageService / backend di sini.
// ═══════════════════════════════════════════════════════════════

class _DailyDurationItem {
  final String dayLabel;
  final String valueLabel;
  final double minutes;
  final bool isHighlighted;

  const _DailyDurationItem({
    required this.dayLabel,
    required this.valueLabel,
    required this.minutes,
    this.isHighlighted = false,
  });
}

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  static const Color _inkDark = Color(0xFF1E2538);
  static const Color _mutedText = Color(0xFF64748B);
  static const Color _ctaOrange = Color(0xFFFF8A34);
  static const Color _barGreen = Color(0xFF47B86D);
  static const Color _statusGreen = Color(0xFF15803D);
  static const Color _successDayBg = Color(0xFFE3F4EC);

  static const List<_DailyDurationItem> _weeklyDurations = [
    _DailyDurationItem(dayLabel: 'S', valueLabel: '1,5', minutes: 1.5),
    _DailyDurationItem(dayLabel: 'R', valueLabel: '1,8', minutes: 1.8),
    _DailyDurationItem(dayLabel: 'K', valueLabel: '1,1', minutes: 1.1),
    _DailyDurationItem(dayLabel: 'J', valueLabel: '1,6', minutes: 1.6),
    _DailyDurationItem(dayLabel: 'S', valueLabel: '2,0', minutes: 2.0),
    _DailyDurationItem(dayLabel: 'M', valueLabel: '1,8', minutes: 1.8),
    _DailyDurationItem(
      dayLabel: 'S',
      valueLabel: '2,2',
      minutes: 2.2,
      isHighlighted: true,
    ),
  ];

  static const List<double> _wakeTrendPoints = [0.24, 0.42, 0.62, 0.78];

  static const Set<int> _successDays = {3, 4, 5, 10, 11, 12, 13, 14, 15};
  static const int _highlightedDay = 16;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            const SizedBox(height: 18),
            _buildMetricGrid(),
            const SizedBox(height: 16),
            _buildDurationChartCard(),
            const SizedBox(height: 16),
            _buildWakeTrendCard(),
            const SizedBox(height: 16),
            _buildCalendarCard(),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return const Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          'Statistik',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: _inkDark,
            letterSpacing: -0.5,
          ),
        ),
        Spacer(),
        Text(
          'November 2026',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: _mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricGrid() {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                value: '24',
                label: 'Total sukses',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                value: '7 hari',
                label: 'Streak kini',
                isHighlight: true,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                value: '12 hari',
                label: 'Streak terpanjang',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                value: '06.08',
                label: 'Rata-rata bangun',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMetricCard({
    required String value,
    required String label,
    bool isHighlight = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: isHighlight ? null : AppColors.surface,
        gradient: isHighlight
            ? const LinearGradient(
                colors: [Color(0xFFFAD86B), Color(0xFFF8CB4E)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : null,
        borderRadius: BorderRadius.circular(18),
        border: isHighlight ? null : Border.all(color: AppColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: _inkDark,
              letterSpacing: -0.4,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isHighlight ? const Color(0xFF2B303A) : _mutedText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDurationChartCard() {
    const maxMinutes = 2.2;
    const maxBarHeight = 52.0;

    return _buildWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Durasi tantangan · menit',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _inkDark,
                  ),
                ),
              ),
              Text(
                '10–16 Nov',
                style: TextStyle(
                  fontSize: 12.5,
                  color: _mutedText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _weeklyDurations.map((item) {
              final barHeight =
                  (item.minutes / maxMinutes * maxBarHeight).clamp(16.0, maxBarHeight);
              return Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      item.valueLabel,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _mutedText,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      width: 24,
                      height: barHeight,
                      decoration: BoxDecoration(
                        color: item.isHighlighted ? _ctaOrange : _barGreen,
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      item.dayLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildWakeTrendCard() {
    return _buildWhiteCard(
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tren waktu bangun',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _inkDark,
                  ),
                ),
              ),
              Text(
                '↓ 16 mnt',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _statusGreen,
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: CustomPaint(
              painter: _WakeTrendPainter(
                points: _wakeTrendPoints,
                lineColor: _ctaOrange,
                dotColor: _inkDark,
              ),
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Text(
                '06.24 · 4 minggu lalu',
                style: TextStyle(
                  fontSize: 11.5,
                  color: _mutedText,
                ),
              ),
              Spacer(),
              Text(
                '06.08 · minggu ini',
                style: TextStyle(
                  fontSize: 11.5,
                  color: _mutedText,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarCard() {
    const weekdayHeaders = ['S', 'S', 'R', 'K', 'J', 'S', 'M'];
    // 1 November 2026 jatuh pada hari Minggu (indeks kolom ke-6)
    const leadingEmptySlots = 6;
    const totalDays = 30;
    const totalCells = leadingEmptySlots + totalDays;
    final rowCount = (totalCells / 7).ceil();

    return _buildWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'November 2026',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _inkDark,
                  ),
                ),
              ),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: _statusGreen,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              const Text(
                'Sukses',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: _statusGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: weekdayHeaders
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _mutedText,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 10),
          ...List.generate(rowCount, (rowIndex) {
            return Padding(
              padding: EdgeInsets.only(bottom: rowIndex == rowCount - 1 ? 0 : 8),
              child: Row(
                children: List.generate(7, (colIndex) {
                  final cellIndex = rowIndex * 7 + colIndex;
                  final dayNumber = cellIndex - leadingEmptySlots + 1;

                  if (dayNumber < 1 || dayNumber > totalDays) {
                    return const Expanded(child: SizedBox(height: 30));
                  }

                  final isSuccess = _successDays.contains(dayNumber);
                  final isHighlighted = dayNumber == _highlightedDay;

                  Color? bgColor;
                  Color textColor = _mutedText;
                  FontWeight fontWeight = FontWeight.w500;

                  if (isHighlighted) {
                    bgColor = _ctaOrange;
                    textColor = _inkDark;
                    fontWeight = FontWeight.w700;
                  } else if (isSuccess) {
                    bgColor = _successDayBg;
                    textColor = _inkDark;
                    fontWeight = FontWeight.w600;
                  }

                  return Expanded(
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: bgColor,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '$dayNumber',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: fontWeight,
                            color: textColor,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildWhiteCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
      child: child,
    );
  }
}

class _WakeTrendPainter extends CustomPainter {
  final List<double> points;
  final Color lineColor;
  final Color dotColor;

  const _WakeTrendPainter({
    required this.points,
    required this.lineColor,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const horizontalPad = 8.0;
    final usableWidth = size.width - horizontalPad * 2;
    final offsets = <Offset>[];

    for (int i = 0; i < points.length; i++) {
      final x = horizontalPad + (usableWidth * i / (points.length - 1));
      final y = size.height * points[i].clamp(0.1, 0.9);
      offsets.add(Offset(x, y));
    }

    final linePaint = Paint()
      ..color = lineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (int i = 1; i < offsets.length; i++) {
      path.lineTo(offsets[i].dx, offsets[i].dy);
    }
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()
      ..color = dotColor
      ..style = PaintingStyle.fill;

    for (final offset in offsets) {
      canvas.drawCircle(offset, 3.8, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _WakeTrendPainter oldDelegate) => false;
}
