import 'dart:async';

import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class FreeDayPanel extends StatefulWidget {
  const FreeDayPanel({super.key, required this.book, required this.onOpenUnrecorded});

  final AttendanceBook book;
  final VoidCallback onOpenUnrecorded;

  @override
  State<FreeDayPanel> createState() => _FreeDayPanelState();
}

class _FreeDayPanelState extends State<FreeDayPanel> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    if (!captureMode) _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final next = book.nextSession;
    final now = book.now();
    final left = next == null ? Duration.zero : next.startsAt.difference(now);
    final days = left.inDays;
    final hh = two(left.inHours % 24), mm = two(left.inMinutes % 60);
    final countdown = days > 0 ? '$days일 $hh:$mm' : '$hh:$mm';
    final big = days == 0;
    final progress = (1 - left.inMinutes / (7 * 24 * 60)).clamp(0.0, 1.0);
    final nextWeek = book.nextWeekSessions;
    final nextWeekWon = nextWeek.fold(0.0, (sum, s) => sum + book.priceOf(s)).round();
    final unrecorded = book.unrecordedCount;
    final holiday = book.data.holidays.where((h) => DateUtils.isSameDay(h.date, book.today)).firstOrNull;
    final missed = holiday == null
        ? const <Subject>[]
        : book.data.subjects.where((s) => s.weekdays.contains(book.today.weekday)).toList();

    final rows = <Widget>[
      if (holiday != null) ...[
        _row('빠진 수업', missed.isEmpty ? '없음' : missed.map((s) => '${s.name} 1번').join(' · '), AppColors.white),
        _row('1교시 가격', '이미 반영돼 있어요', AppColors.white),
      ] else
        _row('다음 주 수업', '${nextWeek.length}번 · ${formatWon(nextWeekWon)}원', AppColors.white),
      if (unrecorded > 0 && holiday == null)
        GestureDetector(
          onTap: widget.onOpenUnrecorded,
          child: _row('기록 안 한 수업', '$unrecorded개 정리하기 →', AppColors.yellow100, bold: true),
        ),
    ];
    return SizedBox(
      width: 342,
      height: 508 + rows.length * 44,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(left: 0, top: 0, width: 342, height: 392, child: Container(decoration: whiteCard(22))),
          Positioned(
            left: 48,
            top: 53,
            width: 246,
            height: 246,
            child: CircularProgressIndicator(
              value: progress,
              strokeWidth: 10,
              strokeCap: StrokeCap.round,
              color: AppColors.mint500,
              backgroundColor: AppColors.neutral100,
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 120,
            child: Center(
              child: Text(
                '다음 수업까지',
                style: noto(13, w400, color: AppColors.neutral600, height: 16 / 13),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 140,
            child: Center(
              child: Text(
                next == null ? '종강!' : countdown,
                style: big ? pixel(40).copyWith(height: 51 / 40) : pixel(30).copyWith(height: 38 / 30),
              ),
            ),
          ),
          if (next != null)
            Positioned(
              left: 0,
              right: 0,
              top: big ? 195 : 182,
              child: Center(
                child: Container(
                  height: 26,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(14)),
                  child: Text(
                    '${weekdayKo[next.date.weekday]} ${two(next.subject.hour)}:${two(next.subject.minute)} ${next.subject.name}',
                    style: noto(12, w500, height: 14 / 12),
                  ),
                ),
              ),
            ),
          Positioned(left: -4, top: 408, child: svg('candle_sleep', width: 80, height: 93)),
          Positioned(
            left: 58,
            top: 408,
            child: Text(
              'z z',
              style: noto(12, w700, color: AppColors.neutral500, height: 14 / 12),
            ),
          ),
          Positioned(left: 83, top: 434, child: svg('bubble_tail', width: 12, height: 20)),
          Positioned(
            left: 95,
            top: 423,
            width: 248,
            height: 68,
            child: Container(
              padding: const EdgeInsets.only(left: 18, top: 16),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: AppShadows.cardNeutral,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    holiday != null
                        ? '${holiday.longLabel}이라 쉬어요'
                        : book.today.weekday > 5
                        ? '오늘은 쉬는 ${weekdayKo[book.today.weekday]}요일'
                        : '오늘은 원래 수업이 없는 ${weekdayKo[book.today.weekday]}요일',
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.ellipsis,
                    style: noto(15, w700, height: 18 / 15),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    holiday != null ? '공휴일은 미리 넣어 뒀어요' : '지킬 돈도 날아갈 돈도 없는 날이에요',
                    style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                  ),
                ],
              ),
            ),
          ),
          for (var i = 0; i < rows.length; i++) Positioned(left: 0, top: 508 + i * 44.0, width: 342, child: rows[i]),
        ],
      ),
    );
  }

  Widget _row(String label, String value, Color bg, {bool bold = false}) {
    final yellow = bg == AppColors.yellow100;
    final labelColor = yellow ? AppColors.yellow800 : AppColors.neutral600;
    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: yellow ? null : Border.all(color: AppColors.neutral200),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: noto(13, w400, color: labelColor, height: 16 / 13),
          ),
          Text(
            value,
            style: noto(13, bold ? w700 : w500, color: yellow ? AppColors.yellow800 : AppColors.ink, height: 16 / 13),
          ),
        ],
      ),
    );
  }
}
