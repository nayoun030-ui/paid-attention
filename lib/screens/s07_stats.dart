import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 's05_home.dart';
import 's08_report.dart';
import 's10_subject_detail.dart';
import 'tabs.dart';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.book, this.initialScroll = 0});

  final AttendanceBook book;
  final double initialScroll;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  AttendanceBook get book => widget.book;
  late final _scroll = ScrollController(initialScrollOffset: widget.initialScroll);
  int _unit = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final subjects = [...book.data.subjects]..sort((a, b) => book.subjectRate(b).compareTo(book.subjectRate(a)));

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            controller: _scroll,
            child: SizedBox(
              width: 390,
              child: Stack(
                children: [
                  const SizedBox(width: 390, height: 687),
                  Positioned(left: 24, top: 56, child: _header()),
                  Positioned(
                    left: 20,
                    top: 146,
                    child: SemesterCake(book: book, subjects: subjects),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 410, 20, 140),
                    child: Column(
                      children: [
                        _tiles(),
                        const SizedBox(height: 12),
                        WaxCard(book: book),
                        const SizedBox(height: 14),
                        StreakCard(book: book),
                        const SizedBox(height: 14),
                        LossBySubjectCard(book: book),
                        const SizedBox(height: 14),
                        ReasonCard(book: book),
                        const SizedBox(height: 14),
                        _reportButton(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 760,
          child: PillTabBar(selected: 2, onSelect: (i) => goToTab(context, book, from: 2, to: i)),
        ),
      ],
    );
  }

  Widget _reportButton() => GestureDetector(
    onTap: () => Navigator.of(context).push(slideRoute(ReportScreen(book: book))),
    child: Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(22)),
      child: Row(
        children: [
          const Text('🎂', style: TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.semesterOver ? '종강 비공식 성적표' : '종강 성적표 미리보기 · D-${book.daysToEnd}',
                  style: noto(15, w700, color: AppColors.white, height: 1.2),
                ),
                Text('과목별 학점 · 칭호 · 최다 핑계', style: noto(11, w400, color: AppColors.neutral300, height: 1.3)),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.mint500),
        ],
      ),
    ),
  );

  Widget _header() {
    final week = book.currentWeek.clamp(1, 99);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 26,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(13)),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bar_chart_rounded, size: 14, color: AppColors.mint500),
              const SizedBox(width: 4),
              Text('통계', style: noto(12, w700, color: AppColors.white, height: 1)),
              const SizedBox(width: 6),
              Text('WEEK $week', style: pixel(11, color: AppColors.mint500)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('내 학기 ', style: noto(30, w700, height: 36 / 30)),
            Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: -2,
                  right: -2,
                  bottom: 3,
                  height: 13,
                  child:
                      Container(
                            decoration: BoxDecoration(
                              color: AppColors.mint500.withValues(alpha: 0.45),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          )
                          .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                          .scaleX(begin: 0, end: 1, alignment: Alignment.centerLeft, duration: 420.ms, delay: 150.ms),
                ),
                Text('케이크', style: noto(30, w700, height: 36 / 30)),
              ],
            ),
            const SizedBox(width: 4),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: svg('flame', width: 14, height: 20)
                  .animate(onPlay: (c) => captureMode ? null : c.repeat(reverse: true))
                  .scaleXY(begin: 0.9, end: 1.08, duration: 700.ms, alignment: Alignment.bottomCenter),
            ),
          ],
        ),
      ],
    );
  }

  Widget _tiles() {
    final units = book.data.activeUnits;
    final unit = units[_unit % units.length];
    final kept = book.keptTotal;
    final rate = (book.recoveryRate() * 100).round();
    final target = book.data.targetPercent;
    BoxDecoration deco(Color c, List<BoxShadow> s) =>
        BoxDecoration(color: c, borderRadius: BorderRadius.circular(22), boxShadow: s);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: deco(AppColors.mint500, AppShadows.cardBrand),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: captureMode ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('본전 회수율', style: noto(12, w400, color: AppColors.neutral700)),
                        const SizedBox(height: 4),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text('${(rate * t).round()}', style: pixel(30)),
                            const SizedBox(width: 3),
                            Text('%', style: noto(12, w700)),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          rate >= target ? '목표 $target% 달성!' : '목표까지 ${target - rate}%p',
                          style: noto(11, w700, color: AppColors.mint800, height: 1.2),
                        ),
                      ],
                    ),
                    Positioned(
                      right: -4,
                      bottom: 0,
                      width: 30,
                      height: 76,
                      child: CustomPaint(painter: _RateCandlePainter(rate / 100 * t)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _unit = (_unit + 1) % units.length),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: deco(AppColors.white, AppShadows.cardNeutral),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text('지킨 돈', style: noto(12, w400, color: AppColors.neutral600)),
                        const Spacer(),
                        const _CoinStack(),
                      ],
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: captureMode ? 1 : 0, end: 1),
                            duration: const Duration(milliseconds: 900),
                            curve: Curves.easeOutCubic,
                            builder: (context, t, _) => Text(formatWon((kept * t).round()), style: pixel(20)),
                          ),
                          const SizedBox(width: 3),
                          Text('원', style: noto(12, w700)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 24,
                      padding: const EdgeInsets.only(left: 8, right: 6),
                      decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(12)),
                      child: Row(
                        children: [
                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 180),
                              layoutBuilder: (cur, prev) =>
                                  Stack(alignment: Alignment.centerLeft, children: [...prev, ?cur]),
                              child: Text(
                                unit.describe(kept),
                                key: ValueKey(unit.name),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: noto(11, w700, color: AppColors.mint800, height: 1),
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.swap_horiz_rounded, size: 15, color: AppColors.mint700),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Route<T> tabRoute<T>(Widget page) =>
    PageRouteBuilder<T>(transitionDuration: Duration.zero, pageBuilder: (_, _, _) => page);

class SemesterCake extends StatelessWidget {
  const SemesterCake({super.key, required this.book, required this.subjects});

  final AttendanceBook book;
  final List<Subject> subjects;

  static const candleTop = 40.0;
  static const candleHeight = 110.0;

  double centerX(int i) => 185 + (i - (subjects.length - 1) / 2) * 50;

  @override
  Widget build(BuildContext context) {
    final rates = [for (final s in subjects) book.subjectRate(s)];
    return SizedBox(
          width: 350,
          height: 250,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              svg('stats_cake_base', width: 350, height: 250),
              Positioned.fill(
                child: CustomPaint(
                  painter: _CandlesPainter([for (var i = 0; i < rates.length; i++) (centerX(i), rates[i])]),
                ),
              ),
              for (var i = 0; i < subjects.length; i++)
                Positioned(left: centerX(i) - 13, top: 145, child: svg('stats_drip', width: 26, height: 13)),
              for (var i = 0; i < subjects.length; i++)
                Positioned(
                  left: centerX(i) - 30,
                  width: 60,
                  top: 188,
                  child: Column(
                    children: [
                      Text(
                        formatRate(rates[i]),
                        style: inter(12, w500, color: rates[i] < 0.8 ? AppColors.red600 : AppColors.ink),
                      ),
                      Text(subjects[i].shortName, style: noto(10, w400, color: AppColors.neutral600)),
                    ],
                  ),
                ),
              for (var i = 0; i < subjects.length; i++)
                Positioned(
                  left: centerX(i) - 24,
                  width: 48,
                  top: 20,
                  height: 200,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () =>
                        Navigator.of(context).push(slideRoute(SubjectDetailScreen(book: book, subject: subjects[i]))),
                  ),
                ),
            ],
          ),
        )
        .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
        .fadeIn(duration: 300.ms)
        .moveY(begin: 10, end: 0, curve: Curves.easeOut);
  }
}

