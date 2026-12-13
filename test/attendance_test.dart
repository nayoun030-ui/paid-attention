import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:paid_attention/screens/s37_fine_receipt.dart';
import 'package:paid_attention/model/group.dart';
import 'package:paid_attention/model/attendance.dart';
import 'package:paid_attention/model/onboarding_data.dart';
import 'package:paid_attention/model/rules.dart';

/// 피그마 · 슬라이드 숫자는 11/24(화) 13:18 기준으로 만들었다 → 테스트는 이 시각으로 고정
DateTime scenarioNow() => DateTime(2026, 11, 24, 13, 18);

void main() {
  AttendanceBook demoBook() {
    final data = OnboardingData()..subjects = demoTimetable();
    return AttendanceBook(data, clock: scenarioNow)..seedDemoHistory();
  }

  test('시연 날(11/24 화) 홈 숫자가 피그마 05와 같다', () {
    final book = demoBook();
    final todays = book.sessionsOn(book.today);
    expect(todays.map((s) => s.subject.name), ['경제학원론', '대학영어']);
    expect(book.todayTotal, 46117);
    expect(formatRate(book.recoveryRate()), '89%');
    expect(book.unrecordedCount, 2);
    expect(book.absenceLimit(todays[1].subject), 3);
    expect(book.absencesOf(todays[1].subject), 0);
  });

  test('대학영어 결석 미리보기는 회수율을 낮추고, 휴강은 1교시 가격을 올린다', () {
    final book = demoBook();
    final english = book.sessionsOn(book.today)[1];
    final before = book.recoveryRate();
    expect(book.recoveryRate(target: english, ifStatus: AttendStatus.absent), lessThan(before));
    expect(book.statusOf(english), isNull);

    final price = book.pricePerPeriod;
    book.record(english, AttendStatus.cancelled);
    expect(book.pricePerPeriod, greaterThan(price));
    expect(book.priceOf(english), 0);
  });

  test('통계: 지킨 돈 + 날린 돈 = 기록된 수업 금액, 연속 출석은 최근 2주 이상', () {
    final book = demoBook();
    final kept = book.keptTotal, lost = book.lostTotal;
    expect(kept + lost, greaterThan(1000000));
    expect(book.weeklyLostCumulative.last, lost);
    expect(book.weeklyLostCumulative.length, book.currentWeek);
    expect(book.streak.current, greaterThanOrEqualTo(5));
    final reasons = book.reasonStats;
    expect(reasons.any((r) => r.reason == '공결' && r.excused), isTrue);
    expect(reasons.where((r) => !r.excused).first.reason, '늦잠');
    var bySubject = 0;
    for (final s in book.data.subjects) {
      bySubject += book.lostOfSubject(s);
    }
    expect((bySubject - lost).abs(), lessThanOrEqualTo(book.data.subjects.length));
  });

  test('11-3 장학금을 바꿔도 "그대로 두기"면 지난 회수율·증발액은 그대로다', () {
    final book = demoBook();
    final rate = book.recoveryRate();
    final lost = book.lostTotal;
    final preview = book.perPeriodFor(tuition: 3635000, scholarship: 1300000);
    expect(preview.round(), 8845);
    expect(book.lostTotalAt(preview), lessThan(lost));

    book.changeMoney(tuition: 3635000, scholarship: 1300000, keepPast: true);
    expect(book.pricePerPeriod.round(), 8845);
    expect(book.recoveryRate(), closeTo(rate, 1e-9));
    expect(book.lostTotal, lost);

    book.changeMoney(tuition: 3635000, scholarship: 1300000, keepPast: false);
    expect(book.lostTotal, book.lostTotalAt(book.pricePerPeriod));
    expect(book.lostTotal, lessThan(lost));
  });

  test('공결은 결석 한도와 손실에서 빠진다', () {
    final book = demoBook();
    final english = book.sessionsOn(book.today)[1];
    final lost = book.lostTotal;
    book.record(english, AttendStatus.excused, reason: '공결');
    expect(book.absencesOf(english.subject), 0);
    expect(book.lostTotal, lost);
    expect(book.reasonOf(english), '공결');
  });

  test('저장 → 불러오기를 해도 기록·사유·고정 가격·내 단위·목표가 그대로다', () {
    final book = demoBook();
    final english = book.sessionsOn(book.today)[1];
    book.record(english, AttendStatus.excused, reason: '공결');
    book.changeMoney(tuition: 3635000, scholarship: 1300000, keepPast: true);
    book.data
      ..targetPercent = 85
      ..units.add(MoneyUnit('엽떡', 14000, '번', on: true, custom: true));

    final restored = AttendanceBook.fromJson(jsonDecode(jsonEncode(book.toJson())) as Map<String, dynamic>);
    expect(restored.statusOf(english), AttendStatus.excused);
    expect(restored.reasonOf(english), '공결');
    expect(restored.recoveryRate(), closeTo(book.recoveryRate(), 1e-9));
    expect(restored.lostTotal, book.lostTotal);
    expect(restored.pricePerPeriod, closeTo(book.pricePerPeriod, 1e-9));
    expect(restored.data.targetPercent, 85);
    expect(restored.data.units.last.describe(18447), '엽떡 1.3번');
    expect(restored.data.subjects.map((s) => s.name), book.data.subjects.map((s) => s.name));
  });

  test('슬라이드 11: 대학영어 20분 지각 → 9,223 × 20 ÷ 50 = 3,689원 증발', () {
    expect(lateKeptRatio(minutesLate: 20, classMinutes: 100), closeTo(0.8, 1e-9));
    expect(lateKeptRatio(minutesLate: 0, classMinutes: 100), 1.0);
    expect(lateKeptRatio(minutesLate: 150, classMinutes: 100), 0.0);
    expect(lateKeptRatio(minutesLate: -5, classMinutes: 100), 1.0);

    final book = demoBook();
    final english = book.sessionsOn(book.today)[1];
    book.record(english, AttendStatus.late, lateMinutes: 20);
    expect(book.lostOf(english).round(), 3689);
    expect(book.keptOf(english).round(), 18447 - 3689);
  });

  test('01 [다음]: 등록금 > 0 이고 0 ≤ 장학금 ≤ 등록금일 때만 통과', () {
    expect(canProceedWithMoney(tuition: 3635000, scholarship: 1200000), isTrue);
    expect(canProceedWithMoney(tuition: 3635000, scholarship: 3635000), isTrue);
    expect(canProceedWithMoney(tuition: 3635000, scholarship: 0), isTrue);
    expect(canProceedWithMoney(tuition: 0, scholarship: 0), isFalse);
    expect(canProceedWithMoney(tuition: 1000000, scholarship: 1200000), isFalse);
    expect(canProceedWithMoney(tuition: 1000000, scholarship: -1), isFalse);
  });

  test('13 보강 예정인 휴강은 교수님 빚에서 빠지고, 저장 후에도 유지된다', () {
    final book = demoBook();
    final english = book.sessionsOn(book.today)[1];
    final before = book.professorDebt;
    book.record(english, AttendStatus.cancelled);
    final withDebt = book.professorDebt;
    expect(withDebt, greaterThan(before));
    book.record(english, AttendStatus.cancelled, reason: AttendanceBook.makeupReason);
    expect(book.hasMakeup(english), isTrue);
    expect(book.professorDebt, before);
    final loaded = AttendanceBook.fromJson(jsonDecode(jsonEncode(book.toJson())) as Map<String, dynamic>);
    expect(loaded.hasMakeup(english), isTrue);
  });

  test('11 알림 시간 설정은 저장 → 불러오기 후에도 그대로다', () {
    final data = OnboardingData()
      ..subjects = demoTimetable()
      ..notifyBeforeMinutes = 30
      ..notifyClassEnd = false;
    final back = OnboardingData.fromJson(jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>);
    expect(back.notifyBeforeMinutes, 30);
    expect(back.notifyClassEnd, isFalse);
    expect(back.remindUnrecorded, isTrue);
  });

  test('휴일 직접 추가: 수업이 빠지고 1교시 가격이 오르며, 저장해도 남는다', () {
    final data = OnboardingData()..subjects = demoTimetable();
    final before = data.pricePerPeriod();
    final fest = DateTime(2026, 11, 3);
    final lost = data.subjectsOn(fest);
    expect(lost, isNotEmpty);
    final preview = data.pricePerPeriod(alsoOff: fest);
    data.addHoliday(fest, '축제');
    expect(data.isHoliday(fest), isTrue);
    expect(data.pricePerPeriod(), preview);
    expect(data.pricePerPeriod(), greaterThan(before));
    expect(data.holidaySummary, '공휴일 2 · 직접 1');
    data.addHoliday(fest, '중복');
    expect(data.holidays.length, 3);
    final back = OnboardingData.fromJson(jsonDecode(jsonEncode(data.toJson())) as Map<String, dynamic>);
    expect(back.holidaySummary, '공휴일 2 · 직접 1');
    expect(back.pricePerPeriod(), data.pricePerPeriod());
    back.removeHoliday(back.holidays.first);
    expect(back.holidays.length, 3);
    back.removeHoliday(back.holidays.firstWhere((h) => h.custom));
    expect(back.holidaySummary, '공휴일 2');
  });

  test('설정에서 휴일을 더해도 이미 기록한 수업의 증발액은 그대로', () {
    final book = demoBook();
    final lostBefore = book.lostTotal;
    book.changeHolidays((d) => d.addHoliday(DateTime(2026, 12, 1), '개교기념일'));
    expect(book.lostTotal, lostBefore);
  });

  test('친구 그룹: 만들면 나 혼자, 코드로 참여하면 4명 · 저장했다 다시 열어도 그대로', () async {
    final book = demoBook();
    final repo = DemoGroupRepository(book);
    final made = await repo.create('성결 3총사', myName: '나연');
    expect(made.members.length, 1);
    expect(made.code, DemoGroupRepository.demoCode);
    expect(await repo.preview('ZZZZZZ'), isNull);
    final joined = await repo.join('k7q2pa', myName: '나연');
    expect(joined.members.length, 4);
    expect(joined.ranking.first.name, '현우');
    expect(joined.piggyTotal, 12400);
    final restored = DemoGroupRepository(
      AttendanceBook(OnboardingData.fromJson(book.data.toJson()), clock: scenarioNow),
    );
    expect(restored.current?.name, '성결 3총사');
    await restored.leave();
    expect(restored.book.data.groupName, isNull);
  });

  test('시험 주간 제외를 켜면 8주차 · 마지막 주 수업이 빠져서 1교시 가격이 오른다', () {
    final data = OnboardingData()..subjects = demoTimetable();
    final before = data.totalPeriods();
    final price = data.pricePerPeriod();
    data.excludeExamWeeks = true;
    expect(data.totalPeriods(), lessThan(before));
    expect(data.pricePerPeriod(), greaterThan(price));
  });

  test('벌금 영수증: 벌금 많은 순 칭호 · 목표 모자라면 벌금왕이 채운다', () {
    final book = demoBook()..data.groupName = '성결 3총사';
    final g = groupsOf(book).current!;
    final rows = [...g.members]..sort((a, b) => b.fine.compareTo(a.fine));
    expect(FineReceiptScreen.titleOf(0, rows.length), contains('벌금왕'));
    expect(FineReceiptScreen.titleOf(rows.length - 1, rows.length), '모범 납부자');
    expect(g.piggyTotal, lessThan(g.piggyGoal));
    expect(FineReceiptScreen.verdict(g, rows.first), contains(rows.first.name));
  });

  test('결석 한도: 기본은 수업의 1/4, 1/3로 바꾸면 한도가 늘어난다', () {
    final d = OnboardingData()..subjects = demoTimetable();
    final book = AttendanceBook(d);
    final econ = d.subjects.firstWhere((s) => s.name == '경제학원론');
    final n = d.sessionCount(econ);
    expect(book.absenceLimit(econ), n ~/ 4);
    d.absenceDenominator = 3;
    expect(book.absenceLimit(econ), n ~/ 3);
    expect(OnboardingData.fromJson(d.toJson()).absenceDenominator, 3);
  });

  test('성적표: 종강 전엔 미리보기(D-day), 종강일부터 종강 성적표', () {
    final d = OnboardingData()..subjects = demoTimetable();
    final mid = AttendanceBook(d, clock: scenarioNow); // 학기 중 11/24
    expect(mid.daysToEnd, 20);
    expect(mid.semesterOver, isFalse);
    final last = AttendanceBook(d, clock: () => DateTime(2026, 12, 14, 18));
    expect(last.semesterOver, isTrue);
  });

  test('온보딩: 시간표를 넣기 전엔 휴일 화면에 시연 과목이 섞이지 않는다', () {
    final d = OnboardingData();
    expect(d.subjects, isEmpty);
    expect(d.subjectsOn(DateTime(2026, 9, 24)), isEmpty);
    expect(d.missedByHoliday(), isEmpty);
    expect(d.pricePerPeriod(), 0);
  });
}
