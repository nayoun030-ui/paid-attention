import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import 's05_home.dart';
import 's31_group_join.dart';

class DoneScreen extends StatelessWidget {
  const DoneScreen({super.key, required this.data});
  final OnboardingData data;

  static const _labelCenters = [69.5, 135.5, 201.5, 263.5, 328.0];

  @override
  Widget build(BuildContext context) {
    final subjects = data.subjects;
    final muted = AppColors.neutral600;
    Widget row(String left, Widget right, {bool divider = true}) => Container(
      height: divider ? 42 : 47,
      decoration: divider
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.neutral200)),
            )
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            left,
            style: noto(13, w400, color: muted, height: 16 / 13),
          ),
          right,
        ],
      ),
    );

    return FigmaCanvas(
      children: [
        const Title2('준비 끝!', '이번 학기 초 받았어요', top: 57, gap: 0),
        Positioned(
          left: 24,
          top: 145,
          child: Text(
            '이번 학기 걸린 돈 · ${formatWon(data.actualPaid)}원',
            style: noto(16, w700, color: muted, height: 41 / 16, letterSpacing: 0.16),
          ),
        ),
        Positioned(
          left: 0,
          top: 212,
          child: svg('cake_base', width: 390, height: 324)
              .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
              .fadeIn(duration: 300.ms)
              .moveY(begin: 12, end: 0, curve: Curves.easeOut),
        ),
        for (var i = 0; i < 5; i++)
          Positioned(
            left: 0,
            top: i == 4 ? 253 : 212,
            child: svg('cake_candle${i + 1}', width: 390, height: 324)
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .fadeIn(delay: (250 + 150 * i).ms, duration: 120.ms)
                .moveY(begin: -330, end: 0, duration: 420.ms, curve: Curves.easeIn)
                .then()
                .scaleY(begin: 1, end: 0.93, duration: 70.ms, alignment: Alignment(0, 0.3))
                .then()
                .scaleY(
                  begin: 1,
                  end: 1 / 0.93,
                  duration: 140.ms,
                  curve: Curves.easeOutBack,
                  alignment: Alignment(0, 0.3),
                ),
          ),
        Positioned(
          left: 64,
          top: 275,
          child: svg('flame', width: 12, height: 17)
              .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
              .scale(
                delay: 760.ms,
                duration: 360.ms,
                begin: Offset.zero,
                end: const Offset(1, 1),
                alignment: Alignment.bottomCenter,
                curve: Curves.easeOutBack,
              ),
        ),
        for (var i = 0; i < subjects.length && i < _labelCenters.length; i++)
          Positioned(
            left: _labelCenters[i] - 30,
            top: 480,
            width: 60,
            child: Center(child: Text(subjects[i].shortName, style: noto(11, w700)))
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .fadeIn(delay: (700 + 150 * i).ms, duration: 250.ms),
          ),
        Positioned(
          left: 24,
          top: 560,
          width: 342,
          height: 141,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
            decoration: whiteCard(24),
            child: Column(
              children: [
                row(
                  '1교시 가격',
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: formatWon(data.pricePerPeriod().round()), style: pixel(18)),
                        TextSpan(text: '원', style: pixel(18)),
                      ],
                    ),
                  ),
                  divider: false,
                ),
                row('받은 초', Text('${subjects.length}자루 · 수업 ${data.totalPeriods()}교시', style: noto(13, w500))),
                row('목표', Text('초 90% 지키기', style: noto(13, w500))),
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 709,
          child: Center(
            child: GestureDetector(
              onTap: () {
                final home = homeFor(data);
                final nav = Navigator.of(context)..pushAndRemoveUntil(slideRoute(home), (_) => false);
                nav.push(slideRoute(GroupStartScreen(book: home.book)));
              },
              child: Container(
                height: 30,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(15)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('친구랑 같이 감시할래요? ', style: noto(12, w500, color: AppColors.mint800, height: 1)),
                    Text('초대 코드로 →', style: noto(12, w700, color: AppColors.mint800, height: 1)),
                  ],
                ),
              ),
            ),
          ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(delay: 1400.ms, duration: 300.ms),
        ),
        BottomPillButton(
          label: '알림 받고 시작하기',
          onTap: () => Navigator.of(context).pushAndRemoveUntil(slideRoute(homeFor(data)), (_) => false),
        ),
      ],
    );
  }
}
