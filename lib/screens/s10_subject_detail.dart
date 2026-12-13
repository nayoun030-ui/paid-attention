import 'dart:math';

import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class SubjectDetailScreen extends StatelessWidget {
  const SubjectDetailScreen({super.key, required this.book, required this.subject});

  final AttendanceBook book;
  final Subject subject;

  @override
  Widget build(BuildContext context) {
    final sessions = book.sessionsOfSubject(subject);
    final past = sessions.where((s) => !book.isUpcoming(s)).length;
    final price = (subject.periods * book.pricePerPeriod).round();
    final rate = (book.subjectRate(subject) * 100).round();
    final lost = book.lostOfSubject(subject);
    final kept = book.keptOfSubject(subject);
    final absences = book.absencesOf(subject);
    final limit = book.absenceLimit(subject);
    final lateMin = sessions.fold(0, (sum, s) => sum + book.lateMinutesOf(s));
    final excused = sessions.where((s) => book.statusOf(s) == AttendStatus.excused).length;
    final history = sessions.where((s) => book.statusOf(s) != null).toList().reversed.toList();

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.neutral100, shape: BoxShape.circle),
                    child: Text('←', style: noto(18, w700)),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(subject.name, style: noto(26, w700, height: 31 / 26)),
                      const SizedBox(height: 4),
                      Text(
                        '1회 ${formatWon(price)}원 · 회수율 $rate%',
                        style: noto(14, w400, color: AppColors.neutral600, height: 17 / 14),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('이번 학기 이 과목에서 날린 돈', style: noto(12, w500, color: AppColors.neutral600)),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(formatWon(lost), style: pixel(30, color: AppColors.red600)),
                          const SizedBox(width: 3),
                          Text('원', style: noto(13, w700, color: AppColors.red600)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '결석 $absences · 지각 $lateMin분 · 공결 $excused',
                              style: noto(12, w400, color: AppColors.neutral600),
                            ),
                          ),
                          Text('지킨 돈 ${formatWon(kept)}원', style: noto(12, w700, color: AppColors.mint700)),
                        ],
                      ),
                    ],
                  ),
                  bottom: 14,
                ),
                const SizedBox(height: 12),
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('수업 ${sessions.length}번 · 초 ${sessions.length}자루', style: noto(15, w700)),
                          Text('$past번째까지', style: noto(12, w400, color: AppColors.neutral600)),
                        ],
                      ),
                      const SizedBox(height: 10),
                      _CandleRow(book: book, sessions: sessions),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 14,
                        children: [
                          _legend(AppColors.mint500, '출석'),
                          _legend(const Color(0xFF84D9D1), '지각'),
                          _legend(AppColors.red600, '결석 · 녹음'),
                          _legend(AppColors.neutral300, '남은 수업'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _LimitBanner(used: absences, limit: limit),
                const SizedBox(height: 10),
                _card(
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('출결 이력', style: noto(14, w700, height: 17 / 14)),
                      const SizedBox(height: 4),
                      if (history.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text('아직 기록이 없어요', style: noto(13, w400, color: AppColors.neutral500)),
                        ),
                      for (final s in history) _historyRow(s),
                    ],
                  ),
                  top: 14,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(Widget child, {double top = 16, double bottom = 16}) => Container(
    width: double.infinity,
    padding: EdgeInsets.fromLTRB(18, top, 18, bottom),
    decoration: whiteCard(24),
    child: child,
  );

  Widget _legend(Color c, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: 8,
        height: 8,
        decoration: BoxDecoration(color: c, shape: BoxShape.circle),
      ),
      const SizedBox(width: 5),
      Text(
        label,
        style: noto(11, w400, color: AppColors.neutral600, height: 13 / 11),
      ),
    ],
  );

  Widget _historyRow(ClassSession s) {
    final status = book.statusOf(s)!;
    final price = book.priceOf(s).round();
    final (label, amount, color) = switch (status) {
      AttendStatus.attended => ('출석', '+${formatWon(price)}', AppColors.mint700),
      AttendStatus.late => (
        '지각 ${book.lateMinutesOf(s)}분',
        book.lostOf(s).round() == 0 ? '+${formatWon(book.keptOf(s).round())}' : '-${formatWon(book.lostOf(s).round())}',
        book.lostOf(s).round() == 0 ? AppColors.mint700 : AppColors.red600,
      ),
      AttendStatus.absent => (
        '결석 · 초가 녹았어요${book.reasonOf(s) == null ? '' : ' · ${book.reasonOf(s)}'}',
        '-${formatWon(price)}',
        AppColors.red600,
      ),
      AttendStatus.excused => ('공결 · 증발에서 뺐어요', '0', AppColors.neutral500),
      AttendStatus.cancelled => ('휴강', '0', AppColors.neutral500),
    };
    return Container(
      height: 51,
      padding: const EdgeInsets.only(top: 11),
      alignment: Alignment.topLeft,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.neutral100)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${s.date.month}/${s.date.day} (${weekdayKo[s.date.weekday]})',
                  style: noto(13, w700, height: 16 / 13),
                ),
                const SizedBox(height: 1),
                Text(
                  label,
                  style: noto(11, w400, color: AppColors.neutral600, height: 13 / 11),
                ),
              ],
            ),
          ),
          Text(amount, style: noto(13, w500, color: color)),
        ],
      ),
    );
  }
}

