import 'package:flutter/material.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';

class ToastContent {
  const ToastContent(this.title, this.subtitle, {this.action, this.lateMinutes});

  final String title;
  final String subtitle;
  final String? action;
  final int? lateMinutes;

  factory ToastContent.lateSuggest(DateTime at, int minutes) => ToastContent(
    '${two(at.hour)}:${two(at.minute)}에 켰어요 · $minutes분 늦었나요?',
    '그냥 두면 5초 뒤 출석으로 남아요',
    action: '지각으로',
    lateMinutes: minutes,
  );

  factory ToastContent.attended(ClassSession s, AttendanceBook book) => ToastContent(
    '${s.subject.name} 출석 · ${formatWon(book.keptOf(s).round())}원 지켰어요',
    '위치 인증 전이라 친구 리그엔 안 들어가요',
    action: '인증하기',
  );

  factory ToastContent.late(ClassSession s, AttendanceBook book) {
    final lost = book.priceOf(s) - book.keptOf(s);
    return ToastContent(
      '${s.subject.name} 지각 · ${formatWon(book.keptOf(s).round())}원 지켰어요',
      lost.round() == 0
          ? '${book.lateMinutesOf(s)}분 늦었지만 이번엔 전액 인정돼요'
          : '${book.lateMinutesOf(s)}분 늦어서 ${formatWon(lost.round())}원이 빠졌어요',
    );
  }

  factory ToastContent.excused(ClassSession s) => ToastContent('${s.subject.name} 공결 · 증발 0원', '손실과 결석 한도에서 빼 뒀어요');

  factory ToastContent.absent(ClassSession s, AttendanceBook book) => ToastContent(
    '${s.subject.name} 결석 · ${formatWon(book.priceOf(s).round())}원 날아갔어요',
    '벌금 저금통에 ${formatWon(AttendanceBook.penaltyPerAbsence)}원 넣었어요',
  );
}

class AttendToast extends StatelessWidget {
  const AttendToast({super.key, required this.content, this.onAction});

