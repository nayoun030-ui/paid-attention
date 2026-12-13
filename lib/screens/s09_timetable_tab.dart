import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 's05_home.dart';
import 's10_subject_detail.dart';
import 'tabs.dart';

class TimetableTab extends StatelessWidget {
  const TimetableTab({super.key, required this.book});

  final AttendanceBook book;

  static const _gridTop = 40.0;
  static const _hourH = 40.0;
  static const _firstHour = 9;
  static const _lastHour = 17;
  static double _colX(int weekday) => 38 + (weekday - 1) * 59.5;

  @override
  Widget build(BuildContext context) {
    final subjects = book.data.subjects;
    final weeklyPeriods = subjects.fold(0, (sum, s) => sum + s.periods * s.weekdays.length);
    final today = book.today;
    final monday = today.subtract(Duration(days: today.weekday - 1));
    final week = [for (var i = 0; i < 5; i++) ...book.sessionsOn(monday.add(Duration(days: i)))];
    final left = week.where(book.isUpcoming).length;

    return FigmaCanvas(
      children: [
        Positioned(left: 24, top: 56, child: Text('시간표', style: noto(26, w700, height: 1.2))),
        Positioned(
          left: 24,
          top: 87,
          child: Text(
            '${subjects.length}과목 · 주 $weeklyPeriods교시',
            style: noto(26, w700, color: AppColors.neutral600, height: 1.2),
          ),
        ),
        Positioned(
          left: 24,
          top: 140,
          child: _Tile(
            label: '1교시 가격',
            value: Text(formatWon(book.pricePerPeriod.round()), style: pixel(20)),
            unit: '원',
            chart: const _Bars(),
          ),
        ),
        Positioned(
          left: 199,
          top: 140,
          child: _Tile(
            label: '본전 회수율',
            value: Text('${(book.recoveryRate() * 100).round()}', style: inter(24, w500)),
            unit: '%',
            chart: _Ring(rate: book.recoveryRate()),
          ),
        ),
        Positioned(
          left: 24,
          top: 232,
          child: _Tile(
            label: '이번 주 남은 수업',
            value: Text('$left', style: inter(24, w500)),
            unit: '회',
            chart: _Dots(total: week.length, done: week.length - left),
          ),
        ),
        Positioned(
          left: 199,
          top: 232,
          child: _Tile(
            label: '증발한 돈',
            value: Text(formatWon(book.lostTotal), style: pixel(20, color: AppColors.red600)),
            unit: '원',
            chart: _Spark(values: book.weeklyLostCumulative),
          ),
        ),
        Positioned(
          left: 24,
          top: 328,
          child: Container(
            width: 342,
            height: 414,
            decoration: whiteCard(24),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                for (var d = 1; d <= 5; d++)
                  Positioned(
                    left: _colX(d),
                    width: 56,
                    top: 12,
                    child: Text(
                      d == today.weekday ? '${weekdayKo[d]} · 오늘' : weekdayKo[d],
                      textAlign: TextAlign.center,
                      style: d == today.weekday ? noto(12, w700) : noto(12, w400, color: AppColors.neutral600),
                    ),
                  ),
                for (var h = _firstHour; h <= _lastHour; h++) ...[
                  Positioned(
                    left: 12,
                    top: _gridTop + (h - _firstHour) * _hourH - 2,
                    child: Text('$h', style: noto(11, w400, color: AppColors.neutral600)),
                  ),
                  Positioned(
                    left: 36,
                    right: 8,
                    top: _gridTop + (h - _firstHour) * _hourH,
                    child: Container(height: 1, color: AppColors.neutral100),
                  ),
                ],
                ..._nowLine(today.weekday),
                for (final s in subjects)
                  for (final d in s.weekdays)
                    if (d <= 5) _block(context, s, d, today.weekday == d),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 760,
          child: PillTabBar(selected: 1, onSelect: (i) => goToTab(context, book, from: 1, to: i)),
        ),
      ],
    );
  }

  Widget _block(BuildContext context, Subject s, int weekday, bool isToday) {
    final top = _gridTop + (s.hour - _firstHour + s.minute / 60) * _hourH + 2;
    final price = (s.periods * book.pricePerPeriod).round();
    return Positioned(
      left: _colX(weekday),
      top: top,
      width: 56,
      height: s.periods * _hourH - 4,
      child: GestureDetector(
        onTap: () => Navigator.of(context).push(slideRoute(SubjectDetailScreen(book: book, subject: s))),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 6, 4, 0),
          decoration: BoxDecoration(
            color: isToday ? AppColors.mint500 : AppColors.white,
            borderRadius: BorderRadius.circular(10),
            border: isToday ? null : Border.all(color: AppColors.mint500),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.shortName, style: noto(12, w700), maxLines: 1, overflow: TextOverflow.clip),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formatWon(price),
                  maxLines: 1,
                  style: noto(10, w400, color: isToday ? AppColors.neutral700 : AppColors.neutral600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _nowLine(int weekday) {
    final n = book.now();
    final hours = n.hour + n.minute / 60;
    if (weekday > 5 || hours < _firstHour || hours > _lastHour + 1) return const [];
    final y = _gridTop + (hours - _firstHour) * _hourH;
    final x = _colX(weekday) - 4;
    return [
      Positioned(
        left: x + 4,
        right: 8,
        top: y - 1,
        child: Container(height: 2, color: AppColors.mint500),
      ),
      Positioned(
        left: x,
        top: y - 4.5,
        child: Container(
          width: 9,
          height: 9,
          decoration: const BoxDecoration(color: AppColors.mint500, shape: BoxShape.circle),
        ),
      ),
    ];
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.label, required this.value, required this.unit, required this.chart});

  final String label;
  final Widget value;
  final String unit;
  final Widget chart;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 167,
      height: 84,
      decoration: whiteCard(20),
      child: Stack(
        children: [
          Positioned(
            left: 14,
            top: 12,
            child: Text(label, style: noto(12, w400, color: AppColors.neutral600)),
          ),
          Positioned(
            left: 14,
            top: 36,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                value,
                const SizedBox(width: 2),
                Text(unit, style: noto(13, w500)),
              ],
            ),
          ),
          Positioned(right: 14, bottom: 12, child: chart),
        ],
      ),
    );
  }
}

