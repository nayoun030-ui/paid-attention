import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paid_attention/model/attendance.dart';
import 'package:paid_attention/screens/s05_home.dart';
import 'package:paid_attention/widgets/common.dart';
import 'package:paid_attention/model/onboarding_data.dart';

void main() {
  test('formatWon는 세 자리마다 쉼표를 넣는다', () {
    expect(formatWon(0), '0');
    expect(formatWon(999), '999');
    expect(formatWon(3635000), '3,635,000');
    expect(formatWon(-1200000), '-1,200,000');
  });

  test('명세서 시나리오: 공휴일 반영 264교시, 1교시 9,223원', () {
    final d = OnboardingData()..subjects = demoTimetable();
    expect(d.actualPaid, 2435000);
    expect(d.totalPeriods(skipHolidays: false), 270);
    expect(d.totalPeriods(), 264);
    expect(d.pricePerPeriod(skipHolidays: false).round(), 9019);
    expect(d.pricePerPeriod().round(), 9223);
    expect(d.sessionPrice(d.subjects[0]), 27670);
    expect(d.sessionPrice(d.subjects[2]), 18447);
    expect(d.sessionPrice(d.subjects[4]), 36894);
    expect(d.weeks, 15);
  });

  testWidgets('시연: 홈 날짜를 길게 누르면 일요일(수업 없는 날)로 갔다가 다시 돌아온다', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    captureMode = true;
    addTearDown(() {
      captureMode = false;
      demoDayOffset = 0;
    });
    await tester.pumpWidget(MaterialApp(home: homeFor(OnboardingData()..subjects = demoTimetable())));
    await tester.pump();
    expect(find.text('12월 14일'), findsOneWidget);
    expect(find.text('앱프로그래밍(1)'), findsOneWidget);

    await tester.longPress(find.text('12월 14일'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('12월 13일'), findsOneWidget);
    expect(find.text('SUNDAY'), findsOneWidget);
    expect(find.text('앱프로그래밍(1)'), findsNothing); // 수업 카드 대신 수업 없는 날 패널

    await tester.pump(const Duration(seconds: 2)); // 가운데 토스트가 사라질 때까지
    await tester.longPress(find.text('12월 13일'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('12월 14일'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
  });
}
