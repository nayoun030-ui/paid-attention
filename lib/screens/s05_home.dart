import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/attendance.dart';
import '../model/onboarding_data.dart';
import '../model/rules.dart';
import '../model/storage.dart';
import '../theme/tokens.dart';
import '../sound.dart';
import '../widgets/common.dart';
import 'home_overlays.dart';
import 's14_free_day.dart';
import 's23_unrecorded.dart';
import 's35_group_home.dart';
import '../model/group.dart';
import 'tabs.dart';

enum HomeOverlay { none, toast, absence, sheet, limit, lateSuggest }

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.book,
    this.initialOverlay = HomeOverlay.none,
    this.initialTarget = 1,
    this.initialReason,
  });

  final AttendanceBook book;
  final HomeOverlay initialOverlay;
  final int initialTarget;
  final String? initialReason;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AttendanceBook get book => widget.book;

  HomeOverlay _overlay = HomeOverlay.none;
  ClassSession? _target;
  ToastContent? _toast;
  Timer? _toastTimer;

  static const _weekdayEn = ['', 'MONDAY', 'TUESDAY', 'WEDNESDAY', 'THURSDAY', 'FRIDAY', 'SATURDAY', 'SUNDAY'];
  static const _weekdayKo = ['', '월', '화', '수', '목', '금', '토', '일'];

  @override
  void initState() {
    super.initState();
    final todays = book.sessionsOn(book.today);
    if (widget.initialOverlay != HomeOverlay.none && todays.isNotEmpty) {
      final s = todays[widget.initialTarget.clamp(0, todays.length - 1)];
      if (widget.initialOverlay == HomeOverlay.limit) {
        book.record(s, AttendStatus.absent, reason: '늦잠');
      }
      if (widget.initialOverlay == HomeOverlay.lateSuggest) {
        book.record(s, AttendStatus.attended);
        _target = s;
        _toast = ToastContent.lateSuggest(book.now(), book.now().difference(s.startsAt).inMinutes);
        _overlay = HomeOverlay.toast;
        return;
      }
      if (widget.initialOverlay == HomeOverlay.toast) {
        book.record(s, AttendStatus.attended);
        _showToast(ToastContent.attended(s, book));
      } else {
        _overlay = widget.initialOverlay;
        _target = s;
      }
    }
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  void _showToast(ToastContent content, {Duration duration = const Duration(milliseconds: 2800), VoidCallback? then}) {
    _toastTimer?.cancel();
    setState(() {
      _toast = content;
      _overlay = HomeOverlay.toast;
    });
    if (captureMode) return;
    _toastTimer = Timer(duration, () {
      if (!mounted || _overlay != HomeOverlay.toast) return;
      if (then != null) return then();
      setState(() => _overlay = HomeOverlay.none);
    });
  }

  void _onToastAction() {
    final s = _target, minutes = _toast?.lateMinutes;
    if (s == null || minutes == null) return _close();
    Sfx.late.play();
    setState(() => book.record(s, AttendStatus.late, lateMinutes: minutes));
    _showToast(ToastContent.late(s, book));
  }

  void _close() => setState(() => _overlay = HomeOverlay.none);

  void _onToggle(ClassSession s) {
    if (book.isUpcoming(s)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${s.subject.name}은 ${two(s.subject.hour)}:${two(s.subject.minute)}에 시작해요')),
      );
      return;
    }
    switch (book.statusOf(s)) {
      case AttendStatus.attended || AttendStatus.late:
        setState(() {
          _target = s;
          _overlay = HomeOverlay.absence;
        });
      default:
        Sfx.coin.play();
        setState(() => book.record(s, AttendStatus.attended));
        final late = book.now().difference(s.startsAt).inMinutes;
        if (late >= lateSuggestAfterMinutes && late < s.subject.periods * minutesPerPeriod) {
          _target = s;
          _showToast(
            ToastContent.lateSuggest(book.now(), late),
            duration: const Duration(seconds: 5),
            then: () => _showToast(ToastContent.attended(s, book)),
          );
        } else {
          _showToast(ToastContent.attended(s, book));
        }
    }
  }

  void _onCardTap(ClassSession s) {
    if (book.isUpcoming(s)) return _onToggle(s);
    setState(() {
      _target = s;
      _overlay = HomeOverlay.sheet;
    });
  }

  void _confirmAbsence(String? reason) {
    final s = _target!;
    final excused = reason == '공결';
    (excused ? Sfx.pop : Sfx.fizzle).play();
    setState(() => book.record(s, excused ? AttendStatus.excused : AttendStatus.absent, reason: reason));
    final left = book.absenceLimit(s.subject) - book.absencesOf(s.subject);
    if (!excused && book.absenceLimit(s.subject) > 0 && left <= 1) {
      setState(() => _overlay = HomeOverlay.limit);
      return;
    }
    _showToast(excused ? ToastContent.excused(s) : ToastContent.absent(s, book));
  }

  void _recordLate(int minutes) {
    final s = _target!;
    Sfx.late.play();
    setState(() => book.record(s, AttendStatus.late, lateMinutes: minutes));
    _showToast(ToastContent.late(s, book));
  }

  void _recordCancelled(bool makeup) {
    setState(() {
      book.record(_target!, AttendStatus.cancelled, reason: makeup ? AttendanceBook.makeupReason : null);
      _overlay = HomeOverlay.none;
    });
  }

  void _clearRecord() {
    setState(() {
      book.clear(_target!);
      _overlay = HomeOverlay.none;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = book.today;
    final sessions = book.sessionsOn(today);
    final rate = book.recoveryRate();

    return FigmaCanvas(
      children: [
        Positioned(
          left: 24,
          top: 36,
          // 시연용: 날짜를 길게 누르면 다음 날(수업 없는 날)로 넘어갔다가, 한 번 더 누르면 돌아온다
          child: GestureDetector(
            onLongPress: () {
              setState(() => demoDayOffset = demoDayOffset == 0 ? -1 : 0);
              final d = book.today;
              showCenterToast(context, '시연 시계 · ${d.month}월 ${d.day}일 ${_weekdayKo[d.weekday]}요일');
            },
            child: Text('${today.month}월 ${today.day}일', style: noto(32, w700, height: 1)),
          ),
        ),
        Positioned(
          left: 26,
          top: 73,
          child: Text(_weekdayEn[today.weekday], style: noto(16, w700, color: AppColors.neutral600, height: 2)),
        ),
        Positioned(left: 218, top: 52, child: svg('cake_peek', width: 144, height: 118)),
        if (sessions.isNotEmpty) ...[
          Positioned(
            left: 24,
            top: 150,
            width: 342,
            child: _MoneyCard(total: book.todayTotal, rate: rate, goal: book.data.targetPercent / 100),
          ),
          Positioned(left: 27, top: 338, child: Text('오늘 수업', style: noto(16, w700))),
          Positioned(
            right: 24,
            top: 340,
            child: GestureDetector(
              onTap: () async {
                await Navigator.of(context).push(slideRoute(UnrecordedScreen(book: book)));
                if (mounted) setState(() {});
              },
              child: Text.rich(
                TextSpan(
                  style: noto(13, w700, color: AppColors.neutral700),
                  children: [
                    const TextSpan(text: '기록 안 한 수업 '),
                    TextSpan(
                      text: '${book.unrecordedCount}',
                      style: noto(13, w700, color: AppColors.red600),
                    ),
                    const TextSpan(text: ' →'),
                  ],
                ),
              ),
            ),
          ),
        ],
        if (sessions.isEmpty)
          Positioned(
            left: 24,
            top: 150,
            child: FreeDayPanel(
              book: book,
              onOpenUnrecorded: () async {
                await Navigator.of(context).push(slideRoute(UnrecordedScreen(book: book)));
                if (mounted) setState(() {});
              },
            ),
          ),
        for (var i = 0; i < sessions.length; i++)
          Positioned(
            left: 24 + (i % 2) * 176,
            top: 374 + (i ~/ 2) * 134,
            child: ClassCard(
              session: sessions[i],
              status: book.statusOf(sessions[i]),
              upcoming: book.isUpcoming(sessions[i]),
              price: book.priceOf(sessions[i]).round(),
              onToggle: () => _onToggle(sessions[i]),
              onTap: () => _onCardTap(sessions[i]),
            ),
          ),
        if (sessions.isNotEmpty && (sessions.length + 1) ~/ 2 <= 2)
          _groupRow(top: 374 + ((sessions.length + 1) ~/ 2) * 134.0),
        Positioned(
          left: 24,
          top: 760,
          child: PillTabBar(selected: 0, onSelect: (i) => goToTab(context, book, from: 0, to: i)),
        ),
        ..._overlayLayer(),
      ],
    );
  }

  Widget _groupRow({required double top}) {
    final g = groupsOf(book).current;
    return Positioned(
      left: 24,
      top: top,
      width: 342,
      height: 52,
      child: GestureDetector(
        onTap: () async {
          await openGroup(context, book);
          if (mounted) setState(() {});
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(
            color: g == null ? AppColors.white : AppColors.mint100,
            borderRadius: BorderRadius.circular(18),
            boxShadow: g == null ? AppShadows.cardNeutral : null,
          ),
          child: Row(
            children: [
              if (g != null)
                SizedBox(
                  width: 4 * 18.0 + 8,
                  height: 26,
                  child: Stack(
                    children: [
                      for (final (i, m) in g.members.indexed)
                        Positioned(
                          left: i * 18.0,
                          child: Container(
                            width: 26,
                            height: 26,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: (m.isMe ? meAttendedToday(book) : m.attendedToday)
                                  ? AppColors.mint500
                                  : AppColors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.mint100, width: 2),
                            ),
                            child: Text(m.initial, style: noto(10, w700, height: 1)),
                          ),
                        ),
                    ],
                  ),
                )
              else
                const Icon(Icons.group_add_rounded, size: 20, color: AppColors.mint700),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  g == null ? '친구랑 같이 감시하기' : '${g.name} · ${groupAttendedCount(book, g)}/${g.members.length} 출석',
                  style: noto(14, w700),
                ),
              ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.neutral600),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _overlayLayer() {
    final s = _target;
    switch (_overlay) {
      case HomeOverlay.none || HomeOverlay.lateSuggest:
        return const [];
      case HomeOverlay.toast:
        return [
          Positioned(
            left: 16,
            top: 464,
            child:
                GestureDetector(
                      onTap: _close,
                      child: AttendToast(content: _toast!, onAction: _onToastAction),
                    )
                    .animate(key: ValueKey(_toast), autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .fadeIn(duration: 220.ms)
                    .moveY(begin: 16, end: 0, curve: Curves.easeOutBack),
          ),
        ];
      case HomeOverlay.absence:
        return [
          _dim(),
          Positioned(
            left: 28,
            top: 104,
            child:
                AbsenceDialog(
                      session: s!,
                      book: book,
                      initialReason: widget.initialReason,
                      onConfirm: _confirmAbsence,
                      onCancel: _close,
                      onOther: () => setState(() => _overlay = HomeOverlay.sheet),
                    )
                    .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .fadeIn(duration: 180.ms)
                    .scaleXY(begin: 0.94, end: 1, curve: Curves.easeOutCubic),
          ),
        ];
      case HomeOverlay.limit:
        return [
          _dim(),
          Positioned(
            left: 28,
            top: 156,
            child: LimitWarning(subject: s!.subject, book: book, onClose: _close)
                .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                .fadeIn(duration: 180.ms)
                .scaleXY(begin: 0.94, end: 1, curve: Curves.easeOutCubic),
          ),
        ];
      case HomeOverlay.sheet:
        return [
          _dim(),
          Positioned(
            left: 0,
            bottom: 0,
            width: 390,
            child:
                RecordSheet(
                      session: s!,
                      book: book,
                      onLate: _recordLate,
                      onCancelled: _recordCancelled,
                      onExcused: () => _confirmAbsence('공결'),
                      onClear: _clearRecord,
                    )
                    .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
                    .moveY(begin: 300, end: 0, duration: 260.ms, curve: Curves.easeOutCubic),
          ),
        ];
    }
  }

  Widget _dim() => Positioned.fill(
    child: GestureDetector(
      onTap: _close,
      child: const ColoredBox(color: Color(0x73142221)),
    ),
  );
}

class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.total, required this.rate, required this.goal});

  final int total;
  final double rate;

  static const _barWidth = 302.0;
  final double goal;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: whiteCard(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('오늘 지킬 돈', style: noto(13, w700, color: muted)),
              Text('목표 ${(goal * 100).round()}%', style: noto(12, w500, color: muted)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(formatWon(total), style: pixel(46)),
              const SizedBox(width: 6),
              Text('원', style: noto(18, w700)),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: _barWidth,
            height: 34,
            child: Stack(
              children: [
                Container(
                  decoration: BoxDecoration(color: AppColors.neutral100, borderRadius: BorderRadius.circular(17)),
                ),
                AnimatedContainer(
                  duration: captureMode ? Duration.zero : const Duration(milliseconds: 400),
                  curve: Curves.easeOutCubic,
                  width: _barWidth * rate.clamp(0.0, 1.0),
                  decoration: BoxDecoration(color: AppColors.mint500, borderRadius: BorderRadius.circular(17)),
                ),
                Positioned(
                  left: (_barWidth * goal).round().toDouble(),
                  top: 4,
                  child: Container(
                    width: 3,
                    height: 27,
                    decoration: BoxDecoration(color: AppColors.ink, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                Positioned(left: 16, top: 8, child: Text('회수율 ${formatRate(rate)}', style: noto(13, w700))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ClassCard extends StatelessWidget {
  const ClassCard({
    super.key,
    required this.session,
    required this.status,
    required this.upcoming,
    required this.price,
    required this.onToggle,
    required this.onTap,
  });

  final ClassSession session;
  final AttendStatus? status;
  final bool upcoming;
  final int price;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dim = upcoming || status == AttendStatus.cancelled;
    final s = session.subject;
    final sub = status == AttendStatus.cancelled
        ? '${two(s.hour)}:${two(s.minute)} · 휴강'
        : '${two(s.hour)}:${two(s.minute)} · ${formatWon(price)}원';
    final kept = status == AttendStatus.attended || status == AttendStatus.late;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: captureMode ? Duration.zero : const Duration(milliseconds: 250),
        curve: Curves.easeOut,
        width: 166,
        height: 124,
        decoration: whiteCard(22).copyWith(
          color: kept ? const Color(0xFFF1FAF9) : AppColors.white,
          border: Border.all(color: kept ? AppColors.mint500 : Colors.transparent, width: 1.5),
        ),
        child: Transform.translate(
          offset: const Offset(-1.5, -1.5),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 18,
                top: 14,
                child: _Candle(status: status, upcoming: upcoming),
              ),
              if (kept) Positioned(left: 19, top: 3, child: _Flame(late: status == AttendStatus.late)),
              _Toggle(status: status, upcoming: upcoming, onTap: onToggle),
              Positioned(
                left: 18,
                top: 74,
                child: Text(s.name, style: noto(15, w700, color: dim ? AppColors.neutral500 : AppColors.ink)),
              ),
              Positioned(
                left: 18,
                top: 96,
                child: Text.rich(
                  TextSpan(
                    text: sub,
                    style: noto(12, w400, color: dim ? AppColors.neutral400 : AppColors.neutral600),
                    children: [
                      if (kept)
                        TextSpan(
                          text: '  ✓ 지킴',
                          style: noto(12, w700, color: AppColors.mint700),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Candle extends StatelessWidget {
  const _Candle({required this.status, required this.upcoming});

  final AttendStatus? status;
  final bool upcoming;

  @override
  Widget build(BuildContext context) {
    final lit = status == AttendStatus.attended || status == AttendStatus.late;
    final pending = status == null && !upcoming;
    final bodyColor = switch (status) {
      AttendStatus.attended => AppColors.mint500,
      AttendStatus.late => AppColors.yellow700,
      AttendStatus.absent => AppColors.red50,
      _ => pending ? AppColors.white : AppColors.neutral100,
    };
    final wickColor = lit || pending ? AppColors.ink : AppColors.neutral300;

    return SizedBox(
      width: 12,
      height: 34,
      child: Stack(
        children: [
          Positioned(
            left: 1,
            top: 8,
            child: CustomPaint(
              foregroundPainter: pending ? const _DashedRectPainter(color: AppColors.neutral400) : null,
              child: Container(
                width: 10,
                height: 26,
                decoration: BoxDecoration(color: bodyColor, borderRadius: BorderRadius.circular(2)),
              ),
            ),
          ),
          Positioned(left: 5.25, top: 1, child: Container(width: 1.5, height: 7, color: wickColor)),
        ],
      ),
    );
  }
}

class _Flame extends StatelessWidget {
  const _Flame({required this.late});
  final bool late;

  @override
  Widget build(BuildContext context) {
    final flame = CustomPaint(
      size: const Size(10, 13),
      painter: _FlamePainter(late ? const Color(0xFFFFC21A) : const Color(0xFFFF0022)),
    );
    if (captureMode) return flame;
    return flame
        .animate()
        .scale(begin: const Offset(0.2, 0.2), end: const Offset(1, 1), duration: 300.ms, curve: Curves.easeOutBack)
        .then()
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleY(begin: 1, end: 0.85, duration: 700.ms, alignment: Alignment.bottomCenter);
  }
}

class _FlamePainter extends CustomPainter {
  const _FlamePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..cubicTo(w * 0.95, h * 0.4, w, h * 0.65, w / 2, h)
      ..cubicTo(0, h * 0.65, w * 0.05, h * 0.4, w / 2, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
    canvas.drawOval(Rect.fromLTWH(w * 0.32, h * 0.55, w * 0.36, h * 0.35), Paint()..color = const Color(0xFFFFE07A));
  }

  @override
  bool shouldRepaint(covariant _FlamePainter old) => old.color != color;
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(1, 1, size.width - 2, size.height - 2), const Radius.circular(2)),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 6) {
        canvas.drawPath(metric.extractPath(d, d + 3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) => oldDelegate.color != color;
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.status, required this.upcoming, required this.onTap});

  final AttendStatus? status;
  final bool upcoming;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final white = noto(10, w700, color: AppColors.white);
    final (label, width, bg, on, style) = switch (status) {
      _ when upcoming => ('예정', 56.0, AppColors.neutral200, false, noto(10, w500, color: AppColors.neutral600)),
      null => ('기록 전', 64.0, AppColors.neutral200, false, noto(10, w500, color: AppColors.neutral700)),
      AttendStatus.attended => ('출석', 56.0, AppColors.ink, true, white),
      AttendStatus.late => ('지각', 56.0, AppColors.yellow700, true, white),
      AttendStatus.absent => ('결석', 56.0, AppColors.red600, false, white),
      AttendStatus.cancelled => ('휴강', 56.0, AppColors.neutral200, false, noto(10, w500, color: AppColors.neutral600)),
      AttendStatus.excused => ('공결', 56.0, AppColors.neutral200, false, noto(10, w500, color: AppColors.neutral600)),
    };
    final dur = captureMode ? Duration.zero : const Duration(milliseconds: 220);

    return AnimatedPositioned(
      duration: dur,
      curve: Curves.easeOutCubic,
      left: 150 - width,
      top: 16,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: dur,
          width: width,
          height: 28,
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: dur,
                curve: Curves.easeOutBack,
                left: on ? width - 25 : 3,
                top: 3,
                child: svg('toggle_knob', width: 22, height: 22),
              ),
              Positioned(
                left: on ? 7 : (width == 64 ? 30 : 31),
                top: 7,
                child: Text(label, style: style),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PillTabBar extends StatefulWidget {
  const PillTabBar({super.key, required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  static const labels = ['홈', '시간표', '통계', '설정'];
  static const slide = Duration(milliseconds: 280);

  @override
  State<PillTabBar> createState() => _PillTabBarState();
}

class _PillTabBarState extends State<PillTabBar> {
  late int _shown = widget.selected;
  bool _moving = false;

  @override
  void didUpdateWidget(covariant PillTabBar old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) _shown = widget.selected;
  }

  Future<void> _tap(int i) async {
    if (_moving) return;
    if (i == widget.selected) return widget.onSelect(i);
    setState(() {
      _moving = true;
      _shown = i;
    });
    await Future<void>.delayed(PillTabBar.slide);
    if (!mounted) return;
    _moving = false;
    widget.onSelect(i);
  }

  @override
  Widget build(BuildContext context) {
    const n = 4;
    return Container(
      width: 342,
      height: 60,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: AppColors.mint500,
        borderRadius: BorderRadius.circular(999),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          AnimatedAlign(
            alignment: Alignment(-1 + 2 * _shown / (n - 1), 0),
            duration: PillTabBar.slide,
            curve: Curves.easeOutCubic,
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              heightFactor: 1,
              child: Container(
                decoration: BoxDecoration(color: AppColors.white, borderRadius: BorderRadius.circular(999)),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _tap(i),
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: PillTabBar.slide,
                        curve: Curves.easeOutCubic,
                        style: noto(15, i == _shown ? w700 : w500),
                        child: Text(PillTabBar.labels[i]),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

HomeScreen homeFor(
  OnboardingData data, {
  HomeOverlay overlay = HomeOverlay.none,
  String? reason,
  DateTime Function()? clock,
}) {
  final book = AttendanceBook(data, clock: clock)..seedDemoHistory();
  if (!captureMode) AppStore.attach(book);
  return HomeScreen(book: book, initialOverlay: overlay, initialReason: reason);
}