class _CandlesPainter extends CustomPainter {
  _CandlesPainter(this.candles);
  final List<(double, double)> candles;

  @override
  void paint(Canvas canvas, Size size) {
    const top = SemesterCake.candleTop, full = SemesterCake.candleHeight, bottom = top + full;
    final body = Paint()..color = AppColors.mint500;
    final stripe = Paint()
      ..color = const Color(0xFF84D9D1)
      ..strokeWidth = 3;
    final dashed = Paint()
      ..color = AppColors.neutral400
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final wick = Paint()
      ..color = AppColors.ink
      ..strokeWidth = 2;

    for (final (cx, rate) in candles) {
      final x = cx - 10;
      final bodyTop = top + full * (1 - rate.clamp(0.0, 1.0));
      if (bodyTop - top > 1) {
        final path = Path()
          ..addRRect(
            RRect.fromRectAndCorners(
              Rect.fromLTRB(x + 0.75, top + 0.75, x + 19.25, bodyTop),
              topLeft: const Radius.circular(3),
              topRight: const Radius.circular(3),
            ),
          );
        for (final m in path.computeMetrics()) {
          for (var d = 0.0; d < m.length; d += 6) {
            canvas.drawPath(m.extractPath(d, d + 3), dashed);
          }
        }
      }
      final rect = RRect.fromRectAndRadius(Rect.fromLTRB(x, bodyTop, x + 20, bottom), const Radius.circular(3));
      canvas.drawRRect(rect, body);
      canvas.save();
      canvas.clipRRect(rect);
      for (var y = bodyTop + 8; y + 6 <= bottom; y += 14) {
        canvas.drawLine(Offset(x, y + 6), Offset(x + 20, y), stripe);
      }
      canvas.restore();
      canvas.drawLine(Offset(cx, bodyTop - 7), Offset(cx, bodyTop), wick);
    }
  }

