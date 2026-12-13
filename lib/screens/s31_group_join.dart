import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/attendance.dart';
import '../model/group.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/group_widgets.dart';
import 's36_campus.dart';

class GroupStartScreen extends StatefulWidget {
  const GroupStartScreen({super.key, required this.book});
  final AttendanceBook book;

  @override
  State<GroupStartScreen> createState() => _GroupStartScreenState();
}

class _GroupStartScreenState extends State<GroupStartScreen> {
  int? _pick;

  Future<void> _go() async {
    final repo = groupsOf(widget.book);
    if (_pick == 0) {
      final g = await repo.create('성결 3총사', myName: DemoGroupRepository.myName);
      if (!mounted) return;
      Navigator.push(context, slideRoute(GroupCreatedScreen(book: widget.book, group: g)));
    } else {
      Navigator.push(context, slideRoute(GroupJoinScreen(book: widget.book)));
    }
  }

  Widget _card(int i, double left, IconData icon, String l1, String l2, String caption) {
    final on = _pick == i;
    return Positioned(
      left: left,
      top: 160,
      width: 170,
      height: 166,
      child: GestureDetector(
        onTap: () => setState(() => _pick = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.all(18),
          decoration: whiteCard(24)
              .copyWith(border: Border.all(color: on ? AppColors.mint500 : Colors.transparent, width: 2)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: i == 0 ? AppColors.ink : AppColors.neutral100, shape: BoxShape.circle),
                child: Icon(icon, size: 18, color: i == 0 ? AppColors.white : AppColors.ink),
              ),
              const Spacer(),
              Text('$l1\n$l2', style: noto(17, w700, height: 22 / 17)),
              const SizedBox(height: 6),
              Text(
                caption,
                style: noto(12, w400, color: AppColors.neutral600, height: 14 / 12),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    return FigmaCanvas(
      children: [
        Positioned(
          right: 20,
          top: 12,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: const Padding(padding: EdgeInsets.all(8), child: Icon(Icons.close_rounded, size: 22)),
          ),
        ),
        const GroupTitle('친구랑 같이', '감시해 볼까요?'),
        _card(0, 20, Icons.add_rounded, '그룹', '만들기', '초대 코드가 생겨요'),
        _card(1, 200, Icons.keyboard_rounded, '코드로', '참여하기', '친구한테 받은 코드'),
        Positioned(
          left: 20,
          top: 336,
          width: 350,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '그룹에서 하는 것',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
                const SizedBox(height: 16),
                for (final (i, r) in const [
                  ('오늘의 메이트', '누가 출석했는지'),
                  ('본전 리그', '주간 회수율 순위'),
                  ('벌금 저금통', '결석하면 벌금'),
                ].indexed)
                  Container(
                    height: i == 0 ? 29 : 42,
                    alignment: Alignment.center,
                    decoration: i == 0
                        ? null
                        : const BoxDecoration(
                            border: Border(top: BorderSide(color: AppColors.neutral200)),
                          ),
                    child: Row(
                      children: [
                        Text(r.$1, style: noto(14, w700, height: 17 / 14)),
                        const Spacer(),
                        Text(
                          r.$2,
                          style: noto(12, w400, color: muted, height: 14 / 12),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 26,
          right: 24,
          top: 543,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              '📍 그룹은 위치 인증이 필요해요 · 참여할 때 "항상 허용"을 받아요',
              maxLines: 1,
              softWrap: false,
              style: noto(12, w400, color: muted, height: 16 / 12),
            ),
          ),
        ),
        BottomPillButton(
          top: 760,
          label: switch (_pick) {
            0 => '그룹 만들기',
            1 => '코드로 참여하기',
            _ => '하나 골라 주세요',
          },
          enabled: _pick != null,
          onTap: _go,
        ),
      ],
    );
  }
}

Widget _codeBoxes(String code, {required bool outlined, double gap = 6}) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    for (var i = 0; i < 6; i++) ...[
      if (i > 0) SizedBox(width: gap),
      Container(
        width: 38,
        height: 50,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outlined ? AppColors.white : AppColors.neutral100,
          borderRadius: BorderRadius.circular(11),
          border: outlined ? Border.all(color: AppColors.mint500, width: 1.5) : null,
        ),
        child: Text(i < code.length ? code[i] : '', style: pixel(24)),
      ),
    ],
  ],
);

class GroupCreatedScreen extends StatefulWidget {
  const GroupCreatedScreen({super.key, required this.book, required this.group});
  final AttendanceBook book;
  final Group group;

