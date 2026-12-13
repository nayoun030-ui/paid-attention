import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/wheel.dart';
import 's25_no_class.dart';

class SemesterScreen extends StatefulWidget {
  const SemesterScreen({super.key, required this.data, this.book});
  final OnboardingData data;

  final AttendanceBook? book;

  @override
  State<SemesterScreen> createState() => _SemesterScreenState();
}

class _SemesterScreenState extends State<SemesterScreen> {
  OnboardingData get d => widget.data;
  bool get _settings => widget.book != null;
  bool editingStart = true;

  late DateTime _start = d.start;
  late DateTime _end = d.end;
  int get _weeks => ((_end.difference(_start).inDays + 1) / 7).ceil();

  DateTime get _date => editingStart ? _start : _end;

  void _setDate(int month, int day) {
    final year = _start.year;
    final last = DateTime(year, month + 1, 0).day;
    final next = DateTime(year, month, day.clamp(1, last));
    setState(() => editingStart ? _start = next : _end = next);
    if (!_settings) {
      d
        ..start = _start
        ..end = _end;
    }
  }

  void _save() {
    widget.book!.changeHolidays(
      (data) => data
        ..start = _start
        ..end = _end,
    );
    Navigator.pop(context);
  }

  String _label(DateTime t) => '${t.month}월 ${t.day}일 (${weekdayKo[t.weekday]})';

  Widget _dateCard(String title, DateTime date, bool selected) {
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => editingStart = title == '개강'),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? AppColors.mint500 : AppColors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: selected ? AppShadows.cardBrand : AppShadows.cardNeutral,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: noto(12, w500, color: selected ? AppColors.neutral700 : AppColors.neutral600)),
              const SizedBox(height: 2),
              Text(_label(date), style: noto(16, w700)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final daysInMonth = DateTime(_date.year, _date.month + 1, 0).day;
    final wheelLabel = noto(12, w500, color: AppColors.neutral600);
    return FigmaCanvas(
      children: [
        if (!_settings) const StepDots(step: 4),
        if (_settings)
          Positioned(
            left: 8,
            top: 20,
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back_rounded, color: AppColors.ink),
            ),
          ),
        const Title2('이번 학기는', '언제부터 언제까지?', top: 81),
        Positioned(
          left: 24,
          top: 182,
          width: 342,
          child: Row(
            children: [
              _dateCard('개강', _start, editingStart),
              const SizedBox(width: 8),
              _dateCard('종강', _end, !editingStart),
            ],
          ),
        ),
        CenteredAt(centerX: 97.5, top: 268, child: Text('월', style: wheelLabel)),
        CenteredAt(centerX: 292.5, top: 268, child: Text('일', style: wheelLabel)),
        Positioned(
          left: 0,
          top: 290,
          width: 390,
          height: 380,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              svg('hourglass_02', width: 390, height: 380),
              Positioned(
                left: 24,
                top: 156,
                width: 342,
                height: 68,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.neutral200),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              CenteredAt(
                centerX: 97.5,
                top: 34.5,
                width: 180,
                child: WheelColumn(
                  values: [for (var m = 1; m <= 12; m++) '$m'],
                  index: _date.month - 1,
                  onChanged: (i) => _setDate(i + 1, _date.day),
                ),
              ),
              CenteredAt(
                centerX: 292.5,
                top: 34.5,
                width: 180,
                child: WheelColumn(
                  values: [for (var day = 1; day <= daysInMonth; day++) '$day'],
                  index: _date.day - 1,
                  onChanged: (i) => _setDate(_date.month, i + 1),
                ),
              ),
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 672,
          child: Center(
            child: Text(
              _settings ? '$_weeks주 · 이미 기록한 수업의 금액은 그대로예요' : '$_weeks주 · 수업 없는 날은 다음 단계에서 확인해요',
              style: noto(12, w400, color: AppColors.neutral600),
            ),
          ),
        ),
        BottomPillButton(
          label: _settings ? '저장하기' : '다음',
          enabled: _end.isAfter(_start),
          onTap: _settings ? _save : () => Navigator.push(context, slideRoute(NoClassScreen(data: d))),
        ),
      ],
    );
  }
}