  @override
  bool shouldRepaint(covariant _CandlesPainter old) => old.candles.toString() != candles.toString();
}

class _StatCard extends StatelessWidget {
  const _StatCard({required this.title, required this.trailing, required this.children});

  final String title;
  final Widget trailing;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 350,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: whiteCard(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: noto(15, w700)),
              trailing,
            ],
          ),
          ...children,
        ],
      ),
    );
  }
}

Widget _muted(String text) => Text(text, style: noto(12, w500, color: AppColors.neutral500));

class WaxCard extends StatelessWidget {
  const WaxCard({super.key, required this.book});
  final AttendanceBook book;

  @override
  Widget build(BuildContext context) {
    final weeks = book.weeklyLostCumulative;
    return Container(
      width: 350,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
      decoration: whiteCard(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('결석으로 쌓인 손해', style: noto(14, w700)),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(formatWon(book.lostTotal), style: pixel(18, color: AppColors.red600)),
                  const SizedBox(width: 2),
                  Text('원', style: noto(11, w700, color: AppColors.red600)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: captureMode ? 1 : 0, end: 1),
            duration: const Duration(milliseconds: 900),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) =>
                SizedBox(width: 314, height: 96, child: CustomPaint(painter: _WaxBarsPainter(weeks, t))),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final label in [
                '1주',
                if (weeks.length >= 3) '${(weeks.length / 2).ceil()}주',
                '${weeks.length}주 · 이번 주',
              ])
                Text(label, style: noto(10, w400, color: AppColors.neutral500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _WaxBarsPainter extends CustomPainter {
  _WaxBarsPainter(this.weeks, this.t);
  final List<int> weeks;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const base = 80.0;
    final n = weeks.length;
    final slot = n == 0 ? 0.0 : (size.width - 4) / n;
    final barW = (slot * 0.62).clamp(3.0, 16.0);
    final maxV = n == 0 ? 0 : weeks.reduce((a, b) => a > b ? a : b);
    final soft = Paint()..color = const Color(0xFFFFC2CA);
    final fresh = Paint()..color = const Color(0xFFFF8A99);
    final now = Paint()..color = const Color(0xFFFF2E4A);
    final empty = Paint()..color = AppColors.neutral100;

    for (var i = 0; i < n; i++) {
      final x = 2 + i * slot + (slot - barW) / 2;
      final v = weeks[i];
      final full = v == 0 || maxV == 0 ? 4.0 : (base * v / maxV).clamp(6.0, base);
      final h = v == 0 ? full : full * t;
      final isNew = v > 0 && (i == 0 || weeks[i - 1] < v);
      final paint = v == 0
          ? empty
          : i == n - 1
          ? now
          : isNew
          ? fresh
          : soft;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(x, base - h, barW, h),
          topLeft: Radius.circular(barW / 2),
          topRight: Radius.circular(barW / 2),
        ),
        paint,
      );
    }
    canvas.drawLine(
      const Offset(0, base),
      Offset(size.width, base),
      Paint()
        ..color = AppColors.neutral200
        ..strokeWidth = 1.5,
    );
  }

  @override
  bool shouldRepaint(covariant _WaxBarsPainter old) => old.t != t || old.weeks.toString() != weeks.toString();
}

class StreakCard extends StatelessWidget {
  const StreakCard({super.key, required this.book});
  final AttendanceBook book;