  @override
  State<GroupCreatedScreen> createState() => _GroupCreatedScreenState();
}

class _GroupCreatedScreenState extends State<GroupCreatedScreen> {
  late Group g = widget.group;

  void _copy() {
    Clipboard.setData(ClipboardData(text: g.code)).catchError((_) {});
    showCenterToast(context, '초대 코드 ${g.code} 복사했어요');
  }

  Future<void> _invite() async {
    _copy();
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() => g = groupsOf(widget.book).friendsJoined());
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('민지 · 현우 · 수빈이 들어왔어요')));
  }

  void _next() => Navigator.push(context, slideRoute(GroupAgreeScreen(book: widget.book, group: g)));

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final full = g.members.length > 1;
    return FigmaCanvas(
      children: [
        const GroupTitle('그룹이 생겼어요', '친구를 불러 주세요'),
        Positioned(
          left: 20,
          top: 160,
          width: 350,
          height: 201,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 0),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '그룹 이름',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
                const SizedBox(height: 6),
                Container(
                  height: 33,
                  width: 314,
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.mint500)),
                  ),
                  child: Text(g.name, style: noto(19, w700, height: 23 / 19)),
                ),
                const SizedBox(height: 18),
                Text(
                  '초대 코드',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    _codeBoxes(g.code, outlined: false),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _copy,
                      child: Container(
                        width: 50,
                        height: 50,
                        decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(14)),
                        child: const Icon(Icons.copy_rounded, size: 19, color: AppColors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '48시간 동안 쓸 수 있어요',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 371,
          width: 350,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text('멤버', style: noto(14, w700, height: 17 / 14)),
                    const Spacer(),
                    Text(
                      '${g.members.length} / ${Group.maxMembers}명',
                      style: noto(13, w400, color: muted, height: 16 / 13),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (var i = 0; i < Group.maxMembers; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      if (i < g.members.length)
                        Avatar(g.members[i].initial, size: 44)
                      else
                        Container(
                          width: 44,
                          height: 44,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.neutral300, width: 1.5),
                          ),
                          child: Text('+', style: noto(15, w700, color: AppColors.neutral500, height: 1)),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                InfoRow('벌금 규칙', '${g.fineRule}  ›'),
              ],
            ),
          ),
        ),
        BottomPillButton(top: 732, label: full ? '다음 · 공유 항목 확인' : '초대 메시지 보내기', onTap: full ? _next : _invite),
        Positioned(
          left: 0,
          right: 0,
          top: 808,
          child: Center(
            child: GestureDetector(
              onTap: _next,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  full ? '' : '나중에 초대할게요',
                  style: noto(13, w500, color: muted, height: 16 / 13),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class GroupJoinScreen extends StatefulWidget {
  const GroupJoinScreen({super.key, required this.book});
  final AttendanceBook book;

  @override
  State<GroupJoinScreen> createState() => _GroupJoinScreenState();
}

class _GroupJoinScreenState extends State<GroupJoinScreen> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  Group? _preview;
  bool _notFound = false;

  Future<void> _changed(String v) async {
    final code = v.toUpperCase();
    if (code.length < 6) {
      setState(() {
        _preview = null;
        _notFound = false;
      });
      return;
    }
    final g = await groupsOf(widget.book).preview(code);
    if (!mounted) return;
    setState(() {
      _preview = g;
      _notFound = g == null;
    });
  }

  @override
  void dispose() {
    _input.dispose();
    _focus.dispose();
    super.dispose();
  }

  Future<void> _join() async {
    final g = await groupsOf(widget.book).join(_preview!.code, myName: DemoGroupRepository.myName);
    if (!mounted) return;
    Navigator.push(context, slideRoute(GroupAgreeScreen(book: widget.book, group: g)));
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final code = _input.text.toUpperCase();
    final p = _preview;
    return FigmaCanvas(
      children: [
        Positioned(
          left: 4,
          top: 12,
          child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded)),
        ),
        const GroupTitle('받은 코드를', '입력해 주세요'),
        Positioned(
          left: 20,
          top: 160,
          width: 350,
          height: 110,
          child: GestureDetector(
            onTap: () => _focus.requestFocus(),
            child: Container(
              decoration: whiteCard(24),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: TextField(
                      controller: _input,
                      focusNode: _focus,
                      autofocus: !captureMode,
                      showCursor: false,
                      enableInteractiveSelection: false,
                      cursorColor: Colors.transparent,
                      style: const TextStyle(color: Colors.transparent, fontSize: 1),
                      decoration: const InputDecoration.collapsed(hintText: ''),
                      textCapitalization: TextCapitalization.characters,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                        LengthLimitingTextInputFormatter(6),
                      ],
                      onChanged: _changed,
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 18,
                    child: Center(child: IgnorePointer(child: _codeBoxes(code, outlined: true))),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 78,
                    child: Center(
                      child: Text(
                        _notFound ? '없는 코드예요 · 시연 코드는 K7Q2PA' : '영문 · 숫자 6자리',
                        style: noto(12, w400, color: _notFound ? AppColors.red600 : muted, height: 14 / 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (p != null) ...[
          Positioned(
            left: 20,
            top: 280,
            width: 350,
            child: Container(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
              decoration: whiteCard(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.mint100, borderRadius: BorderRadius.circular(16)),
                        child: Text(p.name.substring(0, 1), style: noto(22, w700, height: 1)),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: noto(18, w700, height: 22 / 18)),
                          const SizedBox(height: 2),
                          Text(
                            '${p.ownerName}가 만든 그룹',
                            style: noto(12, w400, color: muted, height: 14 / 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      for (final m in p.members) ...[
                        Avatar(m.initial, size: 36, fontSize: 12),
                        const SizedBox(width: 8),
                      ],
                      const Avatar('나', size: 36, fontSize: 12, filled: false),
                      const Spacer(),
                      Text(
                        '${p.members.length + 1}번째 멤버',
                        style: noto(12, w400, color: muted, height: 14 / 12),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  InfoRow('벌금 규칙', p.fineRule),
                  const InfoRow('공유되는 것', '회수율 · 출석 · 수업 시각'),
                ],
              ),
            ),
          ),
          Positioned(
            left: 20,
            top: 538,
            child: Text(
              '다음 화면에서 공유 항목과 위치 권한을 확인해요',
              style: noto(12, w400, color: muted, height: 14 / 12),
            ),
          ),
        ],
        BottomPillButton(top: 760, label: '참여하기', enabled: p != null, onTap: _join),
      ],
    );
  }
}

class GroupAgreeScreen extends StatefulWidget {
  const GroupAgreeScreen({super.key, required this.book, required this.group});
  final AttendanceBook book;
  final Group group;

  @override
  State<GroupAgreeScreen> createState() => _GroupAgreeScreenState();
}

class _GroupAgreeScreenState extends State<GroupAgreeScreen> {
  bool _shareTimes = true;
  bool _checked = false;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final rate = (widget.book.recoveryRate() * 100).round();
    Widget row(bool on, String title, String? right, {String? caption, Widget? trailing, bool divider = true}) =>
        Container(
          height: caption == null ? 45 : 54,
          decoration: divider
              ? const BoxDecoration(
                  border: Border(top: BorderSide(color: AppColors.neutral200)),
                )
              : null,
          child: Row(
            children: [
              checkDot(on: on),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: noto(13, on ? w500 : w400, color: on ? AppColors.ink : muted, height: 16 / 13),
                    ),
                    if (caption != null)
                      Text(
                        caption,
                        style: noto(11, w400, color: muted, height: 13 / 11),
                      ),
                  ],
                ),
              ),
              ?trailing,
              if (right != null)
                Text(
                  right,
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
            ],
          ),
        );
    Widget card(String title, List<Widget> rows) => Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 4),
      decoration: whiteCard(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: noto(14, w700, height: 17 / 14)),
          const SizedBox(height: 4),
          ...rows,
        ],
      ),
    );

    return FigmaCanvas(
      children: [
        const GroupTitle('친구에게는', '이만큼만 보여요'),
        Positioned(
          left: 20,
          top: 158,
          width: 350,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '친구 눈에 보이는 나',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Avatar('나'),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(DemoGroupRepository.myName, style: noto(15, w700, height: 18 / 15)),
                        const SizedBox(height: 2),
                        Text(
                          _shareTimes ? '회수율 $rate% · 다음 수업 13:00' : '회수율 $rate%',
                          style: noto(12, w400, color: muted, height: 14 / 12),
                        ),
                      ],
                    ),
                    const Spacer(),
                    const SmallTag('📍 인증'),
                  ],
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 262,
          width: 350,
          child: card('보이는 것', [
            row(true, '본전 회수율 %', '리그 순위', divider: false),
            row(true, '출석 · 결석 · 지각 횟수', '벌금 계산'),
            row(true, '오늘 출석 · 위치 인증 여부', '메이트'),
            row(
              _shareTimes,
              '수업 요일 · 시각',
              null,
              caption: '과목명 없이 시각만 · 설정에서 끌 수 있어요',
              trailing: MintSwitch(value: _shareTimes, onChanged: (v) => setState(() => _shareTimes = v)),
            ),
          ]),
        ),
        Positioned(
          left: 20,
          top: 509,
          width: 350,
          child: card('안 보이는 것', [
            row(false, '등록금 · 장학금 · 증발 금액', null, divider: false),
            row(false, '과목명', null),
            row(false, '내 위치 좌표 · 캠퍼스까지 거리', null),
          ]),
        ),
        Positioned(
          left: 24,
          top: 704,
          child: GestureDetector(
            onTap: () => setState(() => _checked = !_checked),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 140),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: _checked ? AppColors.mint500 : AppColors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: _checked ? null : Border.all(color: AppColors.neutral300, width: 1.5),
                    ),
                    child: _checked ? const Icon(Icons.check_rounded, size: 15, color: AppColors.ink) : null,
                  ),
                  const SizedBox(width: 8),
                  Text('위 내용을 확인했어요', style: noto(13, w500, height: 16 / 13)),
                ],
              ),
            ),
          ),
        ),
        BottomPillButton(
          top: 764,
          label: '동의하고 계속',
          enabled: _checked,
          onTap: () => Navigator.push(context, slideRoute(LocationPermissionScreen(book: widget.book))),
        ),
      ],
    );
  }
}

