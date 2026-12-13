import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../sound.dart';
import '../widgets/common.dart';

class ReportScreen extends StatelessWidget {
  const ReportScreen({super.key, required this.book});

  final AttendanceBook book;

  static (String, String) gradeOf(double r) => switch (r) {
    >= 1.0 => ('A+', '출석의 신 · 교수님 최애'),
    >= 0.95 => ('A0', '교수님이 이름 외움'),
    >= 0.9 => ('B+', '맨 앞줄은 아님'),
    >= 0.8 => ('B0', '출튀 의혹 있음'),
    >= 0.7 => ('C+', '자체휴강 장인'),
    _ => ('F', '등록금 기부 천사'),
  };

  static String titleOf(double r) => switch (r) {
    >= 0.95 => '본전 뽑은 자',
    >= 0.85 => '거의 성실한 대학생',
    >= 0.7 => '반쯤 휴학생',
    _ => '등록금 기부 천사',
  };

  static const _excuse = {
    '늦잠': '알람 5개도 못 이김',
    '알바': '돈 벌러 가서 돈 잃음',
    '아파서': '진짜 아팠음 (아마도)',
    '그냥': '그냥이 제일 무서움',
    '공결': '합법적 결석',
    '기타': '말 못 할 사연',
  };

  static Color _gradeColor(String g) => switch (g[0]) {
    'A' => AppColors.mint700,
    'B' => AppColors.ink,
    'C' => AppColors.yellow700,
    _ => AppColors.red600,
  };

