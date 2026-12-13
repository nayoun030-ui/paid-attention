import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 's03_timetable.dart';
import 's11_settings.dart';

class NoClassScreen extends StatefulWidget {
  const NoClassScreen({super.key, required this.data, this.book});
  final OnboardingData data;
  final AttendanceBook? book;

  @override
  State<NoClassScreen> createState() => _NoClassScreenState();
}

class _NoClassScreenState extends State<NoClassScreen> {
  OnboardingData get d => widget.data;
  AttendanceBook? get book => widget.book;

  DateTime? get _firstEditable => book?.today.add(const Duration(days: 1));

  bool _canRemove(Holiday h) => h.custom && (_firstEditable == null || !h.date.isBefore(_firstEditable!));

  void _edit(void Function(OnboardingData d) change) {
    setState(() => book == null ? change(d) : book!.changeHolidays(change));
  }

  Future<void> _addHoliday() async {
    final r = await showModalBottomSheet<({DateTime date, String name})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddHolidaySheet(data: d, firstAllowed: _firstEditable),
    );
    if (r == null || !mounted) return;
    _edit((d) => d.addHoliday(r.date, r.name));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          d.subjects.isEmpty
              ? '${r.date.month}/${r.date.day} ${r.name} 추가'
              : '${r.date.month}/${r.date.day} ${r.name} 추가 · 1교시 ${formatWon(d.pricePerPeriod().round())}원',
        ),
      ),
    );
  }

  Widget _holidayRow(Holiday h) {
    final lost = d.subjectsOn(h.date);
    // 온보딩에선 아직 시간표 전이라 과목을 모른다 → 요일만 보고 안내
    final sub = d.subjects.isEmpty
        ? (h.date.weekday > 5 ? '주말이라 영향 없어요' : '이 날 수업은 빼고 계산해요')
        : lost.isEmpty
        ? '원래 수업 없는 날'
        : '${lost.map((s) => s.name).join(' · ')} 1회${lost.length > 1 ? '씩' : ''} 빠짐';
    return Container(
      width: 342,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.neutral200)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${h.date.month}월 ${h.date.day}일 (${weekdayKo[h.date.weekday]}) · ${h.longLabel}',
                  style: noto(14, w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 1),
                Text(
                  sub,
                  style: noto(12, w400, color: AppColors.neutral600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (h.custom) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(10)),
              child: Text('직접', style: noto(11, w700, color: AppColors.mint800)),
            ),
            if (_canRemove(h))
              GestureDetector(
                onTap: () => _edit((d) => d.removeHoliday(h)),
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.only(left: 8, top: 4, bottom: 4),
                  child: Icon(Icons.close_rounded, size: 18, color: AppColors.neutral500),
                ),
              ),
          ],
        ],
      ),
    );
  }

  static const _lineWidth = 342.0;

  double _x(DateTime t) {
    final total = d.end.difference(d.start).inDays;
    final x = t.difference(d.start).inDays / total * _lineWidth;
    return x.clamp(0, _lineWidth);
  }

  List<Widget> _timeline() {
    final today = DateTime.now();
    final todayX = _x(DateTime(today.year, today.month, today.day));
    final ink = AppColors.ink;
    final widgets = <Widget>[
      Positioned(
        left: 0,
        top: 63,
        width: _lineWidth,
        height: 2,
        child: ColoredBox(color: ink),
      ),
      Positioned(left: 0, top: 57, width: 1, height: 14, child: ColoredBox(color: ink)),
      Positioned(left: 341, top: 57, width: 1, height: 14, child: ColoredBox(color: ink)),
    ];
    final weekWidth = _lineWidth / (d.end.difference(d.start).inDays / 7);
    for (var x = weekWidth; x < _lineWidth - 4; x += weekWidth) {
      if ((x - todayX).abs() < 8) continue;
      widgets.add(
        Positioned(
          left: x,
          top: 60,
          width: 1,
          height: 8,
          child: const ColoredBox(color: AppColors.neutral200),
        ),
      );
    }
    for (var i = 0; i < d.holidays.length; i++) {
      final h = d.holidays[i];
      final x = _x(h.date);
      final stemTop = i.isEven ? 35.0 : 15.0;
      widgets.addAll([
        Positioned(
          left: x,
          top: stemTop,
          width: 1,
          height: 57 - stemTop,
          child: ColoredBox(color: ink),
        ),
        Positioned(left: x - 7, top: 57, child: _dot('holiday_dot')),
        _centeredLabel(x, stemTop - 16, h.label),
      ]);
    }
    widgets.addAll([
      Positioned(
        left: todayX,
        top: 34,
        width: 1,
        height: 29,
        child: ColoredBox(color: ink),
      ),
      Positioned(left: todayX - 6.5, top: 56, child: _dot('holiday_today')),
      _centeredLabel(todayX, 15, 'Today !'),
    ]);
    final small = noto(11, w500, color: AppColors.neutral600);
    widgets.addAll([
      Positioned(left: 0, top: 79, child: Text('${d.start.month}/${d.start.day} 개강', style: small)),
      Positioned(right: 0, top: 79, child: Text('${d.end.month}/${d.end.day} 종강', style: small)),
    ]);
    return widgets;
  }

  Widget _dot(String name) => svg(name, width: 14, height: 14);

  Widget _centeredLabel(double x, double top, String text) => Positioned(
    left: x - 60,
    top: top,
    width: 120,
    child: Center(child: Text(text, style: noto(12, w700))),
  );

  @override
  Widget build(BuildContext context) {
    final missed = d.missedByHoliday();
    final before = d.pricePerPeriod(skipHolidays: false).round();
    final after = d.pricePerPeriod().round();
    final noTimetable = d.subjects.isEmpty;
    final offWeekdays = d.holidays.where((h) => h.date.weekday <= 5).length;
    final muted = AppColors.neutral600;
    return FigmaCanvas(
      children: [
        if (book == null) const StepDots(step: 5),
        const Title2('수업 없는 날을', '확인해요', top: 83),
        Positioned(
          left: 24,
          top: 207,
          width: _lineWidth,
          height: 130,
          child: Stack(clipBehavior: Clip.none, children: _timeline()),
        ),
        Positioned(
          left: 24,
          top: 334,
          width: 346,
          height: 186,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final h in d.holidays) Align(alignment: Alignment.centerLeft, child: _holidayRow(h)),
                const SizedBox(height: 2),
                GestureDetector(
                  onTap: _addHoliday,
                  child: Container(
                    height: 31,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.mint500,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppShadows.cardBrand,
                    ),
                    child: Text('+ 휴일 추가', style: noto(11, w700)),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
        Positioned(
          left: 32,
          top: 528,
          child: noTimetable
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('쉬는 평일', style: noto(14, w500, color: muted)),
                        const SizedBox(width: 8),
                        Text('$offWeekdays', style: pixel(34)),
                        const SizedBox(width: 8),
                        Text('일', style: noto(16, w700)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('시간표를 넣으면 이 날 수업은 가격에서 빠져요', style: noto(12, w400, color: muted)),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text('1교시', style: noto(14, w500, color: muted)),
                        const SizedBox(width: 8),
                        Text(
                          formatWon(before),
                          style: noto(18, w500, color: muted, decoration: TextDecoration.lineThrough),
                        ),
                        const SizedBox(width: 8),
                        Text('→', style: inter(18, w500, color: muted)),
                        const SizedBox(width: 8),
                        Text(formatWon(after), style: pixel(34)),
                        const SizedBox(width: 8),
                        Text('원', style: noto(16, w700)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('수업 ${missed.length}회가 빠져서 1교시 가격이 올라가요', style: noto(12, w400, color: muted)),
                  ],
                ),
        ),
        Positioned(
          left: 24,
          top: 598,
          width: 342,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: const BoxDecoration(
              border: Border.symmetric(horizontal: BorderSide(color: AppColors.neutral200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('시험 주간 제외', style: noto(14, w700)),
                    Text('8주차 · ${d.weeks}주차 수업은 가격에서 빼요', style: noto(11, w400, color: AppColors.neutral600)),
                  ],
                ),
                _Toggle(
                  value: d.excludeExamWeeks,
                  onChanged: (v) => setState(
                    () => book == null ? d.excludeExamWeeks = v : book!.changeHolidays((x) => x.excludeExamWeeks = v),
                  ),
                ),
              ],
            ),
          ),
        ),
        // 결석 한도: 학칙에 맞춰 1/4 · 1/3 중 고른다 (과목마다 수업 수 × 비율)
        Positioned(
          left: 24,
          top: 668,
          width: 342,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.neutral200)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('결석 한도', style: noto(14, w700)),
                    Text('수업의 몇 분의 1을 넘게 빠지면 F인지', style: noto(11, w400, color: AppColors.neutral600)),
                  ],
                ),
                _RatioPicker(
                  value: d.absenceDenominator,
                  onChanged: (v) => setState(() {
                    d.absenceDenominator = v;
                    book?.notifyChanged();
                  }),
                ),
              ],
            ),
          ),
        ),
        BottomPillButton(
          label: book == null ? '다음' : '완료',
          onTap: () =>
              book == null ? Navigator.push(context, slideRoute(TimetableScreen(data: d))) : Navigator.pop(context),
        ),
      ],
    );
  }
}

/// 1/4 · 1/3 두 칸짜리 고르기
class _RatioPicker extends StatelessWidget {
  const _RatioPicker({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(18)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final n in const [4, 3])
            GestureDetector(
              onTap: () => onChanged(n),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 54,
                height: 30,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: value == n ? AppColors.mint500 : Colors.transparent,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text('1/$n', style: noto(13, value == n ? w700 : w500)),
              ),
            ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 64,
        height: 36,
        padding: const EdgeInsets.all(4),
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          color: value ? AppColors.mint500 : AppColors.neutral100,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
