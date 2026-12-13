import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../model/attendance.dart';
import '../theme/tokens.dart';
import '../widgets/common.dart';
import '../widgets/group_widgets.dart';
import 's35_group_home.dart';

class CampusScreen extends StatefulWidget {
  const CampusScreen({super.key, required this.book});
  final AttendanceBook book;

  @override
  State<CampusScreen> createState() => _CampusScreenState();
}

class _CampusScreenState extends State<CampusScreen> {
  late final _name = TextEditingController(text: widget.book.data.campusName ?? '성결대학교');
  late int _radius = widget.book.data.campusRadius;

  static const _choices = [(300, '300m'), (500, '500m · 기본'), (1000, '1km')];

  void _register() {
    widget.book.data
      ..campusName = _name.text.trim().isEmpty ? '성결대학교' : _name.text.trim()
      ..campusRadius = _radius;
    widget.book.notifyChanged();
    Navigator.push(context, slideRoute(CampusDoneScreen(book: widget.book)));
  }

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final ringScale = switch (_radius) {
      300 => 0.8,
      1000 => 1.18,
      _ => 1.0,
    };
    return FigmaCanvas(
      children: [
        const GroupTitle('지금 학교에 있나요?', '여기를 캠퍼스로 정할게요'),
        Positioned(
          left: 0,
          top: 150,
          width: 390,
          height: 299,
          child: ClipRect(
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedScale(
                    scale: ringScale,
                    duration: const Duration(milliseconds: 260),
                    curve: Curves.easeOutBack,
                    child: svg('campus_map', width: 390, height: 299),
                  ),
                ),
                Positioned(
                  left: 292,
                  top: 72,
                  child: Text(_radius >= 1000 ? '1km' : '${_radius}m', style: noto(13, w500, height: 16 / 13)),
                ),
                Positioned(
                  left: 242,
                  top: 222,
                  child: Text(
                    '나',
                    style: noto(13, w500, color: muted, height: 16 / 13),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 452,
          width: 350,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '캠퍼스 이름',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
                const SizedBox(height: 4),
                Container(
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: AppColors.mint500)),
                  ),
                  child: TextField(
                    controller: _name,
                    style: noto(18, w700, height: 22 / 18),
                    decoration: const InputDecoration(
                      isDense: true,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(vertical: 5),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  '◎ 현재 위치 정확도 좋음 · ±12m',
                  style: noto(12, w400, color: muted, height: 14 / 12),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          left: 20,
          top: 580,
          child: Text(
            '인증 범위',
            style: noto(12, w400, color: muted, height: 14 / 12),
          ),
        ),
        for (final (i, c) in _choices.indexed)
          Positioned(
            left: 20 + i * 119.5,
            top: 604,
            width: 111,
            height: 39,
            child: GestureDetector(
              onTap: () => setState(() => _radius = c.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _radius == c.$1 ? AppColors.mint500 : AppColors.white,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: AppShadows.cardNeutral,
                ),
                child: Text(c.$2, style: noto(14, w500, height: 17 / 14)),
              ),
            ),
          ),
        Positioned(
          left: 20,
          top: 653,
          child: Text(
            '학교 한가운데에서 등록하면 더 정확해요',
            style: noto(12, w400, color: muted, height: 14 / 12),
          ),
        ),
        BottomPillButton(top: 732, label: '지금 위치로 등록', onTap: _register),
        Positioned(
          left: 0,
          right: 0,
          top: 804,
          child: Center(
            child: GestureDetector(
              onTap: () => openGroupHome(context, widget.book),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: Text(
                  '나중에 학교에서 할게요',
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

class CampusDoneScreen extends StatelessWidget {
  const CampusDoneScreen({super.key, required this.book});
  final AttendanceBook book;

  @override
  Widget build(BuildContext context) {
    final muted = AppColors.neutral600;
    final r = book.data.campusRadius;
    return FigmaCanvas(
      children: [
        const GroupTitle('캠퍼스 등록 끝', '이제 출석하면 📍 인증돼요'),
        Positioned(
          left: 0,
          top: 150,
          child: svg('campus_map_done', width: 390, height: 299)
              .animate(autoPlay: !captureMode, value: captureMode ? 1 : null)
              .scaleXY(begin: 0.9, end: 1, duration: 360.ms, curve: Curves.easeOutBack)
              .fadeIn(duration: 200.ms),
        ),
        Positioned(
          left: 20,
          top: 452,
          width: 350,
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 6),
            decoration: whiteCard(24),
            child: Column(
              children: [
                SizedBox(
                  height: 28,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '캠퍼스',
                        style: noto(13, w400, color: muted, height: 16 / 13),
                      ),
                      const Spacer(),
                      Text(book.data.campusName ?? '성결대학교', style: noto(13, w700, height: 16 / 13)),
                    ],
                  ),
                ),
                InfoRow('인증 범위', r >= 1000 ? '1km' : '${r}m'),
                const InfoRow('인정 시간', '수업 30분 전 ~ 끝'),
              ],
            ),
          ),
        ),
        Positioned(
          left: 24,
          top: 598,
          child: Text(
            '좌표는 이 폰에만 저장돼요 · 친구에게는 📍 여부만 보여요\n설정 › 위치 인증에서 언제든 다시 등록할 수 있어요',
            style: noto(12, w400, color: muted, height: 18 / 12),
          ),
        ),
        BottomPillButton(top: 756, label: '그룹 홈으로', onTap: () => openGroupHome(context, book)),
      ],
    );
  }
}