  @override
  Widget build(BuildContext context) {
    final data = book.data;
    final subjects = data.subjects;
    final rate = book.recoveryRate();
    final kept = book.keptTotal;
    final lost = book.lostTotal;
    final skipped = subjects.fold(0, (sum, s) => sum + book.absencesOf(s));
    final reasons = book.reasonStats;
    final top = reasons.isEmpty ? null : reasons.first;
    final unit = data.activeUnits.first;
    final semester = '${data.start.year}-${data.start.month >= 8 ? 2 : 1}학기';
    final muted = AppColors.neutral600;
    final over = book.semesterOver; // 종강 전엔 '미리보기' 성적표

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 130),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                    onTap: () => Navigator.maybePop(context),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 36, 24, 8),
                      child: Text('←', style: noto(20, w700)),
                    ),
                  ),
                ),
                SizedBox(
                  height: 150,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned(
                        left: 4,
                        top: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              over ? '$semester 비공식 성적표' : '$semester 중간 성적표 · 지금까지 기록 기준',
                              style: noto(12, w500, color: muted),
                            ),
                            const SizedBox(height: 4),
                            Text('본전 회수율', style: noto(26, w700, height: 1.1)),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                Text('${(rate * 100).round()}', style: pixel(46)),
                                const SizedBox(width: 4),
                                Text('%', style: noto(18, w700)),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 28,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(14)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text('🏆 칭호', style: noto(12, w500, color: AppColors.neutral300, height: 1)),
                                  const SizedBox(width: 8),
                                  Text(titleOf(rate), style: noto(13, w700, color: AppColors.mint500, height: 1)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        right: 6,
                        top: 6,
                        child: Transform.rotate(angle: -0.22, child: _stamp(data, over))
                            .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                            .scaleXY(begin: 2.2, end: 1, delay: 300.ms, duration: 260.ms, curve: Curves.easeIn)
                            .fadeIn(delay: 300.ms, duration: 120.ms)
                            .shake(delay: 560.ms, hz: 6, offset: const Offset(2, 0), duration: 200.ms),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                  decoration: whiteCard(24),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text('과목', style: noto(11, w500, color: muted)),
                          const Spacer(),
                          Text('회수율', style: noto(11, w500, color: muted)),
                          const SizedBox(width: 26),
                          SizedBox(
                            width: 36,
                            child: Text(
                              '학점',
                              textAlign: TextAlign.center,
                              style: noto(11, w500, color: muted),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      for (final (i, s) in subjects.indexed) _gradeRow(s, book.subjectRate(s), i),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _meme(
                        AppColors.red50,
                        '자체휴강',
                        '$skipped회',
                        '국밥 ${(lost / 9000).toStringAsFixed(1)}그릇 증발',
                        AppColors.red600,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _meme(
                        AppColors.mint100,
                        '지킨 돈',
                        '${formatWon(kept)}원',
                        unit.describe(kept),
                        AppColors.mint800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _meme(
                        AppColors.yellow100,
                        '최다 핑계',
                        top == null ? '없음' : '${top.reason} ${top.count}회',
                        top == null ? '핑계 없는 무결점' : _excuse[top.reason] ?? '말 못 할 사연',
                        AppColors.yellow800,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _meme(
                        AppColors.neutral100,
                        '아침잠 50분 값',
                        '${formatWon(book.pricePerPeriod.round())}원',
                        '1교시 = 이 돈 주고 잔 셈',
                        AppColors.neutral700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Center(
                  child: Text('다음 학기의 나: "이번엔 진짜 다 간다" (아님)', style: noto(12, w500, color: muted)),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          right: 24,
          bottom: 34,
          child: GestureDetector(
            onTap: () {
              Sfx.blow.play();
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('성적표를 복사했어요 · 단톡방에 자랑해 보세요')));
              Clipboard.setData(ClipboardData(text: _shareText(rate, kept, skipped, top?.reason))).catchError((_) {});
            },
            child: Container(
              height: 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.mint500,
                borderRadius: BorderRadius.circular(999),
                boxShadow: AppShadows.cardBrand,
              ),
              child: Text(over ? '후 — 불고 공유하기 🎂' : '지금까지 성적표 공유하기', style: noto(17, w700)),
            ),
          ),
        ),
      ],
    );
  }

  /// 종강 후: 빨간 "종강 · 탈출 성공" / 종강 전: 회색 "미리보기 · 종강까지 D-n"
  Widget _stamp(OnboardingData data, bool over) {
    final c = over ? AppColors.red600 : AppColors.neutral500;
    return Container(
      width: 96,
      height: 74,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: c, width: 3),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(over ? '종강' : '미리보기', style: noto(over ? 26 : 19, w700, color: c, height: 1.05)),
          const SizedBox(height: 2),
          Text(
            over ? '${data.end.month}.${data.end.day} 탈출 성공' : '종강까지 D-${book.daysToEnd}',
            style: noto(10, w700, color: c, height: 1.2),
          ),
        ],
      ),
    );
  }

  Widget _gradeRow(Subject s, double r, int i) {
    final (grade, quip) = gradeOf(r);
    return Container(
      height: 52,
      decoration: i == 0
          ? null
          : const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.neutral200)),
            ),
      child: Row(
        children: [
          SizedBox(
            width: 10,
            height: 34,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: 8,
                height: 6 + 28 * r.clamp(0.0, 1.0),
                decoration: BoxDecoration(
                  color: r >= 0.9 ? AppColors.mint500 : AppColors.mint100,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(3)),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  s.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: noto(14, w700, height: 17 / 14),
                ),
                const SizedBox(height: 2),
                Text(
                  quip,
                  style: noto(11, w400, color: AppColors.neutral600, height: 13 / 11),
                ),
              ],
            ),
          ),
          Text(formatRate(r), style: inter(13, w500)),
          const SizedBox(width: 18),
          SizedBox(
            width: 36,
            child:
                Text(
                      grade,
                      textAlign: TextAlign.center,
                      style: pixel(20, color: _gradeColor(grade)),
                    )
                    .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .scaleXY(begin: 1.8, end: 1, delay: (700 + 120 * i).ms, duration: 220.ms, curve: Curves.easeOutBack)
                    .fadeIn(delay: (700 + 120 * i).ms, duration: 120.ms),
          ),
        ],
      ),
    );
  }

  Widget _meme(Color bg, String label, String value, String caption, Color accent) => Container(
    height: 92,
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: noto(11, w500, color: accent)),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: noto(20, w700, height: 1.2)),
        ),
        const Spacer(),
        Text(
          caption,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: noto(11, w400, color: AppColors.neutral700),
        ),
      ],
    ),
  );

  String _shareText(double rate, int kept, int skipped, String? topReason) =>
      '📜 [Paid Attention] ${book.data.start.year} 종강 비공식 성적표${book.semesterOver ? '' : ' (미리보기)'}\n'
      '본전 회수율 ${formatRate(rate)} · 칭호 「${titleOf(rate)}」\n'
      '자체휴강 $skipped회${topReason == null ? '' : ' (최다 핑계: $topReason)'} · 지킨 돈 ${formatWon(kept)}원\n'
      '낸 만큼 듣자 🎂';
}
