import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../model/rules.dart';
import '../model/storage.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/wheel.dart';
import 's01_money.dart';
import 's05_home.dart';
import 's18_splash.dart';
import 's02_semester.dart';
import 's25_no_class.dart';
import 's35_group_home.dart';
import '../model/group.dart';
import 'tabs.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.book});

  final AttendanceBook book;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AttendanceBook get book => widget.book;
  OnboardingData get data => book.data;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    widget.book.notifyChanged();
  }

  @override
  Widget build(BuildContext context) {
    final units = data.units;
    final onBase = units.where((u) => u.on && !u.custom).toList();
    final custom = units.where((u) => u.custom).length;
    final unitLabel = onBase.isEmpty ? '내 단위만' : '${onBase.first.name} 외 ${onBase.length - 1}개 · 내 단위 $custom';

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 56, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text(
                    '${data.start.year}년 ${data.start.month >= 8 ? 2 : 1}학기 · ${data.subjects.length}과목',
                    style: noto(26, w700, height: 1.2),
                  ),
                ),
                const SizedBox(height: 20),
                _section('돈'),
                _group([
                  _row('등록금 · 장학금', trailing: '바꾸면 다시 계산', onTap: _editMoney),
                  _row('목표 회수율', trailing: '${data.targetPercent}%', bold: true, onTap: _editTarget),
                  _row('환산 단위', trailing: unitLabel, bold: true, onTap: _openUnits),
                ]),
                _section('학기 · 시간표'),
                _group([
                  _row(
                    '학기',
                    trailing:
                        '${data.start.month}/${data.start.day} – ${data.end.month}/${data.end.day} · ${data.weeks}주',
                    onTap: () async {
                      await Navigator.push(context, slideRoute(SemesterScreen(data: data, book: book)));
                      if (mounted) setState(() {});
                    },
                  ),
                  _row(
                    '수업 없는 날',
                    trailing: data.holidaySummary,
                    onTap: () async {
                      await Navigator.push(context, slideRoute(NoClassScreen(data: data, book: book)));
                      if (mounted) setState(() {});
                    },
                  ),
                ]),
                _section('알림'),
                _group([
                  _row(
                    '알림 시간',
                    trailing: '수업 ${data.notifyBeforeMinutes}분 전${data.remindUnrecorded ? ' · 미기록' : ''}',
                    bold: true,
                    onTap: _openNotify,
                  ),
                ]),
                _section('친구 그룹'),
                _group([
                  _row(
                    '친구 그룹 · 본전 리그',
                    trailing: groupsOf(widget.book).current?.name ?? '친구랑 같이 감시',
                    onTap: () => openGroup(context, widget.book),
                  ),
                ], color: AppColors.mint100),
                _section('데이터'),
                _group([
                  _actionRow(
                    icon: Icons.restart_alt_rounded,
                    title: '처음부터 다시 시작',
                    caption: '등록금 · 시간표부터 새로 입력해요',
                    onTap: _restart,
                  ),
                  _actionRow(
                    icon: Icons.delete_outline_rounded,
                    title: '기록 전체 지우기',
                    caption: '출결 기록만 지우고 시간표는 그대로',
                    danger: true,
                    onTap: _clearAll,
                  ),
                ]),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 760,
          child: PillTabBar(selected: 3, onSelect: (i) => goToTab(context, book, from: 3, to: i)),
        ),
      ],
    );
  }

  Future<void> _openUnits() async {
    await Navigator.of(context).push(slideRoute(UnitsScreen(book: book)));
    setState(() {});
  }

  Future<void> _editTarget() async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _SheetFrame(
        title: '목표 회수율',
        subtitle: '홈 막대의 검은 눈금이 이 위치로 옮겨가요',
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in const [70, 80, 85, 90, 95, 100])
              _Chip(label: '$p%', on: p == data.targetPercent, onTap: () => Navigator.pop(context, p)),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => data.targetPercent = picked);
  }

  Future<void> _editMoney() async {
    final result = await showModalBottomSheet<({int tuition, int scholarship})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _MoneySheet(tuition: data.tuition, scholarship: data.scholarship),
    );
    if (result == null || !mounted) return;
    if (result.tuition == data.tuition && result.scholarship == data.scholarship) return;
    if (book.recordedCount == 0) {
      setState(() => book.changeMoney(tuition: result.tuition, scholarship: result.scholarship, keepPast: false));
      return;
    }
    final keep = await showDialog<bool>(
      context: context,
      barrierColor: const Color(0x73142221),
      builder: (_) => RecalcDialog(book: book, tuition: result.tuition, scholarship: result.scholarship),
    );
    if (keep == null) return;
    setState(() => book.changeMoney(tuition: result.tuition, scholarship: result.scholarship, keepPast: keep));
  }

  Future<void> _clearAll() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('기록을 모두 지울까요?', style: noto(17, w700)),
        content: Text('출석 · 결석 · 지각 기록이 전부 사라지고 되돌릴 수 없어요.', style: noto(14, w400)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('지우기')),
        ],
      ),
    );
    if (ok == true) setState(book.clearAll);
  }

  Future<void> _openNotify() async {
    await Navigator.of(context).push(slideRoute(NotifyTimeScreen(book: widget.book)));
    if (mounted) setState(() {});
  }

  Future<void> _restart() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text('처음부터 다시 시작할까요?', style: noto(17, w700)),
        content: Text('등록금 · 시간표 · 기록이 모두 지워지고 온보딩부터 다시 시작해요.', style: noto(14, w400)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('취소')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('다시 시작')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    book.onChange = null;
    await AppStore.reset();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => SplashScreen(next: () => TuitionScreen(data: OnboardingData())),
      ),
      (_) => false,
    );
  }

  Widget _section(String label) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 8),
    child: Text(
      label,
      style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
    ),
  );

  Widget _group(List<Widget> rows, {Color color = AppColors.white}) => Container(
    decoration: whiteCard(22).copyWith(color: color),
    padding: const EdgeInsets.fromLTRB(18, 2, 18, 2),
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) Container(height: 1, color: AppColors.neutral100),
          rows[i],
        ],
      ],
    ),
  );

  Widget _row(String title, {String? trailing, bool bold = false, VoidCallback? onTap}) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: SizedBox(
      height: 46,
      child: Row(
        children: [
          Text(title, style: noto(15, w500, height: 18 / 15)),
          const Spacer(),
          if (trailing != null)
            Text(
              trailing,
              style: noto(13, bold ? w700 : w400, color: bold ? AppColors.ink : AppColors.neutral600, height: 16 / 13),
            ),
          if (onTap != null || trailing != null) ...[
            const SizedBox(width: 4),
            svg('icon_chevron_right', width: 16, height: 16),
          ],
        ],
      ),
    ),
  );

  Widget _actionRow({
    required IconData icon,
    required String title,
    required String caption,
    required VoidCallback onTap,
    bool danger = false,
  }) {
    final fg = danger ? AppColors.red600 : AppColors.ink;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        height: 62,
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: danger ? AppColors.red50 : AppColors.neutral100, shape: BoxShape.circle),
              child: Icon(icon, size: 19, color: fg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: noto(15, w500, color: fg, height: 18 / 15),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    caption,
                    style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                  ),
                ],
              ),
            ),
            svg('icon_chevron_right', width: 16, height: 16),
          ],
        ),
      ),
    );
  }
}

