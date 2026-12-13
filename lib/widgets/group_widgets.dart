import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class GroupTitle extends StatelessWidget {
  const GroupTitle(this.line1, this.line2, {super.key, this.top = 60});
  final String line1;
  final String line2;
  final double top;

  @override
  Widget build(BuildContext context) => Positioned(
    left: 24,
    top: top,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(line1, style: noto(26, w700, height: 31 / 26)),
        Text(
          line2,
          style: noto(26, w700, color: AppColors.neutral600, height: 31 / 26),
        ),
      ],
    ),
  );
}

class CircleIconButton extends StatelessWidget {
  const CircleIconButton({super.key, required this.icon, required this.onTap, this.size = 40});
  final IconData icon;
  final VoidCallback onTap;
  final double size;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      width: size,
      height: size,
      decoration: const BoxDecoration(color: AppColors.neutral100, shape: BoxShape.circle),
      child: Icon(icon, size: 19, color: AppColors.ink),
    ),
  );
}

class Avatar extends StatelessWidget {
  const Avatar(this.initial, {super.key, this.size = 42, this.filled = true, this.fontSize = 15});
  final String initial;
  final double size;
  final bool filled;
  final double fontSize;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: filled ? AppColors.mint500 : AppColors.white,
      shape: BoxShape.circle,
      border: filled ? null : Border.all(color: AppColors.mint500, width: 1.5),
    ),
    child: Text(initial, style: noto(fontSize, w700, height: 1)),
  );
}

class SmallTag extends StatelessWidget {
  const SmallTag(this.text, {super.key, this.color = AppColors.mint500, this.textColor = AppColors.ink, this.outline});
  final String text;
  final Color color;
  final Color textColor;
  final Color? outline;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: outline == null ? color : AppColors.white,
      borderRadius: BorderRadius.circular(12),
      border: outline == null ? null : Border.all(color: outline!),
    ),
    child: Text(text, style: noto(12, w500, color: textColor, height: 1)),
  );
}

class GroupTabs extends StatelessWidget {
  const GroupTabs({super.key, required this.selected, required this.onSelect});
  final int selected;
  final ValueChanged<int> onSelect;

  static const labels = ['메이트', '본전 리그', '벌금 저금통'];

  @override
  Widget build(BuildContext context) => Container(
    width: 350,
    height: 47,
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(26)),
    child: Row(
      children: [
        for (var i = 0; i < 3; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onSelect(i),
              behavior: HitTestBehavior.opaque,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: i == selected ? AppColors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Text(labels[i], style: noto(14, i == selected ? w700 : w500, height: 17 / 14)),
              ),
            ),
          ),
      ],
    ),
  );
}

class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key, this.height = 41, this.top = true, this.onTap});
  final String label;
  final String value;
  final double height;
  final bool top;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    behavior: HitTestBehavior.opaque,
    child: Container(
      height: height,
      decoration: top
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.neutral200)),
            )
          : null,
      child: Row(
        children: [
          Text(
            label,
            style: noto(13, w400, color: AppColors.neutral600, height: 16 / 13),
          ),
          const Spacer(),
          Text(value, style: noto(13, w500, height: 16 / 13)),
        ],
      ),
    ),
  );
}

Widget checkDot({bool on = true}) => Container(
  width: 22,
  height: 22,
  decoration: BoxDecoration(
    color: on ? AppColors.mint500 : AppColors.white,
    shape: BoxShape.circle,
    border: on ? null : Border.all(color: AppColors.neutral300, width: 1.5),
  ),
  child: Icon(
    on ? Icons.check_rounded : Icons.close_rounded,
    size: 14,
    color: on ? AppColors.ink : AppColors.neutral500,
  ),
);
