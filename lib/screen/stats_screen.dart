import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../models/wake_history.dart';
import '../services/storage_service.dart';
import '../theme.dart';

// ═══════════════════════════════════════════════════════════════
// StatsScreen (15 · Statistik)
//
// PERAN : Frontend (Anggota 2) & System Logic (Anggota 3) - Flow 3
// DATA  : 100% dinamis dari StorageService (riwayat bangun lokal).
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

  static const List<String> _monthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  static const List<String> _weekdayShort = [
    'Sen',
    'Sel',
    'Rab',
    'Kam',
    'Jum',
    'Sab',
    'Min',
  ];

  int _totalSuccess = 0;
  int _currentStreak = 0;
  int _longestStreak = 0;
  String _avgWakeTime = '--.--';
  Set<int> _successDays = {};
  late List<_DailyDurationItem> _weeklyDurations;
  List<double> _wakeTrendPoints = const [0.5, 0.5, 0.5, 0.5];
  String _trendDeltaLabel = 'Belum ada data';
  String _trendOldLabel = '--.-- · 4 minggu lalu';
  String _trendNowLabel = '--.-- · minggu ini';

  @override
  void initState() {
    super.initState();
    _weeklyDurations = _buildEmptyWeeklyDurations(DateTime.now());
    _loadStats();
  }

  List<_DailyDurationItem> _buildEmptyWeeklyDurations(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    return List.generate(7, (i) {
      final date = today.subtract(Duration(days: 6 - i));
      return _DailyDurationItem(
        dayLabel: _weekdayShort[date.weekday - 1],
        valueLabel: '0,0',
        minutes: 0,
        isHighlighted: i == 6,
      );
    });
  }

  Future<void> _loadStats() async {
    final history = await StorageService.loadWakeHistory();
    if (!mounted) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final monthDays = history
        .where((r) =>
            r.onTime &&
            r.completedAt.year == now.year &&
            r.completedAt.month == now.month)
        .map((r) => r.completedAt.day)
        .toSet();

    final durations = List.generate(7, (i) {
      final targetDate = today.subtract(Duration(days: 6 - i));
      final dayRecords = history.where((r) =>
          r.completedAt.year == targetDate.year &&
          r.completedAt.month == targetDate.month &&
          r.completedAt.day == targetDate.day);
      final totalMinutes = dayRecords.isEmpty
          ? 0.0
          : dayRecords.fold<int>(0, (s, r) => s + r.durationSeconds) /
              60.0 /
              dayRecords.length;
      final label = totalMinutes.toStringAsFixed(1).replaceAll('.', ',');
      return _DailyDurationItem(
        dayLabel: _weekdayShort[targetDate.weekday - 1],
        valueLabel: label,
        minutes: totalMinutes,
        isHighlighted: i == 6,
      );
    });

    final trend = _computeWakeTrend(history, today);

    setState(() {
      _totalSuccess = StorageService.getTotalSuccessDays(history);
      _currentStreak = StorageService.getCurrentStreak(history);
      _longestStreak = StorageService.getLongestStreak(history);
      _avgWakeTime = StorageService.getAverageWakeTimeText(history);
      _successDays = monthDays;
      _weeklyDurations = durations;
      _wakeTrendPoints = trend.points;
      _trendDeltaLabel = trend.deltaLabel;
      _trendOldLabel = trend.oldLabel;
      _trendNowLabel = trend.nowLabel;
    });
  }

  ({
    List<double> points,
    String deltaLabel,
    String oldLabel,
    String nowLabel,
  }) _computeWakeTrend(List<WakeHistoryRecord> history, DateTime today) {
    if (history.isEmpty) {
      return (
        points: const [0.5, 0.5, 0.5, 0.5],
        deltaLabel: 'Belum ada data',
        oldLabel: '--.-- · 4 minggu lalu',
        nowLabel: '--.-- · minggu ini',
      );
    }

    final weeklyAvgs = <double?>[];
    for (var weekIdx = 3; weekIdx >= 0; weekIdx--) {
      final end = today.subtract(Duration(days: weekIdx * 7));
      final start = end.subtract(const Duration(days: 6));
      final recs = history.where((r) {
        final d = DateTime(r.completedAt.year, r.completedAt.month, r.completedAt.day);
        return !d.isBefore(start) && !d.isAfter(end);
      }).toList();

      if (recs.isEmpty) {
        weeklyAvgs.add(null);
      } else {
        final avgMin = recs.fold<int>(
              0,
              (sum, r) => sum + r.completedAt.hour * 60 + r.completedAt.minute,
            ) /
            recs.length;
        weeklyAvgs.add(avgMin);
      }
    }

    final valid = weeklyAvgs.whereType<double>().toList();
    if (valid.isEmpty) {
      return (
        points: const [0.5, 0.5, 0.5, 0.5],
        deltaLabel: 'Belum ada data',
        oldLabel: '--.-- · 4 minggu lalu',
        nowLabel: '--.-- · minggu ini',
      );
    }

    final firstMin = valid.first;
    final lastMin = valid.last;
    final minVal = valid.reduce(math.min);
    final maxVal = valid.reduce(math.max);
    final span = (maxVal - minVal).abs();

    final points = weeklyAvgs.map((v) {
      if (v == null || span < 1) return 0.5;
      // Bangun lebih pagi = lebih tinggi di grafik (y lebih kecil)
      return 0.2 + ((v - minVal) / span) * 0.6;
    }).toList();

    final diff = (firstMin - lastMin).round();
    final deltaLabel = diff > 0
        ? '↓ $diff mnt'
        : (diff < 0 ? '↑ ${diff.abs()} mnt' : 'Stabil');

    String fmt(double minutes) {
      final rounded = minutes.round();
      final h = (rounded ~/ 60).toString().padLeft(2, '0');
      final m = (rounded % 60).toString().padLeft(2, '0');
      return '$h.$m';
    }

    return (
      points: points,
      deltaLabel: deltaLabel,
      oldLabel: '${fmt(firstMin)} · 4 minggu lalu',
      nowLabel: '${fmt(lastMin)} · minggu ini',
    );
  }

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
    final now = DateTime.now();
    final monthYear = '${_monthNames[now.month - 1]} ${now.year}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        const Text(
          'Statistik',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: _inkDark,
            letterSpacing: -0.5,
          ),
        ),
        const Spacer(),
        Text(
          monthYear,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w500,
            color: _mutedText,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricGrid() {
    final formattedWakeTime =
        _avgWakeTime == '--.--' ? '--:--' : _avgWakeTime.replaceAll('.', ':');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _buildMetricCard(
                value: '$_totalSuccess hari',
                label: 'Hari sukses bangun',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                value: '$_currentStreak hari',
                label: 'Streak sekarang',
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
                value: '$_longestStreak hari',
                label: 'Rekor beruntun',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildMetricCard(
                value: formattedWakeTime,
                label: 'Jam rata-rata bangun',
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
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
    final now = DateTime.now();
    final start = now.subtract(const Duration(days: 6));
    final rangeLabel =
        '${start.day}–${now.day} ${_shortMonths[now.month - 1]}';
    final highest = _weeklyDurations.fold<double>(
      0.0,
      (prev, item) => item.minutes > prev ? item.minutes : prev,
    );
    final maxMinutes = highest > 0.5 ? highest : 2.0;
    const maxBarHeight = 52.0;

    return _buildWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Durasi matikan alarm',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _inkDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Waktu menyelesaikan tantangan (dalam menit)',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                rangeLabel,
                style: const TextStyle(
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
              final barHeight = item.minutes <= 0
                  ? 8.0
                  : (item.minutes / maxMinutes * maxBarHeight)
                      .clamp(12.0, maxBarHeight);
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
                        color: item.minutes <= 0
                            ? const Color(0xFFEAE2D6)
                            : (item.isHighlighted ? _ctaOrange : _barGreen),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tren jam bangun',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: _inkDark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Perbandingan jam selesai alarm 4 minggu terakhir',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: _mutedText,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _trendDeltaLabel,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _statusGreen,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Text(
                _trendOldLabel,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: _mutedText,
                ),
              ),
              const Spacer(),
              Text(
                _trendNowLabel,
                style: const TextStyle(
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
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final leadingEmptySlots = firstDayOfMonth.weekday - 1;
    final totalDays = DateTime(now.year, now.month + 1, 0).day;
    final totalCells = leadingEmptySlots + totalDays;
    final rowCount = (totalCells / 7).ceil();
    final monthYear = '${_monthNames[now.month - 1]} ${now.year}';

    return _buildWhiteCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  monthYear,
                  style: const TextStyle(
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
            children: ['S', 'S', 'R', 'K', 'J', 'S', 'M']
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
                  final isToday = dayNumber == now.day;

                  Color? bgColor;
                  Color textColor = _mutedText;
                  FontWeight fontWeight = FontWeight.w500;

                  if (isToday) {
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
  bool shouldRepaint(covariant _WakeTrendPainter oldDelegate) =>
      oldDelegate.points != points;
}