class _PriceCard extends StatelessWidget {
  const _PriceCard({required this.caption, required this.won, required this.footer});

  final String caption;
  final int won;
  final String footer;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: AppColors.mint500,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.cardBrand,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            caption,
            style: noto(12, w400, color: AppColors.neutral700, height: 14 / 12),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(formatWon(won), style: pixel(40).copyWith(height: 51 / 40)),
              const SizedBox(width: 4),
              Text('원', style: noto(15, w700, height: 18 / 15)),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            footer,
            style: noto(12, w400, color: AppColors.neutral700, height: 14 / 12),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: on ? AppColors.mint100 : AppColors.neutral100,
        borderRadius: BorderRadius.circular(18),
        border: on ? Border.all(color: AppColors.mint600) : null,
      ),
      child: Text(
        label,
        style: noto(14, on ? w700 : w500, color: on ? AppColors.mint800 : AppColors.neutral700, height: 17 / 14),
      ),
    ),
  );
}

class _SheetFrame extends StatelessWidget {
  const _SheetFrame({required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: EdgeInsets.fromLTRB(24, 12, 24, 28 + MediaQuery.of(context).viewInsets.bottom),
    decoration: const BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(color: AppColors.neutral200, borderRadius: BorderRadius.circular(2)),
          ),
        ),
        const SizedBox(height: 16),
        Text(title, style: noto(22, w700)),
        const SizedBox(height: 4),
        Text(subtitle, style: noto(13, w400, color: AppColors.neutral600)),
        const SizedBox(height: 18),
        child,
      ],
    ),
  );
}

