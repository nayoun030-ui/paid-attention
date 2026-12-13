import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/onboarding_data.dart';
import '../model/rules.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/donut.dart';
import 's02_semester.dart';

const _tuitionMax = 10000000;

class TuitionScreen extends StatefulWidget {
  const TuitionScreen({super.key, required this.data});
  final OnboardingData data;

  @override
  State<TuitionScreen> createState() => _TuitionScreenState();
}

class _TuitionScreenState extends State<TuitionScreen> {
  OnboardingData get d => widget.data;

  @override
  Widget build(BuildContext context) {
    final ok = canProceedWithMoney(tuition: d.tuition, scholarship: d.scholarship);
    return FigmaCanvas(
      children: [
        const StepDots(step: 1),
        const Title2('이번 학기 등록금', '얼마예요?', top: 88),
        Donut(
          height: 328,
          fraction: d.tuition / _tuitionMax,
          trackColor: AppColors.neutral200,
          arcColor: AppColors.mint500,
          onFractionChanged: (f) => setState(() => d.tuition = ((f * _tuitionMax) / 5000).round() * 5000),
        ),
        MoneyBlock(
          label: '등록금',
          amount: formatWon(d.tuition),
          onTapAmount: () async {
            final v = await askAmount(context, title: '등록금', initial: d.tuition);
            if (v != null) setState(() => d.tuition = v);
          },
        ),
        BottomPillButton(
          label: '다음',
          enabled: ok,
          onTap: () async {
            await Navigator.push(context, slideRoute(ScholarshipScreen(data: d)));
            setState(() {});
          },
        ),
      ],
    ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(duration: 250.ms);
  }
}

class ScholarshipScreen extends StatefulWidget {
  const ScholarshipScreen({super.key, required this.data});
  final OnboardingData data;

  @override
  State<ScholarshipScreen> createState() => _ScholarshipScreenState();
}

class _ScholarshipScreenState extends State<ScholarshipScreen> {
  OnboardingData get d => widget.data;

  @override
  Widget build(BuildContext context) {
    final ratio = d.tuition == 0 ? 0.0 : d.scholarship / d.tuition;
    final ok = canProceedWithMoney(tuition: d.tuition, scholarship: d.scholarship);
    return FigmaCanvas(
      children: [
        const StepDots(step: 2),
        const Title2('받은 장학금이', '있나요?', top: 88),
        Donut(
          height: 331,
          fraction: ratio,
          trackColor: AppColors.neutral200,
          arcColor: AppColors.mint500,
          onFractionChanged: (f) => setState(() => d.scholarship = ((f * d.tuition) / 10000).round() * 10000),
        ),
        Positioned(
          left: 134,
          top: 574,
          child: OutlinePill(label: '장학금 없어요..', onTap: () => setState(() => d.scholarship = 0)),
        ),
        MoneyBlock(
          label: '장학금 · ${(ratio * 100).round()}%',
          amount: formatWon(d.scholarship),
          onTapAmount: () async {
            final v = await askAmount(context, title: '장학금', initial: d.scholarship);
            if (v != null) setState(() => d.scholarship = v);
          },
        ),
        BottomPillButton(
          label: '다음',
          enabled: ok,
          onTap: () => Navigator.push(context, slideRoute(ActualPaidScreen(data: d))),
        ),
      ],
    ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(duration: 250.ms);
  }
}

class ActualPaidScreen extends StatelessWidget {
  const ActualPaidScreen({super.key, required this.data});
  final OnboardingData data;

  static const _chickenPrice = 20000;

  @override
  Widget build(BuildContext context) {
    final paid = data.actualPaid;
    final ratio = data.tuition == 0 ? 0.0 : paid / data.tuition;
    return FigmaCanvas(
      children: [
        const StepDots(step: 3),
        const Title2('내가 실제로 낸 돈은', '이만큼이에요', top: 88),
        Donut(height: 331, fraction: 1 - ratio, trackColor: AppColors.mint500, arcColor: AppColors.neutral300),
        Positioned(
          left: 0,
          right: 0,
          top: 568,
          child: Center(
            child: Text.rich(
              TextSpan(
                style: noto(15, w700),
                children: [
                  const TextSpan(text: '치킨 '),
                  TextSpan(
                    text: '${paid ~/ _chickenPrice}마리',
                    style: noto(15, w700, color: AppColors.mint700),
                  ),
                  const TextSpan(text: ' 값이에요'),
                ],
              ),
            ),
          ),
        ),
        MoneyBlock(label: '실부담 · ${(ratio * 100).round()}%', amount: formatWon(paid)),
        BottomPillButton(
          label: '다음',
          onTap: () => Navigator.push(context, slideRoute(SemesterScreen(data: data))),
        ),
      ],
    ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(duration: 250.ms);
  }
}