class LocationPermissionScreen extends StatelessWidget {
  const LocationPermissionScreen({super.key, required this.book});
  final AttendanceBook book;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final faint = noto(34, w500, color: AppColors.neutral200, height: 41 / 34);
    return FigmaCanvas(
      children: [
        Positioned(
          left: 14,
          top: 48,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 18),
                  const SizedBox(width: 14),
                  Text('친구 그룹 참여', style: noto(16, w700, height: 19 / 16)),
                ],
              ),
            ),
          ),
        ),
        const GroupTitle('위치 권한이', '필요해요', top: 104),
        Positioned(
          left: -500,
          top: 30,
          child: Container(
            width: 600,
            height: 600,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.neutral200, width: 1.5),
            ),
          ),
        ),
        Positioned(left: 89, top: 215, child: Text('01 ✓', style: faint)),
        Positioned(
          left: 96,
          top: 326,
          child: Container(
            width: 9,
            height: 9,
            decoration: const BoxDecoration(color: AppColors.ink, shape: BoxShape.circle),
          ),
        ),
        Positioned(
          left: 122,
          top: 283,
          child: Text('02', style: noto(64, w500, height: 77 / 64)),
        ),
        Positioned(left: 124, top: 403, child: Text('03', style: faint)),
        Positioned(
          left: 213,
          top: 299,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('위치 항상 허용', style: noto(16, w700, height: 19 / 16)),
              const SizedBox(height: 4),
              Text(
                '출석 버튼과 알림 버튼 출석을\n위치로 인증하려면 필요해요',
                style: noto(12, w400, color: muted, height: 18 / 12),
              ),
            ],
          ),
        ),
        Positioned(
          left: 24,
          top: 476,
          width: 342,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: whiteCard(22),
            child: Column(
              children: [
                for (final (i, (icon, title, sub)) in const [
                  (Icons.touch_app_rounded, '출석할 때만 1번 확인해요', '상시 추적은 하지 않아요'),
                  (Icons.visibility_off_rounded, '친구에게는 인증 여부만 보여요', '위치 좌표 · 거리는 공유 안 해요'),
                  (Icons.settings_rounded, '설정 → 위치 → "항상 허용"', '아래 버튼을 누르면 바로 열려요'),
                ].indexed) ...[
                  if (i > 0) const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: const BoxDecoration(color: AppColors.mint100, shape: BoxShape.circle),
                        child: Icon(icon, size: 17, color: AppColors.mint700),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: noto(13, w700, height: 17 / 13)),
                            Text(
                              sub,
                              style: noto(11, w400, color: muted, height: 15 / 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          top: 682,
          child: Center(
            child: Text(
              '허용하지 않으면 친구 그룹만 못 써요 · 개인 기능은 그대로',
              style: noto(11, w400, color: muted, height: 13 / 11),
            ),
          ),
        ),
        BottomPillButton(
          top: 716,
          label: '설정에서 항상 허용하기',
          onTap: () {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('위치 권한: 항상 허용 (시연에서는 바로 허용돼요)')));
            Navigator.push(context, slideRoute(CampusScreen(book: book)));
          },
        ),
      ],
    );
  }
}