Widget _field(TextEditingController c, {String? suffix, bool number = false, ValueChanged<String>? onChanged}) =>
    Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(16)),
      child: TextField(
        controller: c,
        onChanged: onChanged,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        inputFormatters: number ? [FilteringTextInputFormatter.digitsOnly] : null,
        style: noto(16, w500),
        decoration: InputDecoration(
          border: InputBorder.none,
          suffixText: suffix,
          suffixStyle: noto(13, w400, color: AppColors.neutral600),
        ),
      ),
    );

Widget _label(String text) => Padding(
  padding: const EdgeInsets.only(bottom: 8, top: 4),
  child: Text(text, style: noto(12, w500, color: AppColors.neutral600)),
);

Widget _darkButton(String label, VoidCallback? onTap) => GestureDetector(
  onTap: onTap,
  child: Opacity(
    opacity: onTap == null ? 0.35 : 1,
    child: Container(
      height: 60,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
      child: Text(label, style: noto(22, w500, color: AppColors.white)),
    ),
  ),
);

class _MoneySheet extends StatefulWidget {
  const _MoneySheet({required this.tuition, required this.scholarship});

  final int tuition;
  final int scholarship;

  @override
  State<_MoneySheet> createState() => _MoneySheetState();
}

class _MoneySheetState extends State<_MoneySheet> {
  late final _tuition = TextEditingController(text: '${widget.tuition}');
  late final _scholarship = TextEditingController(text: '${widget.scholarship}');

  int get _t => int.tryParse(_tuition.text) ?? 0;
  int get _s => int.tryParse(_scholarship.text) ?? 0;

  @override
  Widget build(BuildContext context) {
    final ok = canProceedWithMoney(tuition: _t, scholarship: _s);
    return _SheetFrame(
      title: '등록금 · 장학금',
      subtitle: '바꾸면 1교시 가격을 다시 계산해요',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _label('등록금'),
          _field(_tuition, suffix: '원', number: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 10),
          _label('장학금'),
          _field(_scholarship, suffix: '원', number: true, onChanged: (_) => setState(() {})),
          const SizedBox(height: 10),
          Text('실부담 ${formatWon(_t - _s)}원', style: noto(14, w700, color: AppColors.mint800)),
          const SizedBox(height: 18),
          _darkButton('다시 계산', ok ? () => Navigator.pop(context, (tuition: _t, scholarship: _s)) : null),
        ],
      ),
    );
  }
}

class RecalcDialog extends StatelessWidget {
  const RecalcDialog({super.key, required this.book, required this.tuition, required this.scholarship});

  final AttendanceBook book;
  final int tuition;
  final int scholarship;