class _Bars extends StatelessWidget {
  const _Bars();

  @override
  Widget build(BuildContext context) {
    const heights = [12.0, 20.0, 30.0, 17.0];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 4; i++) ...[
          Container(
            width: 4,
            height: heights[i],
            decoration: BoxDecoration(
              color: i == 2 ? AppColors.mint500 : AppColors.neutral200,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (i < 3) const SizedBox(width: 3),
        ],
      ],
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.rate});

  final double rate;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 32,
    height: 32,
    child: CircularProgressIndicator(
      value: rate.clamp(0.0, 1.0),
      strokeWidth: 6,
      color: AppColors.mint500,
      backgroundColor: AppColors.neutral200,
    ),
  );
}

class _Dots extends StatelessWidget {
  const _Dots({required this.total, required this.done});

  final int total;
  final int done;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < total; i++) ...[
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i < done ? AppColors.mint500 : null,
            border: i < done ? null : Border.all(color: AppColors.neutral300),
          ),
        ),
        if (i < total - 1) const SizedBox(width: 4),
      ],
    ],
  );
}

class _Spark extends StatelessWidget {
  const _Spark({required this.values});

  final List<int> values;

  @override
  Widget build(BuildContext context) => CustomPaint(size: const Size(42, 16), painter: _SparkPainter(values));
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.values);

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final maxV = math.max(1, values.reduce(math.max));
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * i / (values.length - 1);
      final y = size.height - size.height * values[i] / maxV;
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.mint500
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_SparkPainter old) => old.values != values;
}
