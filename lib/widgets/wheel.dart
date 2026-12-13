import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class WheelColumn extends StatefulWidget {
  const WheelColumn({super.key, required this.values, required this.index, required this.onChanged, this.wrap = true});

  final List<String> values;
  final int index;
  final ValueChanged<int> onChanged;
  final bool wrap;

  @override
  State<WheelColumn> createState() => _WheelColumnState();
}

class _WheelColumnState extends State<WheelColumn> {
  static const _step = 40.0;
  double _drag = 0;

  String _label(int offset) {
    final n = widget.values.length;
    var i = widget.index + offset;
    if (widget.wrap) return widget.values[((i % n) + n) % n];
    return (i < 0 || i >= n) ? '​' : widget.values[i];
  }

  TextStyle _style(int offset) {
    switch (offset.abs()) {
      case 0:
        return inter(54, w500);
      case 1:
        return inter(36, w400, color: AppColors.neutral600);
      case 2:
        return inter(28, w400, color: AppColors.neutral500);
      default:
        return inter(22, w400, color: AppColors.neutral300);
    }
  }

  void _move(int delta) {
    final n = widget.values.length;
    var next = widget.index + delta;
    next = widget.wrap ? ((next % n) + n) % n : next.clamp(0, n - 1);
    if (next != widget.index) widget.onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        _drag += d.delta.dy;
        while (_drag <= -_step) {
          _drag += _step;
          _move(1);
        }
        while (_drag >= _step) {
          _drag -= _step;
          _move(-1);
        }
      },
      onVerticalDragEnd: (_) => _drag = 0,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var o = -3; o <= 3; o++) ...[if (o > -3) const SizedBox(height: 6), Text(_label(o), style: _style(o))],
        ],
      ),
    );
  }
}

class CenteredAt extends StatelessWidget {
  const CenteredAt({super.key, required this.centerX, required this.top, required this.child, this.width = 120});

  final double centerX;
  final double top;
  final double width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: centerX - width / 2,
      top: top,
      width: width,
      child: Center(child: child),
    );
  }
}
