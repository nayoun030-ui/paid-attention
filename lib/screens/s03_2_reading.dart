import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_spinkit/flutter_spinkit.dart';

import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class ReadingScreen extends StatefulWidget {
  const ReadingScreen({super.key});

  @override
  State<ReadingScreen> createState() => _ReadingScreenState();
}

class _ReadingScreenState extends State<ReadingScreen> {
  static const _stages = ['과목 이름 찾는 중…', '요일 · 시간 맞추는 중…', '교시 계산하는 중…'];
  int stage = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (captureMode) return;
    _timer = Timer.periodic(const Duration(milliseconds: 1100), (t) {
      if (stage < _stages.length - 1) {
        setState(() => stage++);
      } else {
        t.cancel();
        Navigator.pop(context, demoTimetable());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FigmaCanvas(
      children: [
        const StepDots(step: 6),
        const Title2('시간표를', '읽고 있어요', top: 88, gap: 0),
        Positioned(
          left: 65,
          top: 210,
          width: 260,
          height: 260,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(left: 28, top: 28, child: svg('ai_disc', width: 204, height: 204)),
              Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.neutral200, width: 28),
                  ),
                ),
              ),
              if (captureMode)
                Positioned(left: -1, top: -1, child: svg('ai_progress_ring', width: 262, height: 262))
              else
                const Positioned.fill(child: SpinKitRing(color: AppColors.ink, size: 260, lineWidth: 28)),
              Positioned(left: 58, top: 19, child: svg('char_waiting', width: 144, height: 170)),
            ],
          ),
        ),
        Positioned(
          left: 24,
          top: 498,
          width: 349,
          child: Column(
            children: [
              Text(_stages[stage], style: noto(20, w700)),
              const SizedBox(height: 10),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < 3; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: i == stage ? AppColors.mint500 : AppColors.neutral200,
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Container(
                width: 325,
                height: 57,
                padding: const EdgeInsets.only(top: 9),
                decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(14)),
                child: Column(
                  children: [
                    Text('알고 계셨나요?', style: noto(11, w700, color: AppColors.mint600)),
                    const SizedBox(height: 4),
                    Text('옥스퍼드 대학은 아즈텍 제국보다 오래됐어요', style: noto(13, w500, color: AppColors.neutral700)),
                  ],
                ),
              ),
            ],
          ),
        ),
        BottomPillButton(label: '취소', outlined: true, onTap: () => Navigator.pop(context)),
      ],
    );
  }
}