  @override
  Widget build(BuildContext context) {
    final streak = book.streak;
    final days = book.classDays;
    final recent = days.length > 7 ? days.sublist(days.length - 7) : days;

    Widget dayIcon(DateTime d) {
      final isToday = d == book.today;
      final attended = book.dayAttended(d);
      if (isToday && (attended != true || book.sessionsOn(d).any((s) => book.statusOf(s) == null))) {
        return svg('streak_now', width: 26, height: 26);
      }
      return switch (attended) {
        true => svg('streak_on', width: 26, height: 26),
        null => Image.asset('assets/img/streak_gong.png', width: 26, height: 26),
        false => Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(color: Color(0xFFFFCCD2), shape: BoxShape.circle),
          child: Text('×', style: noto(14, w700, color: AppColors.red600)),
        ),
      };
    }

    return _StatCard(
      title: '연속 출석',
      trailing: _muted('최고 ${streak.best}일'),
      children: [
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('${streak.current}', style: pixel(40, color: AppColors.mint700)),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text('일째 빠짐없이', style: noto(15, w700)),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            for (final d in recent)
              Column(
                children: [
                  dayIcon(d),
                  const SizedBox(height: 6),
                  Text(
                    d == book.today ? '오늘' : weekdayKo[d.weekday],
                    style: noto(11, w500, color: d == book.today ? AppColors.mint700 : AppColors.neutral500),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text('공결 · 휴강 · 수업 없는 날은 끊기지 않아요', style: noto(12, w400, color: AppColors.neutral500)),
      ],
    );
  }
}

class LossBySubjectCard extends StatelessWidget {
  const LossBySubjectCard({super.key, required this.book});
  final AttendanceBook book;

  @override
  Widget build(BuildContext context) {
    final rows = [for (final s in book.data.subjects) (subject: s, lost: book.lostOfSubject(s))]
      ..sort((a, b) => b.lost.compareTo(a.lost));
    final maxLost = rows.isEmpty ? 0 : rows.first.lost;

    return _StatCard(
      title: '과목별 날린 돈',
      trailing: _muted('이번 학기 · ${formatWon(book.lostTotal)}원'),
      children: [
        const SizedBox(height: 12),
        for (final (i, r) in rows.indexed)
          TweenAnimationBuilder<double>(
            tween: Tween(begin: captureMode ? 1 : 0, end: 1),
            duration: Duration(milliseconds: 700 + 120 * i),
            curve: Curves.easeOutCubic,
            builder: (context, t, _) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => Navigator.of(context).push(slideRoute(SubjectDetailScreen(book: book, subject: r.subject))),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      child: Text(r.subject.name, style: noto(12, w500), maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      width: 140,
                      height: 10,
                      alignment: Alignment.centerLeft,
                      decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(5)),
                      child: Container(
                        width: maxLost == 0 ? 0 : 140 * r.lost / maxLost * t,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [Color(0xFFFF8A99), Color(0xFFFF2E4A)]),
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${formatWon((r.lost * t).round())}원',
                        textAlign: TextAlign.right,
                        style: noto(12, w700, color: r.lost == 0 ? AppColors.neutral400 : AppColors.red600),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, size: 16, color: AppColors.neutral400),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 4),
        Text('과목을 누르면 출결 이력을 볼 수 있어요', style: noto(11, w400, color: AppColors.neutral500)),
      ],
    );
  }
}

class ReasonCard extends StatelessWidget {
  const ReasonCard({super.key, required this.book});
  final AttendanceBook book;

  static String subjectJosa(String word) {
    final code = word.runes.last;
    if (code < 0xAC00 || code > 0xD7A3) return '이';
    return (code - 0xAC00) % 28 == 0 ? '가' : '이';
  }

