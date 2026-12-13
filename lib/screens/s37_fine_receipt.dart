import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/group.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/group_widgets.dart';

Future<bool> confirmSettle(BuildContext context, Group g) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.receipt_long_rounded, size: 44, color: AppColors.mint700),
            const SizedBox(height: 12),
            Text('지금 결산할까요?', style: noto(18, w700, height: 1.3)),
            const SizedBox(height: 8),
            Text(
              '저금통 ${formatWon(g.piggyTotal)}원을 닫고\n친구들에게 벌금 영수증을 보내요.\n결산하면 이번 학기 저금통은 다시 못 열어요.',
              textAlign: TextAlign.center,
              style: noto(13, w400, color: AppColors.neutral600, height: 1.5),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: AppColors.ink, shape: const StadiumBorder()),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text('결산하기', style: noto(16, w700, color: AppColors.white)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text('취소', style: noto(14, w500, color: AppColors.neutral600)),
            ),
          ],
        ),
      ),
    ),
  );
  return ok ?? false;
}

class FineReceiptScreen extends StatelessWidget {
  const FineReceiptScreen({super.key, required this.group, this.settled = true});
  final Group group;
  final bool settled;

  static String titleOf(int rank, int count) => switch (rank) {
    0 => '벌금왕',
    _ when rank == count - 1 => '모범 납부자',
    1 => '꾸준한 기부자',
    _ => '아슬아슬',
  };

  static String verdict(Group g, GroupMember top) {
    final short = g.piggyGoal - g.piggyTotal;
    if (short <= 0) return '목표 달성! ${g.piggyGoalName} 시켜요';
    return '${g.piggyGoalName}까지 ${formatWon(short)}원 모자라요\n→ 벌금왕 ${top.name}가 채워요';
  }

  String _shareText(List<GroupMember> rows) {
    final b = StringBuffer('🧾 ${group.name} 벌금 영수증 (2026-2학기)\n');
    for (final (i, m) in rows.indexed) {
      b.writeln('${m.displayName} ${formatWon(m.fine)}원 · ${titleOf(i, rows.length)}');
    }
    b
      ..writeln('합계 ${formatWon(group.piggyTotal)}원 / 목표 ${group.piggyGoalName} ${formatWon(group.piggyGoal)}원')
      ..write(verdict(group, rows.first).replaceAll('\n', ' '));
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final rows = [...group.members]..sort((a, b) => b.fine.compareTo(a.fine));
    final total = group.piggyTotal;
    final progress = (total / group.piggyGoal).clamp(0.0, 1.0);
    final muted = AppColors.neutral600;

    Widget dashed() => Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          for (var i = 0; i < 34; i++)
            Expanded(
              child: Container(
                height: 1.2,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                color: AppColors.neutral300,
              ),
            ),
        ],
      ),
    );

    final receipt = ClipPath(
      clipper: _ZigzagBottom(),
      child: Container(
        width: 342,
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 30),
        color: AppColors.white,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Text('PAID ATTENTION', style: pixel(14, letterSpacing: 1))),
            const SizedBox(height: 4),
            Center(
              child: Text('${group.name} 벌금 저금통 · 2026-2학기', style: noto(11, w400, color: muted, height: 1.3)),
            ),
            dashed(),
            for (final (i, m) in rows.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  children: [
                    Avatar(m.initial, size: 30, fontSize: 12, filled: m.isMe),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(m.displayName, style: noto(14, w700, height: 1.2)),
                          Text(
                            '${titleOf(i, rows.length)}${m.waivers > 0 ? ' · 면제권 ${m.waivers}장' : ''}',
                            style: noto(11, w400, color: i == 0 ? AppColors.red600 : muted, height: 1.3),
                          ),
                        ],
                      ),
                    ),
                    Text('${formatWon(m.fine)}원', style: noto(15, w700, height: 1.2)),
                  ],
                ),
              ),
            dashed(),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('합계', style: noto(14, w700)),
                const Spacer(),
                Text(formatWon(total), style: pixel(26)),
                Text(' 원', style: noto(14, w700)),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Text('목표 · ${group.piggyGoalName} ${formatWon(group.piggyGoal)}원', style: noto(11, w400, color: muted)),
                const Spacer(),
                Text('${(progress * 100).round()}%', style: noto(11, w700, color: AppColors.mint700)),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: captureMode ? progress : 0, end: progress),
                duration: const Duration(milliseconds: 900),
                curve: Curves.easeOutCubic,
                builder: (context, t, _) => LinearProgressIndicator(
                  value: t,
                  minHeight: 10,
                  backgroundColor: AppColors.neutral100,
                  color: AppColors.mint500,
                ),
              ),
            ),
            dashed(),
            Center(
              child: Text(verdict(group, rows.first), textAlign: TextAlign.center, style: noto(15, w700, height: 1.45)),
            ),
          ],
        ),
      ),
    );

    return FigmaCanvas(
      children: [
        Positioned(
          left: 16,
          top: 40,
          child: CircleIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
        ),
        GroupTitle('이번 학기', '벌금 영수증', top: 92),
        Positioned(
          left: 24,
          top: 176,
          child:
              Container(
                    decoration: BoxDecoration(boxShadow: AppShadows.cardNeutral),
                    child: receipt,
                  )
                  .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                  .moveY(begin: -30, end: 0, duration: 450.ms, curve: Curves.easeOutCubic)
                  .fadeIn(duration: 250.ms),
        ),
        Positioned(
          right: 26,
          top: 92,
          child:
              Transform.rotate(
                    angle: -0.2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        border: Border.all(color: settled ? AppColors.red600 : AppColors.neutral400, width: 3),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        settled ? '결산 완료' : '미리보기',
                        style: noto(18, w700, color: settled ? AppColors.red600 : AppColors.neutral500, height: 1.2),
                      ),
                    ),
                  )
                  .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                  .scale(
                    begin: const Offset(1.8, 1.8),
                    end: const Offset(1, 1),
                    delay: 500.ms,
                    duration: 260.ms,
                    curve: Curves.easeIn,
                  )
                  .fadeIn(delay: 500.ms, duration: 120.ms),
        ),
        BottomPillButton(
          label: '영수증 공유하기',
          onTap: () {
            Clipboard.setData(ClipboardData(text: _shareText(rows))).catchError((_) {});
            showCenterToast(context, '영수증을 복사했어요 · 단톡방에 올려 보세요');
          },
        ),
      ],
    );
  }
}

class _ZigzagBottom extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    const tooth = 10.0;
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - tooth);
    var x = size.width;
    var up = false;
    while (x > 0) {
      x -= tooth;
      p.lineTo(x.clamp(0, size.width), up ? size.height - tooth : size.height);
      up = !up;
    }
    return p
      ..lineTo(0, size.height - tooth)
      ..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
