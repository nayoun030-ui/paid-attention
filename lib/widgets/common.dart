import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../theme/tokens.dart';

bool captureMode = false;

class FigmaCanvas extends StatelessWidget {
  const FigmaCanvas({super.key, required this.children});

  static const width = 390.0;
  static const height = 844.0;

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.neutral50,
      body: Center(
        child: FittedBox(
          fit: BoxFit.contain,
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
            child: SizedBox(
              width: width,
              height: height,
              child: Stack(clipBehavior: Clip.hardEdge, children: children),
            ),
          ),
        ),
      ),
    );
  }
}

Widget svg(String name, {double? width, double? height, BoxFit fit = BoxFit.contain}) =>
    SvgPicture.asset('assets/svg/$name.svg', width: width, height: height, fit: fit);

class StepDots extends StatelessWidget {
  const StepDots({super.key, required this.step, this.total = 6});

  final int step;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      top: 46,
      child: Row(
        children: [
          for (var i = 0; i < total; i++) ...[
            svg(i < step ? 'dot_on' : 'dot_off', width: 8, height: 8),
            const SizedBox(width: 6),
          ],
          Text('$step / $total', style: noto(12, w500, color: AppColors.neutral600)),
        ],
      ),
    );
  }
}

class Title2 extends StatelessWidget {
  const Title2(this.line1, this.line2, {super.key, required this.top, this.gap = 5});

  final String line1;
  final String line2;
  final double top;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final style = noto(36, w700, height: 41 / 36, letterSpacing: 0.36);
    return Positioned(
      left: 24,
      top: top,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(line1, style: style),
          SizedBox(height: gap),
          Text(line2, style: style),
        ],
      ),
    );
  }
}

class BottomPillButton extends StatelessWidget {
  const BottomPillButton({
    super.key,
    required this.label,
    required this.onTap,
    this.enabled = true,
    this.outlined = false,
    this.top = 746,
  });

  final double top;

  final String label;
  final VoidCallback? onTap;
  final bool enabled;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final showDrips = enabled && !outlined;
    return Positioned(
      left: 0,
      top: top,
      width: 390,
      height: 98,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 24,
            top: 0,
            width: 342,
            height: 84,
            child: Opacity(
              opacity: enabled ? 1 : 0.35,
              child: _PressablePill(label: label, outlined: outlined, drips: showDrips, onTap: enabled ? onTap : null),
            ),
          ),
        ],
      ),
    );
  }
}

class OutlinePill extends StatelessWidget {
  const OutlinePill({super.key, required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 22.4),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: AppColors.ink, width: 1.5),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(label, style: noto(13, w500))],
        ),
      ),
    );
  }
}

class RefreshChip extends StatelessWidget {
  const RefreshChip({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 242,
      top: 40,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
          decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              svg('icon_refresh', width: 14, height: 14),
              const SizedBox(width: 5),
              Text('사진 다시 올리기', style: noto(12, w700, color: AppColors.mint700)),
            ],
          ),
        ),
      ),
    );
  }
}

class DashedUnderline extends StatelessWidget {
  const DashedUnderline({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: _DashPainter(),
      child: Padding(padding: const EdgeInsets.only(bottom: 5.5), child: child),
    );
  }
}

class _DashPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.neutral200
      ..strokeWidth = 1.5;
    final y = size.height - 0.75;
    for (var x = 0.0; x < size.width; x += 6) {
      canvas.drawLine(Offset(x, y), Offset((x + 3).clamp(0, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class MoneyBlock extends StatelessWidget {
  const MoneyBlock({super.key, required this.label, required this.amount, this.onTapAmount});

  final String label;
  final String amount;
  final VoidCallback? onTapAmount;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 24,
      top: 623,
      width: 342,
      height: 112,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 13,
            child: Text(label, style: noto(16, w700, color: AppColors.neutral600)),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 42,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTapAmount,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  DashedUnderline(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(amount, style: pixel(34, letterSpacing: -1.02)),
                        const SizedBox(width: 4),
                        Text('원', style: noto(18, w700)),
                      ],
                    ),
                  ),
                  if (onTapAmount != null) Text('탭해서 직접 입력', style: noto(11, w400, color: AppColors.neutral600)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

BoxDecoration whiteCard(double radius) => BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.circular(radius),
  boxShadow: AppShadows.cardNeutral,
);

Future<int?> askAmount(BuildContext context, {required String title, required int initial}) {
  final controller = TextEditingController(text: initial.toString());
  return showDialog<int>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: AppColors.white,
      title: Text(title, style: noto(18, w700)),
      content: TextField(
        controller: controller,
        autofocus: true,
        keyboardType: TextInputType.number,
        style: pixel(24),
        decoration: InputDecoration(suffixText: '원', suffixStyle: noto(16, w700)),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('취소', style: noto(14, w500, color: AppColors.neutral600)),
        ),
        TextButton(
          onPressed: () {
            final digits = controller.text.replaceAll(RegExp(r'[^0-9]'), '');
            Navigator.pop(context, digits.isEmpty ? 0 : int.parse(digits));
          },
          child: Text('확인', style: noto(14, w700, color: AppColors.mint700)),
        ),
      ],
    ),
  );
}