  @override
  Widget build(BuildContext context) {
    final stats = book.reasonStats;
    final total = stats.fold(0, (sum, r) => sum + r.count);
    final top = stats.where((r) => !r.excused).firstOrNull;

    return _StatCard(
      title: '결석 사유',
      trailing: _muted('결석 $total번'),
      children: [
        const SizedBox(height: 12),
        Text(
          top == null ? '아직 결석이 없어요' : '${top.reason}${subjectJosa(top.reason)} ${top.count}번으로 제일 많아요',
          style: noto(14, w700, color: top == null ? AppColors.mint700 : AppColors.red600),
        ),
        const SizedBox(height: 10),
        for (final r in stats)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: r.excused ? AppColors.neutral100 : const Color(0xFFFFCCD2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    r.reason,
                    style: noto(12, w700, color: r.excused ? AppColors.neutral600 : AppColors.red600),
                  ),
                ),
                const SizedBox(width: 10),
                Text('${r.count}번', style: noto(12, w500)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    r.excused ? '0원 · 안 셈' : '${formatWon(r.lost)}원',
                    textAlign: TextAlign.right,
                    style: noto(12, w500, color: r.excused ? AppColors.neutral400 : AppColors.neutral600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RateCandlePainter extends CustomPainter {
  _RateCandlePainter(this.rate);
  final double rate;

  @override
  void paint(Canvas canvas, Size size) {
    const w = 20.0;
    final left = (size.width - w) / 2;
    final bottom = size.height - 6;
    final full = bottom - 4;
    final h = full * rate.clamp(0.0, 1.0);
    final dash = Paint()
      ..color = Colors.white.withValues(alpha: 0.7)
      ..strokeWidth = 1.4;
    for (var y = 4.0; y < bottom - h - 2; y += 6) {
      canvas.drawLine(Offset(left, y), Offset(left, y + 3), dash);
      canvas.drawLine(Offset(left + w, y), Offset(left + w, y + 3), dash);
    }
    if (bottom - h > 6) canvas.drawLine(Offset(left, 4), Offset(left + w, 4), dash);
    canvas.drawRRect(
      RRect.fromLTRBR(left - 5, bottom - 2, left + w + 5, bottom + 4, const Radius.circular(3)),
      Paint()..color = const Color(0xFF00978D),
    );
    if (h < 2) return;
    final body = RRect.fromLTRBAndCorners(
      left,
      bottom - h,
      left + w,
      bottom,
      topLeft: const Radius.circular(4),
      topRight: const Radius.circular(4),
    );
    canvas.drawRRect(body, Paint()..color = Colors.white);
    canvas.save();
    canvas.clipRRect(body);
    final stripe = Paint()
      ..color = const Color(0xFF84D9D1)
      ..strokeWidth = 3;
    for (var y = bottom + 10; y > bottom - h - 10; y -= 11) {
      canvas.drawLine(Offset(left, y), Offset(left + w, y - 6), stripe);
    }
    canvas.restore();
    canvas.drawRRect(
      RRect.fromLTRBR(left + w - 6, bottom - h, left + w - 1, bottom - h + 12, const Radius.circular(3)),
      Paint()..color = Colors.white,
    );
    if (h > 18) {
      final eye = Paint()..color = AppColors.ink;
      canvas.drawCircle(Offset(left + 6.5, bottom - h + 10), 1.6, eye);
      canvas.drawCircle(Offset(left + 13.5, bottom - h + 10), 1.6, eye);
    }
  }

  @override
  bool shouldRepaint(_RateCandlePainter old) => old.rate != rate;
}

class _CoinStack extends StatelessWidget {
  const _CoinStack();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 24,
    height: 20,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (var i = 0; i < 3; i++)
          Positioned(
            left: i == 1 ? 3 : 1,
            bottom: i * 5.0,
            child:
                Container(
                      width: 20,
                      height: 8,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD51A),
                        borderRadius: BorderRadius.circular(4),
                        border: const Border(bottom: BorderSide(color: Color(0xFFE0A800), width: 2)),
                      ),
                    )
                    .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .fadeIn(delay: (200 + 180 * i).ms, duration: 100.ms)
                    .moveY(begin: -24, end: 0, delay: (200 + 180 * i).ms, duration: 320.ms, curve: Curves.bounceOut),
          ),
      ],
    ),
  );
}
