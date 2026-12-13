import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../model/rules.dart';
import '../theme/tokens.dart';
import '../sound.dart';
import '../widgets/common.dart';

class UnrecordedScreen extends StatefulWidget {
  const UnrecordedScreen({super.key, required this.book});

  final AttendanceBook book;

  @override
  State<UnrecordedScreen> createState() => _UnrecordedScreenState();
}

class _UnrecordedScreenState extends State<UnrecordedScreen> {
  AttendanceBook get book => widget.book;

  late final List<ClassSession> _sessions = book.unrecordedSessions;
  late final Map<String, AttendStatus> _pick = {for (final s in _sessions) s.key: AttendStatus.attended};
  final Map<String, int> _lateMin = {};

  static const _choices = [
    (AttendStatus.attended, '출석'),
    (AttendStatus.late, '지각'),
    (AttendStatus.absent, '결석'),
    (AttendStatus.cancelled, '휴강'),
  ];

  @override
  Widget build(BuildContext context) {
    final count = _sessions.length;
    var kept = 0.0, lost = 0.0;
    final tally = <AttendStatus, int>{};
    for (final s in _sessions) {
      final st = _pick[s.key]!;
      tally[st] = (tally[st] ?? 0) + 1;
      final price = book.priceOf(s);
      switch (st) {
        case AttendStatus.attended:
          kept += price;
        case AttendStatus.late:
          final k = _lateKept(s);
          kept += k;
          lost += price - k;
        case AttendStatus.absent:
          lost += price;
        default:
      }
    }

    Widget summaryRow(String label, String value, Color color) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: noto(13, w400, color: AppColors.neutral600)),
          Text(value, style: noto(13, w500, color: color)),
        ],
      ),
    );

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 36, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Text('←', style: noto(20, w700)),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '기록 안 한 수업\n', style: noto(30, w700, height: 1.2)),
                        TextSpan(
                          text: count == 0 ? '모두 정리됐어요' : '$count개 · 한 번에 정리해요',
                          style: noto(30, w700, color: AppColors.neutral600, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                for (final s in _sessions) ...[_sessionCard(s), const SizedBox(height: 12)],
                if (count > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
                    decoration: whiteCard(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('정리하면', style: noto(13, w700)),
                        const SizedBox(height: 4),
                        if ((tally[AttendStatus.attended] ?? 0) + (tally[AttendStatus.late] ?? 0) > 0)
                          summaryRow(
                            '출석${(tally[AttendStatus.late] ?? 0) > 0 ? ' · 지각' : ''}',
                            '${(tally[AttendStatus.attended] ?? 0) + (tally[AttendStatus.late] ?? 0)}번 · +${formatWon(kept.round())}원 지킴',
                            AppColors.mint700,
                          ),
                        if (lost > 0)
                          summaryRow(
                            '증발',
                            '${(tally[AttendStatus.absent] ?? 0) + (tally[AttendStatus.late] ?? 0)}번 · -${formatWon(lost.round())}원',
                            AppColors.red600,
                          ),
                        if ((tally[AttendStatus.cancelled] ?? 0) > 0)
                          summaryRow('휴강', '${tally[AttendStatus.cancelled]}번 · 계산에서 빠져요', AppColors.neutral600),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text('  지난 수업은 위치 인증 없이 기록돼요', style: noto(12, w400, color: AppColors.neutral500)),
                ],
              ],
            ),
          ),
        ),
        if (count > 0)
          Positioned(
            left: 24,
            right: 24,
            bottom: 34,
            child: GestureDetector(
              onTap: _save,
              child: Container(
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                child: Text('$count개 저장', style: noto(24, w500, color: AppColors.white)),
              ),
            ),
          ),
      ],
    );
  }

  double _lateKept(ClassSession s) =>
      book.priceOf(s) *
      lateKeptRatio(
        minutesLate: _lateMin[s.key] ?? 10,
        classMinutes: s.subject.periods * minutesPerPeriod,
      ).clamp(0.0, 1.0);

  Widget _sessionCard(ClassSession s) {
    final picked = _pick[s.key]!;
    final absent = picked == AttendStatus.absent;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: whiteCard(22)
          .copyWith(border: Border.all(color: absent ? AppColors.red600 : Colors.transparent, width: 1.5)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${s.date.month}/${s.date.day} ${weekdayKo[s.date.weekday]} · ${two(s.subject.hour)}:${two(s.subject.minute)}',
                      style: noto(12, w400, color: AppColors.neutral600),
                    ),
                    Text(s.subject.name, style: noto(16, w700)),
                  ],
                ),
              ),
              Text('${formatWon(book.priceOf(s).round())}원', style: noto(14, w500)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final (st, label) in _choices) ...[
                Expanded(child: _chip(s, st, label, picked == st)),
                if (st != AttendStatus.cancelled) const SizedBox(width: 6),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _chip(ClassSession s, AttendStatus st, String label, bool on) {
    final (bg, fg) = !on
        ? (AppColors.neutral100, AppColors.neutral700)
        : switch (st) {
            AttendStatus.attended => (AppColors.mint100, AppColors.mint800),
            AttendStatus.late => (AppColors.yellow100, AppColors.yellow800),
            AttendStatus.absent => (AppColors.red600, AppColors.white),
            _ => (AppColors.neutral300, AppColors.ink),
          };
    final text = st == AttendStatus.late && on ? '지각 ${_lateMin[s.key] ?? 10}분' : label;
    return GestureDetector(
      onTap: () async {
        if (st == AttendStatus.late) {
          final m = await _pickMinutes();
          if (m == null) return;
          _lateMin[s.key] = m;
        }
        setState(() => _pick[s.key] = st);
      },
      child: Container(
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
        child: FittedBox(
          child: Text(text, style: noto(13, on ? w700 : w500, color: fg)),
        ),
      ),
    );
  }

  Future<int?> _pickMinutes() => showModalBottomSheet<int>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (c) => Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 34),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('몇 분 늦었나요?', style: noto(20, w700)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final m in const [5, 10, 15, 20, 30, 45])
                GestureDetector(
                  onTap: () => Navigator.pop(c, m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(16)),
                    child: Text('$m분', style: noto(15, w500, color: AppColors.neutral700)),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );

  void _save() {
    Sfx.coin.play();
    for (final s in _sessions) {
      final st = _pick[s.key]!;
      book.record(s, st, lateMinutes: _lateMin[s.key] ?? 10);
    }
    Navigator.pop(context, true);
  }
}