class _CandleRow extends StatelessWidget {
  const _CandleRow({required this.book, required this.sessions});

  final AttendanceBook book;
  final List<ClassSession> sessions;

  static const _w = 12.0, _h = 70.0, _top = 30.0;

  @override
  Widget build(BuildContext context) {
    final n = sessions.length;
    final step = n <= 1 ? 0.0 : min(19.43, (314 - 10 - _w) / (n - 1));
    return Column(
      children: [
        SizedBox(
          height: 130,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 100,
                child: Container(
                  height: 22,
                  decoration: BoxDecoration(color: AppColors.neutral200, borderRadius: BorderRadius.circular(11)),
                ),
              ),
              for (var i = 0; i < n; i++) ..._candle(sessions[i], 5 + step * i),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < n; i++)
                Text(
                  n > 20 && i % 2 == 1 ? '' : '${i + 1}',
                  style: inter(9, w400, color: AppColors.neutral500).copyWith(height: 11 / 9),
                ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _candle(ClassSession s, double x) {
    final status = book.isUpcoming(s) ? null : book.statusOf(s);
    Widget box(double top, double h, {Color? fill}) => Positioned(
      left: x,
      top: top,
      width: _w,
      height: h,
      child: Container(
        decoration: BoxDecoration(
          color: fill,
          border: fill == null ? Border.all(color: AppColors.neutral300, width: 1.5) : null,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
    Widget wick(double top) => Positioned(
      left: x + _w / 2 - 1,
      top: top - 7,
      child: Container(width: 2, height: 7, color: AppColors.ink),
    );
    Widget drip() => Positioned(
      left: x - 3,
      top: 95,
      child: Container(
        width: 18,
        height: 13,
        decoration: const BoxDecoration(
          color: AppColors.red600,
          borderRadius: BorderRadius.vertical(top: Radius.circular(9), bottom: Radius.circular(4)),
        ),
      ),
    );
    switch (status) {
      case AttendStatus.attended:
        return [box(_top, _h, fill: AppColors.mint500), wick(_top)];
      case AttendStatus.late:
        final keptRatio = book.priceOf(s) == 0 ? 1.0 : (1 - book.lostOf(s) / book.priceOf(s)).clamp(0.2, 1.0);
        final keep = _h * keptRatio;
        return [
          box(_top, _h - keep),
          box(_top + _h - keep, keep, fill: AppColors.mint500),
          wick(_top + _h - keep),
          drip(),
        ];
      case AttendStatus.absent:
        return [box(_top, _h - 8), box(_top + _h - 8, 8, fill: AppColors.mint500), wick(_top + _h - 8), drip()];
      default:
        return [box(_top, _h)];
    }
  }
}

class _LimitBanner extends StatelessWidget {
  const _LimitBanner({required this.used, required this.limit});

  final int used;
  final int limit;

  @override
  Widget build(BuildContext context) {
    final left = limit - used;
    final danger = limit > 0 && left <= 1;
    final (title, bg, fg) = used == 0
        ? ('아직 한 자루도 안 녹았어요', AppColors.mint100, AppColors.mint800)
        : left <= 0
        ? ('$used자루 녹았어요 · 결석 한도를 다 썼어요', AppColors.red50, AppColors.red600)
        : danger
        ? ('$used자루 녹았어요 · 한 번 더 녹으면 F 위험', AppColors.red50, AppColors.red600)
        : ('$used자루 녹았어요 · 아직 $left번 여유', AppColors.yellow100, AppColors.yellow800);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        children: [
          svg('flame', width: 16, height: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: noto(14, w700, color: fg, height: 17 / 14),
                ),
                const SizedBox(height: 2),
                Text(
                  '결석 한도 $limit번 중 $used번 사용',
                  style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