  @override
  Widget build(BuildContext context) {
    final oldPrice = book.pricePerPeriod;
    final newPrice = book.perPeriodFor(tuition: tuition, scholarship: scholarship);
    final lostNow = book.lostTotal;
    final lostNew = book.lostTotalAt(newPrice);
    final what = scholarship != book.data.scholarship ? '장학금' : '등록금';

    Widget line(String label, String value, {bool strong = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: noto(13, w400, color: AppColors.neutral600)),
          Text(value, style: noto(13, strong ? w700 : w500, color: strong ? AppColors.mint800 : AppColors.ink)),
        ],
      ),
    );

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      child: Container(
        width: 334,
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 22),
        decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(32)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            svg('char_small', width: 96, height: 96),
            const SizedBox(height: 14),
            Text('지난 기록도 새 가격으로 바꿀까요?', style: noto(17, w700)),
            const SizedBox(height: 10),
            Text(
              '$what이 바뀌어서 1교시 가격이\n${formatWon(oldPrice.round())}원 → ${formatWon(newPrice.round())}원이 됐어요.\n'
              '지난 기록 ${book.recordedCount}개는 기록할 때 금액으로 남아 있어요.',
              textAlign: TextAlign.center,
              style: noto(13, w400, color: AppColors.neutral600, height: 1.5),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  line('그대로 두면', '증발 ${formatWon(lostNow)}원 유지', strong: true),
                  line('모두 새 가격이면', '증발 ${formatWon(lostNew)}원으로 ${lostNew <= lostNow ? '줄어요' : '늘어요'}'),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _darkButton('그대로 두기', () => Navigator.pop(context, true)),
            const SizedBox(height: 14),
            GestureDetector(
              onTap: () => Navigator.pop(context, false),
              child: Text('모두 새 가격으로', style: noto(14, w500)),
            ),
          ],
        ),
      ),
    );
  }
}

class UnitsScreen extends StatefulWidget {
  const UnitsScreen({super.key, required this.book});

  final AttendanceBook book;

  static const maxCustom = 5;

  @override
  State<UnitsScreen> createState() => _UnitsScreenState();
}

class _UnitsScreenState extends State<UnitsScreen> {
  OnboardingData get data => widget.book.data;

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    widget.book.notifyChanged();
  }

  ClassSession? get _sample {
    final today = widget.book.sessionsOn(widget.book.today);
    if (today.isEmpty) return null;
    return today.lastWhere((s) => !widget.book.isUpcoming(s), orElse: () => today.first);
  }

  @override
  Widget build(BuildContext context) {
    final sample = _sample;
    final price = sample == null ? widget.book.pricePerPeriod.round() : widget.book.priceOf(sample).round();
    final base = data.units.where((u) => !u.custom).toList();
    final custom = data.units.where((u) => u.custom).toList();
    final active = data.activeUnits;

    return FigmaCanvas(
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 48, 20, 120),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(color: AppColors.neutral100, shape: BoxShape.circle),
                    child: Text('←', style: noto(18, w700)),
                  ),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(text: '환산 단위\n', style: noto(26, w700, height: 1.2)),
                        TextSpan(
                          text: '금액을 뭘로 바꿔 볼까요?',
                          style: noto(26, w700, color: AppColors.neutral600, height: 1.2),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                _PriceCard(
                  caption: sample == null ? '1교시 · 지금 단위로 보면' : '${sample.subject.name} 1회 · 지금 단위로 보면',
                  won: price,
                  footer: '= ${active.take(2).map((u) => u.describe(price)).join(' · ')}',
                ),
                const SizedBox(height: 18),
                Text(
                  '기본 단위 · 켜 둔 단위에서 무작위로 보여줘요',
                  style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: whiteCard(22),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final u in base) _Chip(label: u.name, on: u.on, onTap: () => setState(() => u.on = !u.on)),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  '내 단위 · ${custom.length} / ${UnitsScreen.maxCustom}',
                  style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.fromLTRB(18, 6, 18, 6),
                  decoration: whiteCard(22),
                  child: Column(
                    children: [
                      for (final u in custom) ...[
                        Dismissible(
                          key: ObjectKey(u),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => setState(() => data.units.remove(u)),
                          background: Container(
                            alignment: Alignment.centerRight,
                            color: AppColors.red50,
                            padding: const EdgeInsets.only(right: 12),
                            child: Text('삭제', style: noto(13, w700, color: AppColors.red600)),
                          ),
                          child: SizedBox(
                            height: 58,
                            child: Row(
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(u.name, style: noto(15, w500, height: 18 / 15)),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${formatWon(u.price)}원 · ${u.counter} → "${u.describe(price)}"',
                                      style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                MintSwitch(value: u.on, onChanged: (v) => setState(() => u.on = v)),
                              ],
                            ),
                          ),
                        ),
                        Container(height: 1, color: AppColors.neutral100),
                      ],
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: custom.length >= UnitsScreen.maxCustom ? null : () => _addUnit(sample, price),
                        child: SizedBox(
                          height: 46,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              custom.length >= UnitsScreen.maxCustom ? '내 단위는 5개까지 만들 수 있어요' : '+ 내 단위 추가',
                              style: noto(15, w700, color: AppColors.mint700),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text('최애 메뉴 가격이나 내 알바 시급을 넣으면 금액이 더 와닿아요', style: noto(12, w400, color: AppColors.neutral600)),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 760,
          child: PillTabBar(
            selected: 3,
            onSelect: (i) {
              if (i == 3) return Navigator.pop(context);
              Navigator.pop(context);
              goToTab(context, widget.book, from: 3, to: i);
            },
          ),
        ),
      ],
    );
  }

  Future<void> _addUnit(ClassSession? sample, int price) async {
    final unit = await showModalBottomSheet<MoneyUnit>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddUnitSheet(sampleName: sample?.subject.name ?? '1교시', samplePrice: price),
    );
    if (unit != null) setState(() => data.units.add(unit));
  }
}

