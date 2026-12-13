import 'package:flutter/material.dart';

import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/wheel.dart';

class EditSubjectScreen extends StatefulWidget {
  const EditSubjectScreen({super.key, required this.data, this.subject});
  final OnboardingData data;
  final Subject? subject;

  @override
  State<EditSubjectScreen> createState() => _EditSubjectScreenState();
}

class _EditSubjectScreenState extends State<EditSubjectScreen> {
  late final Subject s =
      widget.subject?.copy() ?? Subject(name: '', shortName: '', weekdays: [1], hour: 9, minute: 0, periods: 3);
  late final TextEditingController nameController = TextEditingController(text: s.name);

  static const _days = ['MON', 'TUE', 'WED', 'THUR', 'FRI', 'SAT'];
  static const _dayX = [47.0, 107.0, 167.0, 229.0, 287.0, 337.0];
  static const _minutes = [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50, 55];

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  void _save() {
    final name = nameController.text.trim();
    if (name.isEmpty || s.weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('과목명과 요일을 정해 주세요')));
      return;
    }
    s
      ..name = name
      ..shortName = s.shortName.isEmpty ? name.characters.take(3).toString() : s.shortName
      ..needsCheck = false;
    Navigator.pop(context, s);
  }

  @override
  Widget build(BuildContext context) {
    final title = s.name.isEmpty ? '새 과목' : s.name;
    final wheelLabel = noto(12, w500, color: AppColors.neutral600);
    return FigmaCanvas(
      children: [
        const StepDots(step: 6),
        RefreshChip(onTap: () => Navigator.pop(context)),
        Title2(title, '시간이 맞나요?', top: 88, gap: 0),
        Positioned(
          left: 24,
          top: 199,
          child: Text('과목명', style: noto(12, w500, color: AppColors.neutral600)),
        ),
        Positioned(
          left: 24,
          top: 226,
          width: 342,
          height: 33,
          child: TextField(
            controller: nameController,
            onChanged: (_) => setState(() {}),
            style: noto(20, w700),
            cursorColor: AppColors.mint500,
            decoration: const InputDecoration(
              isCollapsed: true,
              contentPadding: EdgeInsets.zero,
              border: InputBorder.none,
              hintText: '예) 대학영어',
            ),
          ),
        ),
        const Positioned(left: 24, top: 257.5, width: 342, height: 1.5, child: ColoredBox(color: AppColors.mint500)),
        for (var i = 0; i < _days.length; i++) ...[
          if (s.weekdays.contains(i + 1))
            CenteredAt(
              centerX: _dayX[i],
              top: 266,
              width: 50,
              child: Text('.', style: noto(12, w700, color: AppColors.mint500)),
            ),
          CenteredAt(
            centerX: _dayX[i],
            top: 284 - 6,
            width: 56,
            child: GestureDetector(
              onTap: () => setState(() {
                s.weekdays.contains(i + 1) ? s.weekdays.remove(i + 1) : s.weekdays.add(i + 1);
                s.weekdays.sort();
              }),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Text(
                  _days[i],
                  style: noto(12, w500, color: s.weekdays.contains(i + 1) ? AppColors.mint500 : AppColors.neutral600),
                ),
              ),
            ),
          ),
        ],
        CenteredAt(centerX: 65, top: 350, child: Text('시', style: wheelLabel)),
        CenteredAt(centerX: 195, top: 350, child: Text('분', style: wheelLabel)),
        CenteredAt(centerX: 324, top: 350, child: Text('교시', style: wheelLabel)),
        Positioned(
          left: 0,
          top: 378,
          width: 390,
          height: 376,
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              svg('hourglass_031', width: 390, height: 400),
              Positioned(
                left: 24,
                top: 166,
                width: 342,
                height: 68,
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.neutral200),
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              CenteredAt(
                centerX: 65,
                top: 44.5,
                width: 120,
                child: WheelColumn(
                  values: [for (var h = 0; h < 24; h++) '$h'],
                  index: s.hour,
                  onChanged: (i) => setState(() => s.hour = i),
                ),
              ),
              CenteredAt(
                centerX: 195,
                top: 44.5,
                width: 120,
                child: WheelColumn(
                  values: [for (final m in _minutes) two(m)],
                  index: _minutes.indexOf(s.minute - s.minute % 5),
                  onChanged: (i) => setState(() => s.minute = _minutes[i]),
                ),
              ),
              CenteredAt(
                centerX: 324,
                top: 44.5,
                width: 120,
                child: WheelColumn(
                  values: const ['1', '2', '3', '4'],
                  index: s.periods - 1,
                  wrap: false,
                  onChanged: (i) => setState(() => s.periods = i + 1),
                ),
              ),
            ],
          ),
        ),
        BottomPillButton(label: '저장', onTap: _save),
      ],
    );
  }
}
