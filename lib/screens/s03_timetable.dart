import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 's03_1_edit.dart';
import 's03_2_reading.dart';
import 's04_done.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key, required this.data, this.initialSheetOpen = false});
  final OnboardingData data;
  final bool initialSheetOpen;

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  OnboardingData get d => widget.data;
  late bool sheetOpen = widget.initialSheetOpen;
  int? pressedIndex;

  Future<void> _readPhoto() async {
    setState(() => sheetOpen = false);
    final result = await Navigator.push<List<Subject>>(context, slideRoute(const ReadingScreen()));
    if (result != null) setState(() => d.subjects = result);
  }

  Future<void> _edit(int? index) async {
    final original = index == null ? null : d.subjects[index];
    final edited = await Navigator.push<Subject>(context, slideRoute(EditSubjectScreen(data: d, subject: original)));
    if (edited == null) return;
    setState(() {
      if (index == null) {
        d.subjects.add(edited);
      } else {
        d.subjects[index] = edited;
      }
    });
  }

  void _delete(int index) {
    final removed = d.subjects.removeAt(index);
    setState(() => pressedIndex = null);
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: AppColors.ink,
        behavior: SnackBarBehavior.floating,
        content: Text('${removed.name} 삭제했어요', style: noto(14, w500, color: AppColors.white)),
        action: SnackBarAction(
          label: '되돌리기',
          textColor: AppColors.mint500,
          onPressed: () => setState(() => d.subjects.insert(index, removed)),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final empty = d.subjects.isEmpty;
    return FigmaCanvas(
      children: [
        const StepDots(step: 6),
        if (empty) ..._emptyState() else ..._listState(),
        if (empty)
          Positioned(
            left: 0,
            right: 0,
            top: 718,
            child: Center(
              child: Text('과목을 1개 이상 넣어 주세요', style: noto(12, w500, color: AppColors.neutral600)),
            ),
          ),
        BottomPillButton(
          label: '다음',
          enabled: !empty,
          onTap: () => Navigator.push(context, slideRoute(DoneScreen(data: d))),
        ),
        if (sheetOpen) ..._photoSheet(),
      ],
    );
  }

  List<Widget> _emptyState() {
    final muted = AppColors.neutral600;
    return [
      const Title2('시간표를', '어떻게 채울까요?', top: 88, gap: 0),
      Positioned(
        left: 24,
        top: 182,
        width: 342,
        child: Column(
          children: [
            GestureDetector(
              onTap: () => setState(() => sheetOpen = true),
              child: Container(
                width: 342,
                padding: const EdgeInsets.all(20),
                decoration: whiteCard(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    const SizedBox(height: 4),
                    Text('사진 한 장으로 채우기', style: noto(18, w700)),
                    const SizedBox(height: 4),
                    Text('에브리타임 캡처면 충분해요', style: noto(13, w400, color: muted)),
                    const SizedBox(height: 4),
                    const SizedBox(height: 8),
                    const SizedBox(height: 4),
                    const _TimetableSketch(),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: () => _edit(null),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: whiteCard(20),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: AppColors.neutral100, shape: BoxShape.circle),
                      child: svg('icon_plus', width: 20, height: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('직접 입력하기', style: noto(15, w700)),
                          const SizedBox(height: 2),
                          Text('한 과목씩 추가', style: noto(12, w400, color: muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    svg('icon_chevron_right', width: 20, height: 20),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      Positioned(
        left: 28,
        top: 558,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _tip('icon_check', '요일 · 시간이 다 보이게'),
            const SizedBox(height: 8),
            _tip('icon_check', '과목명이 잘리지 않게'),
            const SizedBox(height: 8),
            _tip('icon_lock', '사진은 읽고 바로 지워요'),
          ],
        ),
      ),
    ];
  }

  Widget _tip(String icon, String text) => Row(
    children: [
      svg(icon, width: 12, height: 12),
      const SizedBox(width: 6),
      Text(text, style: noto(12, w400, color: AppColors.neutral600)),
    ],
  );

  List<Widget> _photoSheet() {
    final muted = AppColors.neutral600;
    Widget option(String icon, Color circle, String title, String sub, VoidCallback onTap) => Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(22)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: circle, borderRadius: BorderRadius.circular(22)),
                child: svg(icon, width: 20, height: 20),
              ),
              const SizedBox(height: 4),
              const SizedBox(height: 10),
              const SizedBox(height: 4),
              Text(title, style: noto(16, w700)),
              const SizedBox(height: 4),
              Text(sub, style: noto(12, w400, color: muted)),
            ],
          ),
        ),
      ),
    );
    return [
      Positioned.fill(
        child: GestureDetector(
          onTap: () => setState(() => sheetOpen = false),
          child: const ColoredBox(color: Color(0x66142221)),
        ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(duration: 200.ms),
      ),
      Positioned(
        left: 0,
        bottom: 0,
        width: 390,
        child:
            Container(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 34),
                  decoration: const BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                    boxShadow: AppShadows.cardNeutral,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 40,
                          height: 4,
                          decoration: BoxDecoration(
                            color: AppColors.neutral200,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      const SizedBox(height: 14),
                      const SizedBox(height: 4),
                      Text('시간표 사진 가져오기', style: noto(18, w700)),
                      const SizedBox(height: 4),
                      Text('캡처 화면이 가장 잘 읽혀요', style: noto(13, w400, color: muted)),
                      const SizedBox(height: 4),
                      const SizedBox(height: 14),
                      const SizedBox(height: 4),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          option('icon_photo', AppColors.mint500, '갤러리', '캡처 고르기', _readPhoto),
                          const SizedBox(width: 12),
                          option('icon_camera', AppColors.white, '카메라', '종이 시간표 찍기', _readPhoto),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const SizedBox(height: 18),
                      const SizedBox(height: 4),
                      GestureDetector(
                        onTap: () => setState(() => sheetOpen = false),
                        child: Center(
                          child: Text('취소', style: noto(14, w500, color: muted)),
                        ),
                      ),
                    ],
                  ),
                )
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .slideY(begin: 1, end: 0, duration: 260.ms, curve: Curves.easeOutCubic),
      ),
    ];
  }

  List<Widget> _listState() {
    final needCheck = d.subjects.where((s) => s.needsCheck).length;
    return [
      RefreshChip(onTap: () => setState(() => sheetOpen = true)),
      const Title2('AI가 읽은 시간표,', '맞는지 확인해 주세요', top: 88, gap: 0),
      Positioned(
        left: 24,
        top: 182,
        width: 342,
        height: 562,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned(
              left: 102,
              top: 11,
              width: 202,
              height: 68,
              child: Container(
                decoration: whiteCard(20),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned(left: -13, top: 25, child: svg('bubble_tail', width: 14, height: 18)),
                    Positioned(
                      left: 22,
                      top: 14,
                      child: Text.rich(
                        TextSpan(
                          style: noto(20, w700),
                          children: [
                            TextSpan(
                              text: '${d.subjects.length}과목',
                              style: noto(20, w700, color: AppColors.mint500),
                            ),
                            const TextSpan(text: '을 읽었어요!'),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 22,
                      top: 40,
                      child: Text(
                        needCheck > 0 ? '$needCheck과목은 확인이 필요해요' : '모두 확인했어요',
                        style: noto(12, w400, color: AppColors.neutral600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(left: 0, top: 0, child: svg('char_small', width: 73, height: 80)),
            Positioned(
              left: 0,
              top: 109,
              width: 342,
              child: Column(
                children: [
                  for (var i = 0; i < d.subjects.length; i++) ...[if (i > 0) const SizedBox(height: 8), _row(i)],
                ],
              ),
            ),
            Positioned(
              left: 0,
              top: 473,
              width: 342,
              height: 57.6,
              child: GestureDetector(
                onTap: () => _edit(null),
                child: Container(
                  decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(17.6)),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      svg('icon_plus_white', width: 17.6, height: 17.6),
                      const SizedBox(width: 9.6),
                      Text('과목 추가하기', style: noto(13.6, w700, color: AppColors.white)),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _row(int i) {
    final s = d.subjects[i];
    final days = s.weekdays.map((w) => weekdayKo[w]).join(' · ');
    final pressed = pressedIndex == i;
    final row = GestureDetector(
      onTap: () => _edit(i),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppShadows.cardNeutral,
          border: s.needsCheck ? Border.all(color: Colors.transparent, width: 1.5) : null,
        ),
        child: Row(
          children: [
            Container(
              width: 40.32,
              height: 40.32,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: s.needsCheck ? AppColors.white : AppColors.neutral100,
                shape: BoxShape.circle,
                border: s.needsCheck ? Border.all(color: AppColors.ink, width: 1.8) : null,
              ),
              child: Text('${s.periods}', style: inter(12.96, w500)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name, style: noto(15, w700), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '$days ${two(s.hour)}:${two(s.minute)} · ${s.periods}교시',
                          style: noto(12, w400, color: AppColors.neutral600),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (s.needsCheck) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11.2, vertical: 5.6),
                          decoration: BoxDecoration(
                            color: AppColors.neutral100,
                            borderRadius: BorderRadius.circular(6.4),
                          ),
                          child: Text('확인 필요', style: noto(8.8, w700, color: AppColors.neutral600)),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              '${formatWon(d.sessionPrice(s))}원',
              style: noto(14, w500, color: s.needsCheck ? AppColors.neutral600 : AppColors.ink),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTapDown: (_) => setState(() => pressedIndex = i),
              onTapCancel: () => setState(() => pressedIndex = null),
              onTap: () => _delete(i),
              child: Container(
                width: 32,
                height: 32,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: pressed ? AppColors.red50 : Colors.transparent,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: svg(pressed ? 'icon_trash_pressed' : 'icon_trash', width: 20, height: 20),
              ),
            ),
          ],
        ),
      ),
    );
    if (!s.needsCheck) return row;
    return CustomPaint(
      foregroundPainter: _DashedRRectPainter(color: AppColors.mint500, radius: 16),
      child: row,
    );
  }
}

class _TimetableSketch extends StatelessWidget {
  const _TimetableSketch();

  static const _blocks = [
    (10.5, 10.5, 45.0, AppColors.mint500),
    (123.3, 10.5, 20.5, AppColors.neutral200),
    (179.7, 10.5, 45.0, AppColors.neutral400),
    (10.5, 59.5, 20.5, AppColors.neutral200),
    (66.9, 35.0, 20.5, AppColors.neutral400),
    (66.9, 84.0, 20.5, AppColors.mint500),
    (179.7, 84.0, 20.5, AppColors.neutral200),
    (236.1, 35.0, 45.0, AppColors.mint500),
    (123.3, 59.5, 45.0, AppColors.neutral400),
  ];

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRRectPainter(color: AppColors.neutral300, radius: 16),
      child: SizedBox(
        width: double.infinity,
        height: 118,
        child: Stack(
          children: [
            for (final b in _blocks)
              Positioned(
                left: b.$1,
                top: b.$2,
                width: 52.4,
                height: b.$3,
                child: Container(
                  decoration: BoxDecoration(color: b.$4, borderRadius: BorderRadius.circular(4)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DashedRRectPainter extends CustomPainter {
  _DashedRRectPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final rrect = RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)).deflate(0.75);
    final path = Path()..addRRect(rrect);
    for (final metric in path.computeMetrics()) {
      for (var t = 0.0; t < metric.length; t += 7) {
        canvas.drawPath(metric.extractPath(t, t + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