class _AddUnitSheet extends StatefulWidget {
  const _AddUnitSheet({required this.sampleName, required this.samplePrice});

  final String sampleName;
  final int samplePrice;

  @override
  State<_AddUnitSheet> createState() => _AddUnitSheetState();
}

class _AddUnitSheetState extends State<_AddUnitSheet> {
  final _name = TextEditingController();
  final _price = TextEditingController();
  final _counter = TextEditingController(text: '개');

  @override
  Widget build(BuildContext context) {
    final price = int.tryParse(_price.text) ?? 0;
    final ready = _name.text.trim().isNotEmpty && price > 0 && _counter.text.trim().isNotEmpty;
    final preview = MoneyUnit(_name.text.trim(), price, _counter.text.trim());
    void refresh(String _) => setState(() {});

    return _SheetFrame(
      title: '내 단위 추가',
      subtitle: '자주 사는 것 · 내 시급처럼 바로 감이 오는 값이면 좋아요',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _label('이름'),
          _field(_name, onChanged: refresh),
          const SizedBox(height: 8),
          _label('가격'),
          _field(_price, suffix: '원', number: true, onChanged: refresh),
          const SizedBox(height: 8),
          _label('세는 말'),
          _field(_counter, suffix: '· 1${_counter.text}, 2${_counter.text}처럼 붙어요', onChanged: refresh),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
            decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(18)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('미리보기 · ${widget.sampleName} 1회', style: noto(12, w500, color: AppColors.mint800)),
                const SizedBox(height: 4),
                Text(
                  ready
                      ? '${formatWon(widget.samplePrice)}원 = ${preview.describe(widget.samplePrice)}'
                      : '이름과 가격을 넣으면 바로 보여요',
                  style: noto(18, w700, color: AppColors.mint800),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          _darkButton(
            '단위 추가하기',
            ready
                ? () => Navigator.pop(
                    context,
                    MoneyUnit(preview.name, preview.price, preview.counter, on: true, custom: true),
                  )
                : null,
          ),
        ],
      ),
    );
  }
}

class NotifyTimeScreen extends StatefulWidget {
  const NotifyTimeScreen({super.key, required this.book});

  final AttendanceBook book;

  @override
  State<NotifyTimeScreen> createState() => _NotifyTimeScreenState();
}

class _NotifyTimeScreenState extends State<NotifyTimeScreen> {
  static const _choices = [5, 10, 30, 60, 90];
  OnboardingData get data => widget.book.data;