Route<T> slideRoute<T>(Widget page) => PageRouteBuilder<T>(
  transitionDuration: const Duration(milliseconds: 280),
  pageBuilder: (_, _, _) => page,
  transitionsBuilder: (_, animation, _, child) {
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(curved),
        child: child,
      ),
    );
  },
);

class MintSwitch extends StatelessWidget {
  const MintSwitch({super.key, required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () => onChanged(!value),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      width: 48,
      height: 28,
      padding: const EdgeInsets.all(3),
      alignment: value ? Alignment.centerRight : Alignment.centerLeft,
      decoration: BoxDecoration(
        color: value ? AppColors.mint600 : AppColors.neutral200,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Container(
        width: 22,
        height: 22,
        decoration: const BoxDecoration(color: AppColors.white, shape: BoxShape.circle),
      ),
    ),
  );
}

class _PressablePill extends StatefulWidget {
  const _PressablePill({required this.label, required this.outlined, required this.drips, required this.onTap});

  final String label;
  final bool outlined;
  final bool drips;
  final VoidCallback? onTap;

  @override
  State<_PressablePill> createState() => _PressablePillState();
}

class _PressablePillState extends State<_PressablePill> {
  bool _down = false;
  bool _busy = false;

  void _set(bool v) {
    if (mounted && _down != v) setState(() => _down = v);
  }

  Future<void> _release() async {
    if (_busy || widget.onTap == null) return;
    _busy = true;
    _set(true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    _set(false);
    widget.onTap!();
    await Future<void>.delayed(const Duration(milliseconds: 300));
    _busy = false;
  }

  @override
  Widget build(BuildContext context) {
    final on = widget.onTap != null;
    Widget dripsLayer(Color color) => Positioned(
      left: 25.5,
      top: 46.5,
      child: ColorFiltered(
        colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
        child: svg('button_drips', width: 285, height: 37),
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: on ? (_) => _set(true) : null,
      onTapCancel: on ? () => _set(false) : null,
      onTapUp: on ? (_) => _release() : null,
      child: AnimatedScale(
        scale: _down ? 0.96 : 1,
        alignment: const Alignment(0, -0.25),
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            if (widget.drips) ...[
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: _down ? 0.75 : 0,
                  duration: const Duration(milliseconds: 160),
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 9, sigmaY: 9, tileMode: TileMode.decal),
                    child: Stack(clipBehavior: Clip.none, children: [dripsLayer(AppColors.mint500)]),
                  ),
                ),
              ),
              dripsLayer(_down ? AppColors.mint700 : AppColors.ink),
            ],
            Positioned(
              left: 0,
              top: 0,
              right: 0,
              height: 64,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOut,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: widget.outlined ? AppColors.white : AppColors.ink,
                  borderRadius: BorderRadius.circular(999),
                  border: widget.outlined
                      ? Border.all(color: _down ? AppColors.mint500 : AppColors.ink, width: 2.5)
                      : Border.all(color: _down ? AppColors.mint500 : AppColors.ink, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.mint500.withValues(alpha: _down ? 0.55 : 0),
                      blurRadius: _down ? 26 : 0,
                      spreadRadius: _down ? 3 : 0,
                    ),
                  ],
                ),
                child: Text(
                  widget.label,
                  style: noto(24, w500, color: widget.outlined ? AppColors.ink : AppColors.white),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void showCenterToast(BuildContext context, String message, {Duration duration = const Duration(milliseconds: 1600)}) {
  final overlay = Overlay.of(context);
  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 180),
          builder: (context, t, child) => Opacity(
            opacity: t,
            child: Transform.scale(scale: 0.92 + 0.08 * t, child: child),
          ),
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(18)),
              child: Text(message, style: noto(14, w700, color: AppColors.white)),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  Future<void>.delayed(duration, () {
    if (entry.mounted) entry.remove();
  });
}
