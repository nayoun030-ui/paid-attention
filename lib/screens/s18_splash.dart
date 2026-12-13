import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../theme/tokens.dart';
import '../sound.dart';
import '../widgets/common.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, required this.next});

  final Widget Function() next;

  @override
  Widget build(BuildContext context) {
    void start() {
      Sfx.pop.play();
      Navigator.of(context).pushReplacement(
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 350),
          pageBuilder: (_, _, _) => next(),
          transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: start,
      child: FigmaCanvas(
        children: [
          Positioned(left: 65, top: 230, child: svg('splash_cake', width: 260, height: 304)),
          Positioned(
            left: 151.5,
            top: 245.5,
            child: Container(
              width: 56,
              height: 56,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [Color(0x66FFD51A), Color(0x00FFD51A)]),
              ),
            ).animate(autoPlay: !captureMode, value: captureMode ? 1 : null).fadeIn(delay: 300.ms, duration: 400.ms),
          ),
          Positioned(
            left: 171,
            top: 260,
            child: svg('splash_flame', width: 17, height: 27)
                .animate(autoPlay: !captureMode, value: captureMode ? 0 : null, onPlay: (c) => c.repeat(reverse: true))
                .scaleY(begin: 1, end: 1.08, alignment: Alignment.bottomCenter, duration: 700.ms)
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .scaleXY(
                  begin: 0,
                  end: 1,
                  alignment: Alignment.bottomCenter,
                  delay: 250.ms,
                  duration: 450.ms,
                  curve: Curves.easeOutBack,
                ),
          ),
          Positioned(
            left: 258,
            top: 292,
            child: svg('sparkle', width: 16, height: 16)
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .scaleXY(begin: 0, end: 1, delay: 600.ms, duration: 350.ms, curve: Curves.easeOutBack),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 560,
            child:
                Column(
                      children: [
                        Text('Paid Attention', style: noto(30, w700, height: 1.2)),
                        const SizedBox(height: 10),
                        Text('낸 만큼 듣자', style: noto(15, w500, color: AppColors.mint700)),
                      ],
                    )
                    .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .fadeIn(delay: 700.ms, duration: 400.ms)
                    .moveY(begin: 8, end: 0, delay: 700.ms, duration: 400.ms, curve: Curves.easeOut),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 748,
            child: Center(
              child:
                  Container(
                        height: 48,
                        padding: const EdgeInsets.symmetric(horizontal: 28),
                        decoration: BoxDecoration(
                          color: AppColors.mint500,
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: AppShadows.cardBrand,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('탭해서 시작하기', style: noto(15, w700, height: 1)),
                            const SizedBox(width: 6),
                            const Icon(Icons.arrow_forward_rounded, size: 18, color: AppColors.ink),
                          ],
                        ),
                      )
                      .animate(
                        autoPlay: !captureMode,
                        value: captureMode ? 1 : null,
                        onPlay: (c) => c.repeat(reverse: true),
                      )
                      .scaleXY(begin: 1, end: 1.06, duration: 900.ms, curve: Curves.easeInOut)
                      .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                      .fadeIn(delay: 1000.ms, duration: 400.ms),
            ),
          ),
        ],
      ),
    );
  }
}