  late int _minutes = data.notifyBeforeMinutes;
  late bool _end = data.notifyClassEnd;
  late bool _remind = data.remindUnrecorded;
  void _save() {
    data
      ..notifyBeforeMinutes = _minutes
      ..notifyClassEnd = _end
      ..remindUnrecorded = _remind;
    widget.book.notifyChanged();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return FigmaCanvas(
      children: [
        Positioned(
          left: 24,
          top: 56,
          child: Text('수업 몇 분 전에', style: noto(26, w700, height: 34 / 26)),
        ),
        Positioned(
          left: 24,
          top: 90,
          child: Text(
            '알려줄까요?',
            style: noto(26, w700, color: AppColors.neutral600, height: 34 / 26),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 170,
          height: 360,
          child: Container(
            decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(28)),
          ),
        ),
        Positioned(
          left: 24,
          top: 316,
          width: 342,
          height: 68,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.white.withValues(alpha: 0.5),
              border: Border.all(color: AppColors.neutral200),
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
        CenteredAt(
          centerX: 195,
          top: 194.5,
          width: 180,
          child: WheelColumn(
            values: [for (final m in _choices) '$m'],
            index: max(0, _choices.indexOf(_minutes)),
            wrap: false,
            onChanged: (i) => setState(() => _minutes = _choices[i]),
          ),
        ),
        Positioned(
          left: 224,
          top: 356,
          child: Text('분 전', style: noto(13, w700, height: 16 / 13)),
        ),
        for (final (i, row) in [
          ('수업 종료 알림', '끝나고 5분 뒤 출결 확인', _end, (bool v) => setState(() => _end = v)),
          ('미기록 리마인드', '다음 날 오전', _remind, (bool v) => setState(() => _remind = v)),
        ].indexed)
          Positioned(
            left: 24,
            top: 560 + i * 61.0,
            width: 342,
            height: 61,
            child: Container(
              decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.neutral200)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(row.$1, style: noto(14, w700, height: 17 / 14)),
                        Text(
                          row.$2,
                          style: noto(11, w400, color: AppColors.neutral600, height: 13 / 11),
                        ),
                      ],
                    ),
                  ),
                  MintSwitch(value: row.$3, onChanged: row.$4),
                ],
              ),
            ),
          ),
        Positioned(
          left: 0,
          right: 0,
          top: 690,
          child: Center(
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(17)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.notifications_active_rounded, size: 16, color: AppColors.mint700),
                  const SizedBox(width: 6),
                  Text.rich(
                    TextSpan(
                      style: noto(14, w500, color: AppColors.mint800, height: 1),
                      children: [
                        const TextSpan(text: '수업 '),
                        TextSpan(
                          text: '$_minutes분 전',
                          style: noto(14, w700, color: AppColors.mint800, height: 1),
                        ),
                        const TextSpan(text: '에 알려요'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 750,
          width: 342,
          height: 60,
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(999)),
                    child: Text('취소', style: noto(18, w500, color: AppColors.neutral700)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: GestureDetector(
                  onTap: _save,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(999)),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check_rounded, size: 20, color: AppColors.white),
                        const SizedBox(width: 6),
                        Text('저장하기', style: noto(18, w700, color: AppColors.white)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class AddHolidaySheet extends StatefulWidget {
  const AddHolidaySheet({super.key, required this.data, this.firstAllowed});

  final OnboardingData data;

  final DateTime? firstAllowed;

  @override
  State<AddHolidaySheet> createState() => _AddHolidaySheetState();
}

class _AddHolidaySheetState extends State<AddHolidaySheet> {
  static const _presets = ['개교기념일', '축제', 'MT', '휴강 공지'];
  static const _weekHead = ['일', '월', '화', '수', '목', '금', '토'];

  OnboardingData get data => widget.data;
  final _name = TextEditingController();
  DateTime? _picked;
  late DateTime _month = () {
    final from = widget.firstAllowed != null && widget.firstAllowed!.isAfter(data.start)
        ? widget.firstAllowed!
        : data.start;
    return DateTime(from.year, from.month);
  }();

  DateTime get _firstMonth => DateTime(data.start.year, data.start.month);
  DateTime get _lastMonth => DateTime(data.end.year, data.end.month);

  bool _allowed(DateTime d) {
    final start = DateTime(data.start.year, data.start.month, data.start.day);
    if (d.isBefore(start) || d.isAfter(data.end)) return false;
    if (widget.firstAllowed != null && d.isBefore(widget.firstAllowed!)) return false;
    return !data.isHoliday(d);
  }

  Widget _calendar() {
    final first = DateTime(_month.year, _month.month);
    final lead = first.weekday % 7;
    final days = DateTime(_month.year, _month.month + 1, 0).day;
    final canPrev = first.isAfter(_firstMonth);
    final canNext = first.isBefore(_lastMonth);
    Widget arrow(IconData icon, bool on, int delta) => GestureDetector(
      onTap: on ? () => setState(() => _month = DateTime(_month.year, _month.month + delta)) : null,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 22, color: on ? AppColors.ink : AppColors.neutral300),
      ),
    );

    Widget cell(int i) {
      final n = i - lead + 1;
      if (n < 1 || n > days) return const SizedBox(height: 40);
      final day = DateTime(_month.year, _month.month, n);
      final holiday = data.isHoliday(day);
      final ok = _allowed(day);
      final picked = _picked != null && OnboardingData.sameDay(_picked!, day);
      final hasClass = data.subjectsOn(day).isNotEmpty;
      return GestureDetector(
        onTap: ok ? () => setState(() => _picked = day) : null,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 40,
          child: Center(
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: picked ? AppColors.ink : (holiday ? AppColors.red50 : null),
                shape: BoxShape.circle,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$n',
                    style: noto(
                      14,
                      picked ? w700 : w500,
                      height: 1,
                      color: picked
                          ? AppColors.white
                          : holiday
                          ? AppColors.red600
                          : ok
                          ? AppColors.ink
                          : AppColors.neutral300,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: 4,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hasClass && ok ? (picked ? AppColors.mint500 : AppColors.mint600) : Colors.transparent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Text('${_month.year}년 ${_month.month}월', style: noto(16, w700)),
            const Spacer(),
            arrow(Icons.chevron_left_rounded, canPrev, -1),
            arrow(Icons.chevron_right_rounded, canNext, 1),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            for (final w in _weekHead)
              Expanded(
                child: Center(
                  child: Text(w, style: noto(11, w500, color: AppColors.neutral500)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 4),
        for (var row = 0; row * 7 < lead + days; row++)
          Row(children: [for (var c = 0; c < 7; c++) Expanded(child: cell(row * 7 + c))]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = _name.text.trim();
    final ready = _picked != null && name.isNotEmpty;
    final lost = _picked == null ? const <Subject>[] : data.subjectsOn(_picked!);
    final before = data.pricePerPeriod().round();
    final after = _picked == null ? before : data.pricePerPeriod(alsoOff: _picked).round();

    final String headline;
    if (_picked == null) {
      headline = '날짜를 고르면 바로 보여요';
    } else if (lost.isEmpty) {
      headline = '이 날은 원래 수업이 없어요 · 가격 그대로';
    } else {
      headline = '${lost.map((s) => s.name).join(' · ')} 1회${lost.length > 1 ? '씩' : ''} 빠져요';
    }

    return SingleChildScrollView(
      child: _SheetFrame(
        title: '휴일 추가',
        subtitle: '개교기념일 · 축제처럼 학교 일정으로 쉬는 날을 넣어요',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _calendar(),
            const SizedBox(height: 10),
            _label('이름'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final p in _presets) _Chip(label: p, on: name == p, onTap: () => setState(() => _name.text = p)),
              ],
            ),
            const SizedBox(height: 8),
            _field(_name, onChanged: (_) => setState(() {})),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
              decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _picked == null
                        ? '미리보기'
                        : '미리보기 · ${_picked!.month}월 ${_picked!.day}일 (${weekdayKo[_picked!.weekday]})',
                    style: noto(12, w500, color: AppColors.mint800),
                  ),
                  const SizedBox(height: 4),
                  Text(headline, style: noto(15, w700, color: AppColors.mint800)),
                  if (after != before) ...[
                    const SizedBox(height: 2),
                    Text(
                      '1교시 ${formatWon(before)} → ${formatWon(after)}원',
                      style: noto(13, w500, color: AppColors.mint800),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            _darkButton('휴일 추가하기', ready ? () => Navigator.pop(context, (date: _picked!, name: name)) : null),
          ],
        ),
      ),
    );
  }
}