  final ToastContent content;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 358,
      height: 68,
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      decoration: BoxDecoration(
        color: AppColors.mint500,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.toast,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: AppColors.mint100, shape: BoxShape.circle),
            child: svg('toast_check', width: 22, height: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 35,
              child: Stack(
                children: [
                  Positioned(
                    left: 5,
                    right: 0,
                    top: 0,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(content.title, style: noto(14, w700), maxLines: 1),
                    ),
                  ),
                  Positioned(
                    left: 5,
                    right: 0,
                    top: 21,
                    child: Text(
                      content.subtitle,
                      style: noto(12, w400, color: AppColors.neutral700),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (content.action != null) ...[
            const SizedBox(width: 12),
            GestureDetector(
              onTap: onAction,
              behavior: HitTestBehavior.opaque,
              child: Text(
                content.action!,
                style: noto(
                  12,
                  content.lateMinutes != null ? w700 : w500,
                  color: content.lateMinutes != null ? const Color(0xFFFFC21A) : AppColors.ink,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class AbsenceDialog extends StatefulWidget {
  const AbsenceDialog({
    super.key,
    required this.session,
    required this.book,
    required this.onConfirm,
    required this.onCancel,
    required this.onOther,
    this.initialReason,
  });

  final ClassSession session;
  final AttendanceBook book;
  final ValueChanged<String?> onConfirm;
  final VoidCallback onCancel;
  final VoidCallback onOther;
  final String? initialReason;

  @override
  State<AbsenceDialog> createState() => _AbsenceDialogState();
}

class _AbsenceDialogState extends State<AbsenceDialog> {
  late String? _reason = widget.initialReason;

  bool get _excused => _reason == '공결';

  @override
  Widget build(BuildContext context) {
    final book = widget.book;
    final session = widget.session;
    final subject = session.subject;
    final price = (subject.periods * book.pricePerPeriod).round();
    final before = book.recoveryRate();
    final after = book.recoveryRate(target: session, ifStatus: AttendStatus.absent);
    final limit = book.absenceLimit(subject);
    final used = book.absencesOf(subject) + (_excused ? 0 : 1);
    final tteokbokki = (price / AttendanceBook.tteokbokkiPrice).toStringAsFixed(1);

    final amount = '-${formatWon(price)}';
    final amountColor = _excused ? AppColors.neutral400 : AppColors.red600;
    final strike = _excused ? TextDecoration.lineThrough : null;
    final red = pixel(40, color: amountColor).copyWith(decoration: strike, decorationColor: amountColor);
    final muted = AppColors.neutral600;

    Widget row(String label, Widget value) => Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.neutral200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: noto(13, w400, color: muted)),
          value,
        ],
      ),
    );

    return Container(
      width: 334,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppShadows.cardNeutral,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          svg('char_sad', width: 110, height: 110),
          const SizedBox(height: 14),
          Text(_excused ? '${subject.name}, 공결로 기록할까요?' : '${subject.name}, 결석할까요?', style: noto(16, w700)),
          const SizedBox(height: 10),
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(amount.substring(0, amount.length - 2), style: red),
              Opacity(
                opacity: _excused ? 1 : 0.55,
                child: Text(amount[amount.length - 2], style: red),
              ),
              Opacity(
                opacity: _excused ? 1 : 0.25,
                child: Text(amount[amount.length - 1], style: red),
              ),
              Opacity(
                opacity: _excused ? 1 : 0.6,
                child: Text(
                  '원',
                  style: noto(15, w700, color: amountColor, decoration: strike),
                ),
              ),
            ],
          ),
          if (_excused) ...[
            const SizedBox(height: 4),
            Text('공결은 증발에서 빼 둘게요 · 결석 한도에도 안 세요', style: noto(13, w500, color: AppColors.mint800)),
          ] else ...[
            svg('evap_dots', width: 190, height: 12),
            const SizedBox(height: 4),
            Text('${subject.periods}조각이 날아가요 · 떡볶이 $tteokbokki인분', style: noto(13, w400, color: muted)),
          ],
          const SizedBox(height: 14),
          Text('왜 빠지나요? · 골라도 되고 안 골라도 돼요', style: noto(12, w400, color: AppColors.neutral500)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            alignment: WrapAlignment.center,
            children: [for (final r in absenceReasons) _reasonChip(r)],
          ),
          const SizedBox(height: 18),
          row(
            '본전 회수율',
            Row(
              children: [
                Text('${formatRate(before)} →', style: inter(13, w400, color: muted)),
                const SizedBox(width: 4),
                _excused
                    ? Text('${formatRate(before)} 그대로', style: noto(13, w500, color: AppColors.mint800))
                    : Text(formatRate(after), style: noto(13, w500, color: AppColors.red600)),
              ],
            ),
          ),
          row(
            '결석 한도',
            Row(
              children: [
                for (var i = 0; i < limit; i++) ...[
                  svg(i < used ? 'limit_on' : 'limit_off', width: 9, height: 9),
                  const SizedBox(width: 5),
                ],
                Text(
                  _excused ? '$limit번 중 $used번 (안 셈)' : '$limit번 중 $used번',
                  style: noto(13, w500, color: !_excused && used >= limit ? AppColors.red600 : AppColors.ink),
                ),
              ],
            ),
          ),
          row(
            '벌금 저금통',
            Text(_excused ? '없음' : '+${formatWon(AttendanceBook.penaltyPerAbsence)}원', style: noto(13, w500)),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => widget.onConfirm(_reason),
            child: Container(
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
              child: Text(_excused ? '공결로 기록' : '결석 처리', style: noto(24, w500, color: AppColors.white)),
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: widget.onCancel,
            child: Text('취소', style: noto(14, w500)),
          ),
          const SizedBox(height: 16),
          Container(height: 1, color: AppColors.neutral200),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: widget.onOther,
            child: Text(
              '휴강이었어요 · 늦게라도 갔어요',
              style: noto(12, w400, color: muted, decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reasonChip(String r) {
    final on = _reason == r;
    return GestureDetector(
      onTap: () => setState(() => _reason = on ? null : r),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: on ? AppColors.mint100 : AppColors.neutral100,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: on ? AppColors.mint600 : Colors.transparent),
        ),
        child: Text(r, style: noto(13, on ? w700 : w500, color: on ? AppColors.mint800 : AppColors.neutral700)),
      ),
    );
  }
}

class LimitWarning extends StatelessWidget {
  const LimitWarning({super.key, required this.subject, required this.book, required this.onClose});

  final Subject subject;
  final AttendanceBook book;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final limit = book.absenceLimit(subject);
    final used = book.absencesOf(subject);
    final left = limit - used;
    final upcoming = book.upcomingOf(subject);
    final upcomingWon = upcoming.fold(0.0, (sum, s) => sum + book.priceOf(s)).round();

    Widget row(String label, String value) => Container(
      height: 41,
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.neutral200)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: noto(13, w400, color: AppColors.neutral600, height: 16 / 13),
          ),
          Text(value, style: noto(13, w500, height: 16 / 13)),
        ],
      ),
    );

    return Container(
      width: 334,
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 36),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: AppShadows.cardNeutral,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          svg('candle_melted', width: 82, height: 95),
          const SizedBox(height: 14),
          Text('${subject.name} 결석 한도까지', style: noto(16, w700, height: 19 / 16)),
          const SizedBox(height: 2),
          Text(left <= 0 ? '한도를 다 썼어요' : '$left번 남았어요', style: noto(30, w700, height: 36 / 30)),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              for (var i = 0; i < limit; i++)
                Container(
                  width: 60,
                  height: 60,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < used ? const Color(0xFFFF0022) : null,
                    border: i < used ? null : Border.all(color: AppColors.mint500, width: 2),
                  ),
                  child: i < used ? const Icon(Icons.close_rounded, size: 26, color: AppColors.white) : null,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            left <= 0 ? '더 빠지면 F예요 · 수업 횟수의 1/4' : '${left == 1 ? '한' : '$left'} 번 더 빠지면 F 위험 · 수업 횟수의 1/4',
            style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
          ),
          const SizedBox(height: 14),
          row('남은 수업', '${upcoming.length}번 · ${formatWon(upcomingWon)}원'),
          row('이번 학기 증발', '${formatWon(book.lostOfSubject(subject))}원'),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: onClose,
            child: Container(
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
              child: Text(
                '알겠어요, 꼭 갈게요',
                style: noto(24, w500, color: AppColors.white, height: 29 / 24),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RecordSheet extends StatefulWidget {
  const RecordSheet({
    super.key,
    required this.session,
    required this.book,
    required this.onLate,
    required this.onCancelled,
    required this.onExcused,
    required this.onClear,
  });

  final ClassSession session;
  final AttendanceBook book;
  final ValueChanged<int> onLate;
  final ValueChanged<bool> onCancelled;
  final VoidCallback onExcused;
  final VoidCallback onClear;

  @override
  State<RecordSheet> createState() => _RecordSheetState();
}

class _RecordSheetState extends State<RecordSheet> {
  bool _pickingMinutes = false;
  bool _confirmingCancel = false;
  late bool _makeup = widget.book.hasMakeup(widget.session);

  static const _minutes = [5, 10, 15, 20, 30, 45];

  String get _currentLabel => switch (widget.book.statusOf(widget.session)) {
    null => '아직 기록 전이에요',
    AttendStatus.attended => '지금은 출석으로 기록돼 있어요',
    AttendStatus.late => '지금은 ${widget.book.lateMinutesOf(widget.session)}분 지각으로 기록돼 있어요',
    AttendStatus.absent => '지금은 결석으로 기록돼 있어요',
    AttendStatus.cancelled => '지금은 휴강으로 기록돼 있어요',
    AttendStatus.excused => '지금은 공결로 기록돼 있어요',
  };

  @override
  Widget build(BuildContext context) {
    final s = widget.session.subject;
    final time = '${two(s.hour)}:${two(s.minute)} 수업';
    final title = _confirmingCancel
        ? '${s.name}, 휴강이에요'
        : _pickingMinutes
        ? '몇 분 늦었나요?'
        : '${s.name} 기록 바꾸기';
    final subtitle = _confirmingCancel
        ? (_makeup ? '보강하면 빚은 없던 걸로 할게요' : '내 잘못이 아니니까 교수님 빚으로 달아둘게요')
        : _pickingMinutes
        ? '늦은 만큼 지킨 돈에서 빠져요 · $time'
        : '$_currentLabel · $time';

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 34),
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: AppColors.neutral200, borderRadius: BorderRadius.circular(2)),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.only(top: 12, bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: noto(20, w700)),
                const SizedBox(height: 4),
                Text(subtitle, style: noto(13, w400, color: AppColors.neutral600)),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (_confirmingCancel) ..._cancelConfirm() else if (_pickingMinutes) ..._minuteChips() else ..._options(),
        ],
      ),
    );
  }

  List<Widget> _options() => [
    _Option(
      title: '지각',
      caption: '몇 분 늦었는지 고르기 · 늦은 만큼 차감',
      background: AppColors.yellow100,
      titleColor: AppColors.yellow800,
      captionColor: AppColors.yellow700,
      onTap: () => setState(() => _pickingMinutes = true),
    ),
    const SizedBox(height: 8),
    _Option(
      title: '휴강',
      caption: '수업이 없었어요 · 0원, 1교시 가격 다시 계산',
      border: AppColors.neutral200,
      onTap: () => setState(() => _confirmingCancel = true),
    ),
    if (widget.book.statusOf(widget.session) != AttendStatus.excused) ...[
      const SizedBox(height: 8),
      _Option(
        title: '공결',
        caption: '학교에서 인정한 결석 · 증발 0원, 한도에 안 셈',
        background: AppColors.mint100,
        titleColor: AppColors.mint800,
        captionColor: AppColors.mint700,
        onTap: widget.onExcused,
      ),
    ],
    const SizedBox(height: 8),
    GestureDetector(
      onTap: widget.onClear,
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text('기록 지우기', style: noto(13, w500, color: AppColors.neutral500)),
      ),
    ),
  ];

  List<Widget> _cancelConfirm() {
    final book = widget.book;
    final s = widget.session;
    final per = book.perPeriodOf(s);
    final price = (s.subject.periods * per).round();
    final already = book.statusOf(s) == AttendStatus.cancelled;
    final nth = book.cancelledSessions.length + (already ? 0 : 1);
    final others = book.professorDebt - (already && !book.hasMakeup(s) ? price : 0);
    final total = others + (_makeup ? 0 : price);
    final strike = _makeup ? TextDecoration.lineThrough : null;

    Widget line(String label, String value, {bool strong = false, TextDecoration? deco}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: noto(13, strong ? w700 : w400, color: strong ? AppColors.ink : AppColors.neutral600)),
          Text(
            value,
            style: noto(
              13,
              strong ? w700 : w500,
              color: deco != null ? AppColors.neutral500 : AppColors.ink,
              decoration: deco,
            ),
          ),
        ],
      ),
    );

    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
        decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('교수님 빚 · 이번 휴강', style: noto(12, w400, color: AppColors.neutral600)),
                if (_makeup)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.mint100,
                      border: Border.all(color: AppColors.mint600),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text('보강 예정', style: noto(11, w700, color: AppColors.mint800)),
                  ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(formatWon(price), style: pixel(36, color: _makeup ? AppColors.neutral400 : AppColors.ink)),
                    if (_makeup)
                      Positioned(left: 0, right: 0, child: Container(height: 2, color: AppColors.neutral500)),
                  ],
                ),
                const SizedBox(width: 3),
                Text('원', style: noto(14, w700, color: _makeup ? AppColors.neutral500 : AppColors.ink)),
              ],
            ),
            const SizedBox(height: 8),
            Container(height: 1, color: AppColors.neutral200),
            const SizedBox(height: 4),
            line('${s.subject.periods}교시 × ${formatWon(per.round())}원', '${formatWon(price)}원', deco: strike),
            line('이번 학기 휴강', '$nth번째'),
            line('학기 누적 교수님 빚', '${formatWon(total)}원', strong: true),
          ],
        ),
      ),
      const SizedBox(height: 14),
      Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('보강이 잡혔어요', style: noto(14, w700)),
                Text('켜면 빚에서 빼고, 보강은 평소처럼 출결 체크', style: noto(11, w400, color: AppColors.neutral600)),
              ],
            ),
          ),
          MintSwitch(value: _makeup, onChanged: (v) => setState(() => _makeup = v)),
        ],
      ),
      const SizedBox(height: 12),
      Text('ⓘ 휴강은 회수율에서 빠지고, 남은 수업으로 1교시 가격을 다시 계산해요', style: noto(11, w400, color: AppColors.neutral500)),
      const SizedBox(height: 14),
      GestureDetector(
        onTap: () => widget.onCancelled(_makeup),
        child: Container(
          height: 60,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
          child: Text('휴강으로 기록', style: noto(20, w500, color: AppColors.white)),
        ),
      ),
      GestureDetector(
        onTap: () => setState(() => _confirmingCancel = false),
        child: Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Text('뒤로', style: noto(13, w500, color: AppColors.neutral500)),
        ),
      ),
    ];
  }

  List<Widget> _minuteChips() => [
    Wrap(
      spacing: 6,
      runSpacing: 6,
      alignment: WrapAlignment.center,
      children: [
        for (final m in _minutes)
          GestureDetector(
            onTap: () => widget.onLate(m),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(16)),
              child: Text('$m분', style: noto(15, w500, color: AppColors.neutral700)),
            ),
          ),
      ],
    ),
    const SizedBox(height: 8),
    GestureDetector(
      onTap: () => setState(() => _pickingMinutes = false),
      child: Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Text('뒤로', style: noto(13, w500, color: AppColors.neutral500)),
      ),
    ),
  ];
}

class _Option extends StatelessWidget {
  const _Option({
    required this.title,
    required this.caption,
    required this.onTap,
    this.background = AppColors.white,
    this.border,
    this.titleColor = AppColors.ink,
    this.captionColor = AppColors.neutral600,
  });

  final String title;
  final String caption;
  final VoidCallback onTap;
  final Color background;
  final Color? border;
  final Color titleColor;
  final Color captionColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(18),
          border: border == null ? null : Border.all(color: border!),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: noto(15, w700, color: titleColor)),
                const SizedBox(height: 2),
                Text(caption, style: noto(12, w400, color: captionColor)),
              ],
            ),
            Text('→', style: noto(15, w700, color: titleColor)),
          ],
        ),
      ),
    );
  }
}
