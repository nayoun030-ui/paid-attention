import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/attendance.dart';
import '../model/group.dart';
import '../model/onboarding_data.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/group_widgets.dart';
import 's31_group_join.dart';
import 's37_fine_receipt.dart';

Future<void> openGroup(BuildContext context, AttendanceBook book) {
  final g = groupsOf(book).current;
  return Navigator.push(context, slideRoute(g == null ? GroupStartScreen(book: book) : GroupHomeScreen(book: book)));
}

bool meAttendedToday(AttendanceBook book) => book
    .sessionsOn(book.today)
    .any((s) => book.statusOf(s) == AttendStatus.attended || book.statusOf(s) == AttendStatus.late);

int groupAttendedCount(AttendanceBook book, Group g) =>
    g.members.where((m) => m.isMe ? meAttendedToday(book) : m.attendedToday).length;

void openGroupHome(BuildContext context, AttendanceBook book) {
  Navigator.of(context).pushAndRemoveUntil(slideRoute(GroupHomeScreen(book: book)), (r) => r.isFirst);
}

class GroupHomeScreen extends StatefulWidget {
  const GroupHomeScreen({super.key, required this.book, this.tab = 0});
  final AttendanceBook book;
  final int tab;

  @override
  State<GroupHomeScreen> createState() => _GroupHomeScreenState();
}

class _GroupHomeScreenState extends State<GroupHomeScreen> {
  late int _tab = widget.tab;
  AttendanceBook get book => widget.book;
  Group get g => groupsOf(book).current!;

  bool get _meAttended => meAttendedToday(book);
  int get _attendedCount => groupAttendedCount(book, g);

  String get _clock {
    final n = book.now();
    return '${n.hour.toString().padLeft(2, '0')}:${n.minute.toString().padLeft(2, '0')}';
  }

  void _openMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => Container(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 28),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: AppColors.neutral200, borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 16),
            Text('친구 초대', style: noto(22, w700)),
            const SizedBox(height: 4),
            Text('코드를 보내면 최대 ${Group.maxMembers}명까지 들어올 수 있어요', style: noto(13, w400, color: AppColors.neutral600)),
            const SizedBox(height: 16),
            Row(
              children: [
                Text(g.code, style: pixel(30, letterSpacing: 4)),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: g.code)).catchError((_) {});
                    Navigator.pop(c);
                    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('초대 코드 ${g.code} 복사했어요')));
                  },
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(20)),
                    child: Text('복사', style: noto(14, w700)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            InfoRow('벌금 규칙', g.fineRule),
            InfoRow('캠퍼스', book.data.campusName ?? '아직 등록 안 함'),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () async {
                await groupsOf(book).leave();
                if (!c.mounted) return;
                Navigator.pop(c);
                if (mounted) Navigator.pop(context);
              },
              child: Container(
                height: 52,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.red50, borderRadius: BorderRadius.circular(26)),
                child: Text('그룹 나가기', style: noto(15, w700, color: AppColors.red600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final line2 = switch (_tab) {
      0 => '오늘 ${g.members.length}명 중 $_attendedCount명 출석',
      1 => '이번 주 케이크',
      _ => '이번 학기 ${formatWon(g.piggyTotal)}원',
    };
    return FigmaCanvas(
      children: [
        Positioned(
          left: 0,
          top: 250,
          width: 390,
          bottom: 0,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 40),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: KeyedSubtree(
                key: ValueKey(_tab),
                child: switch (_tab) {
                  0 => _mates(),
                  1 => _league(),
                  _ => _piggy(),
                },
              ),
            ),
          ),
        ),
        Positioned(left: 0, top: 0, width: 390, height: 250, child: const ColoredBox(color: AppColors.neutral50)),
        Positioned(
          left: 20,
          top: 48,
          child: CircleIconButton(icon: Icons.arrow_back_rounded, onTap: () => Navigator.pop(context)),
        ),
        Positioned(
          left: 330,
          top: 48,
          child: CircleIconButton(icon: Icons.person_add_alt_1_rounded, onTap: _openMenu),
        ),
        Positioned(
          left: 24,
          top: 104,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(g.name, style: noto(26, w700, height: 31 / 26)),
              Text(
                line2,
                style: noto(26, w700, color: AppColors.neutral600, height: 31 / 26),
              ),
            ],
          ),
        ),
        Positioned(
          left: 20,
          top: 196,
          child: GroupTabs(selected: _tab, onSelect: (i) => setState(() => _tab = i)),
        ),
      ],
    );
  }

  Widget _mates() {
    final muted = AppColors.neutral600;
    final left = g.members.length - _attendedCount;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(24)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${g.streakDays}일 연속 같이 출석', style: noto(17, w700, height: 20 / 17)),
                      const SizedBox(height: 2),
                      Text(
                        left == 0 ? '오늘도 전원 출석 · ${g.streakDays + 1}일째!' : '남은 $left명이 출석하면 ${g.streakDays + 1}일째',
                        style: noto(12, w400, color: muted, height: 14 / 12),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Opacity(opacity: left == 0 ? 1 : 0.3, child: svg('flame', width: 16, height: 23)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (var i = 0; i < g.streakPins.length; i++) ...[
                    _streakDot(done: true, pin: g.streakPins[i]),
                    const SizedBox(width: 8),
                  ],
                  _streakDot(done: left == 0, pin: false, label: '${book.today.day}'),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '📍 = 그날 전원 위치 인증',
                style: noto(11, w400, color: muted, height: 13 / 11),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 4),
          decoration: whiteCard(24),
          child: Column(
            children: [
              Row(
                children: [
                  Text('오늘의 메이트', style: noto(14, w700, height: 17 / 14)),
                  const Spacer(),
                  Text(
                    '$_clock 기준',
                    style: noto(12, w400, color: muted, height: 15 / 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final (i, m) in g.members.indexed) _mateRow(m, divider: i > 0),
            ],
          ),
        ),
      ],
    );
  }

  Widget _streakDot({required bool done, required bool pin, String? label}) => Column(
    children: [
      Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: done ? AppColors.mint500 : AppColors.white,
          shape: BoxShape.circle,
          border: done ? null : Border.all(color: AppColors.mint500, width: 1.5),
        ),
        child: done
            ? const Icon(Icons.check_rounded, size: 18, color: AppColors.ink)
            : Text(label ?? '', style: noto(14, w500, height: 1)),
      ),
      const SizedBox(height: 3),
      SizedBox(height: 12, child: Text(pin ? '📍' : '', style: noto(10, w400, height: 1.2))),
    ],
  );

  Widget _mateRow(GroupMember m, {required bool divider}) {
    final muted = AppColors.neutral600;
    final attended = m.isMe ? _meAttended : m.attendedToday;
    final status = m.isMe ? (_meAttended ? MateStatus.verified : MateStatus.waiting) : m.status;
    final line = m.isMe ? (_meAttended ? '오늘 출석 · 위치 인증' : m.statusLine) : m.statusLine;
    final Widget trailing = switch (status) {
      MateStatus.verified => const SmallTag('✓ 📍 인증'),
      MateStatus.unverified => const SmallTag('✓ 미인증', outline: AppColors.mint500),
      MateStatus.locationOff => const SmallTag(
        '📍 위치 꺼짐',
        color: AppColors.neutral200,
        textColor: AppColors.neutral600,
      ),
      MateStatus.waiting => Text(
        '13:00',
        style: noto(13, w500, color: muted, height: 16 / 13),
      ),
    };
    return Container(
      height: 65,
      decoration: divider
          ? const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.neutral200)),
            )
          : null,
      child: Row(
        children: [
          Avatar(m.initial, filled: attended),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(m.isMe ? '나' : m.name, style: noto(15, w700, height: 18 / 15)),
                const SizedBox(height: 2),
                Text(
                  line,
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
              ],
            ),
          ),
          trailing,
        ],
      ),
    );
  }

  Widget _league() {
    final ranking = g.ranking;
    final muted = AppColors.neutral600;
    const candleX = [95.0, 150.0, 205.0, 260.0];
    return Column(
      children: [
        SizedBox(
          width: 350,
          height: 300,
          child: Stack(
            children: [
              svg('group_cake', width: 350, height: 300)
                  .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                  .fadeIn(duration: 250.ms)
                  .moveY(begin: 10, end: 0, curve: Curves.easeOut),
              for (var i = 0; i < ranking.length && i < 4; i++)
                Positioned(
                  left: candleX[i] - 30,
                  top: 226,
                  width: 60,
                  child: Column(
                    children: [
                      Text('${(ranking[i].weekRate * 100).round()}%', style: inter(13, w500).copyWith(height: 16 / 13)),
                      Text(
                        ranking[i].name,
                        style: noto(11, w400, color: muted, height: 13 / 11),
                      ),
                    ],
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 288,
                child: Center(
                  child: Text(
                    '지금 결석 중인 사람 초에만 불이 켜져요',
                    style: noto(11, w400, color: AppColors.red600, height: 13 / 11),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 8),
          decoration: whiteCard(24),
          child: Column(
            children: [
              for (final (i, m) in ranking.indexed)
                Container(
                  height: 40,
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(
                          border: Border(top: BorderSide(color: AppColors.neutral200)),
                        ),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        child: Text('${i + 1}', style: inter(14, w500, color: AppColors.neutral500)),
                      ),
                      Expanded(
                        child: Text(m.displayName, style: noto(14, w700, height: 17 / 14)),
                      ),
                      for (final t in [m.rankTag, if (m.isMe) m.extraTag])
                        if (t != null)
                          Padding(
                            padding: const EdgeInsets.only(right: 12),
                            child: Container(
                              height: 19,
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: m.rankTagAlert ? AppColors.red50 : AppColors.neutral100,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Text(
                                t,
                                style: noto(
                                  11,
                                  w500,
                                  color: m.rankTagAlert ? AppColors.red600 : AppColors.neutral600,
                                  height: 1,
                                ),
                              ),
                            ),
                          ),
                      SizedBox(
                        width: 40,
                        child: Text(
                          '${(m.weekRate * 100).round()}%',
                          textAlign: TextAlign.right,
                          style: inter(14, w500),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GestureDetector(
          onTap: () {
            final text = [
              '${g.name} 이번 주 본전 리그',
              for (final (i, m) in ranking.indexed) '${i + 1}. ${m.name} ${(m.weekRate * 100).round()}%',
            ].join('\n');
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('순위 카드를 복사했어요 · 단톡방에 붙여넣어 보세요')));
            Clipboard.setData(ClipboardData(text: text)).catchError((_) {});
          },
          child: Container(
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(28)),
            child: Text('순위 카드 공유', style: noto(16, w700, height: 19 / 16)),
          ),
        ),
      ],
    );
  }

  Future<void> _settle() async {
    final settled = g.createdByMe && await confirmSettle(context, g);
    if (!mounted || (g.createdByMe && !settled)) return;
    Navigator.push(context, slideRoute(FineReceiptScreen(group: g, settled: settled)));
  }

  Widget _piggy() {
    final muted = AppColors.neutral600;
    final total = g.piggyTotal;
    final left = (g.piggyGoal - total).clamp(0, g.piggyGoal);
    const layerColors = [Color(0xFFFFD51A), Color(0xFFB8E0DC), Color(0xFF84D9D1), AppColors.white];
    final layers = [...g.members]..sort((a, b) => a.fine.compareTo(b.fine));
    const plateTop = 266.0, fullH = 116.0;
    var y = plateTop;
    var labelY = plateTop;
    final layerWidgets = <Widget>[];
    for (final (i, m) in layers.indexed) {
      final h = fullH * m.fine / g.piggyGoal;
      y -= h;
      final top = y;
      labelY = (top + h / 2 - 7).clamp(0, labelY - 14);
      final labelTop = labelY;
      layerWidgets
        ..add(
          Positioned(
            left: 28,
            top: top,
            width: 176,
            height: h,
            child: ColoredBox(color: layerColors[i % layerColors.length])
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .scaleY(begin: 0, end: 1, delay: (120 * i).ms, duration: 300.ms, alignment: Alignment.bottomCenter),
          ),
        )
        ..add(
          Positioned(
            left: 224,
            top: labelTop,
            child: Text(
              '${m.isMe ? '나' : m.name} ${formatWon(m.fine)}${m.waivers > 0 ? ' · 면제 ${m.waivers}' : ''}',
              style: noto(11, w500, height: 13 / 11),
            ),
          ),
        );
    }
    final goalY = plateTop - fullH;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 350,
          height: 334,
          decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(26)),
          child: Stack(
            children: [
              Positioned(
                left: 20,
                top: 18,
                child: Text(
                  '이번 학기 저금통',
                  style: noto(12, w400, color: AppColors.neutral700, height: 14 / 12),
                ),
              ),
              Positioned(
                left: 20,
                top: 32,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(formatWon(total), style: pixel(42)),
                    const SizedBox(width: 4),
                    Text('원', style: noto(16, w700)),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                top: 92,
                width: 310,
                height: 8,
                child: Container(
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(4)),
                  child: FractionallySizedBox(
                    widthFactor: (total / g.piggyGoal).clamp(0, 1),
                    child: Container(
                      decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 20,
                top: 106,
                child: Text('${g.piggyGoalName}까지 ${formatWon(left)}원 남았어요', style: noto(12, w500, height: 14 / 12)),
              ),
              Positioned(
                right: 20,
                top: 106,
                child: Text(
                  '${formatWon(g.piggyGoal)}원',
                  style: noto(12, w400, color: AppColors.neutral700, height: 14 / 12),
                ),
              ),
              Positioned(
                left: 28,
                top: goalY,
                width: 176,
                height: 1.5,
                child: const ColoredBox(color: Color(0x8000514C)),
              ),
              Positioned(
                left: 28,
                top: goalY + 6,
                child: Text(
                  '여기까지 차면 완성',
                  style: noto(11, w400, color: AppColors.mint800, height: 13 / 11),
                ),
              ),
              Positioned(
                left: 224,
                top: goalY - 6,
                child: Text(
                  '목표 ${formatWon(g.piggyGoal)}원 · ${g.piggyGoalName}',
                  style: noto(11, w700, height: 13 / 11),
                ),
              ),
              ...layerWidgets,
              Positioned(
                left: 20,
                top: plateTop,
                width: 192,
                height: 10,
                child: Container(
                  decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(5)),
                ),
              ),
              Positioned(
                left: 20,
                top: 290,
                child: Row(
                  children: [
                    Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(14)),
                      child: Text('결석 · 지각 +${formatWon(total + 1000)}', style: noto(12, w500, height: 1)),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 26,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: AppColors.mint600, borderRadius: BorderRadius.circular(14)),
                      child: Text('인증 면제 −1,000', style: noto(12, w500, height: 1)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
          decoration: whiteCard(24),
          child: Column(
            children: [
              Row(
                children: [
                  Text('멤버별', style: noto(14, w700, height: 17 / 14)),
                  const Spacer(),
                  Text(
                    '면제권',
                    style: noto(12, w400, color: muted, height: 14 / 12),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              for (final m in [...g.members]..sort((a, b) => b.fine.compareTo(a.fine)))
                SizedBox(
                  height: 28,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 44,
                        child: Text(m.isMe ? '나' : m.name, style: noto(13, m.isMe ? w700 : w500, height: 16 / 13)),
                      ),
                      Expanded(
                        child: Container(
                          height: 8,
                          alignment: Alignment.centerLeft,
                          decoration: BoxDecoration(
                            color: AppColors.neutral100,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: FractionallySizedBox(
                            widthFactor: m.fine / 7000,
                            child: Container(
                              decoration: BoxDecoration(
                                color: const Color(0xFF3FC7BC),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 54,
                        child: Text(
                          formatWon(m.fine),
                          textAlign: TextAlign.right,
                          style: noto(13, w500, height: 16 / 13),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Icon(Icons.confirmation_number_outlined, size: 14, color: AppColors.neutral600),
                      const SizedBox(width: 3),
                      SizedBox(
                        width: 10,
                        child: Text(
                          '${m.waivers}',
                          style: noto(12, m.isMe ? w700 : w400, color: m.isMe ? AppColors.ink : muted, height: 14 / 12),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
          decoration: whiteCard(24),
          child: Column(
            children: [
              Row(
                children: [
                  Text(g.weekLabel, style: noto(14, w700, height: 17 / 14)),
                  const Spacer(),
                  Text(
                    '+${formatWon(g.weekTotal)}원',
                    style: noto(13, w400, color: muted, height: 16 / 13),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              for (final (i, l) in g.weekLogs.indexed)
                Container(
                  height: 35,
                  decoration: i == 0
                      ? null
                      : const BoxDecoration(
                          border: Border(top: BorderSide(color: AppColors.neutral200)),
                        ),
                  child: Row(
                    children: [
                      Text(
                        l.label,
                        style: noto(13, w400, color: l.mine ? muted : AppColors.ink, height: 16 / 13),
                      ),
                      const Spacer(),
                      if (l.waived) ...[
                        const Icon(Icons.confirmation_number_outlined, size: 14, color: AppColors.neutral600),
                        const SizedBox(width: 4),
                        Text(
                          '면제',
                          style: noto(13, w500, color: muted, height: 16 / 13),
                        ),
                      ] else
                        Text('+${formatWon(l.amount)}원', style: noto(13, w500, height: 16 / 13)),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text.rich(
            TextSpan(
              style: noto(12, w400, color: muted, height: 14 / 12),
              children: [
                TextSpan(text: g.createdByMe ? '12/14 종강일에 결산 · 그룹장은 ' : '12/14 종강일에 ${g.ownerName}(그룹장)이 결산 · '),
                TextSpan(
                  text: g.createdByMe ? '지금 결산하기' : '영수증 미리보기',
                  style: noto(12, w500, height: 14 / 12, decoration: TextDecoration.underline),
                  recognizer: TapGestureRecognizer()..onTap = _settle,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
