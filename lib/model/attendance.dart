library;

import 'dart:math';

import 'onboarding_data.dart';
import 'rules.dart';

enum AttendStatus { attended, late, absent, excused, cancelled }

const absenceReasons = ['공결', '아파서', '늦잠', '알바', '그냥', '기타'];

/// 시연 시계: 발표일(종강일) 12/14(월) 15:18 — 앱프로그래밍(1) 15:00 수업이 18분 지난 시각
final demoNow = DateTime(2026, 12, 14, 15, 18);

/// 시연 중 홈 날짜를 길게 누르면 하루 전으로 간다 (월 → 일: 수업 없는 날 화면). 0이면 원래 시연 시계.
int demoDayOffset = 0;

class ClassSession {
  ClassSession(this.subject, this.date);
  final Subject subject;
  final DateTime date;

  DateTime get startsAt => DateTime(date.year, date.month, date.day, subject.hour, subject.minute);
  String get key => '${subject.name}@${date.year}-${date.month}-${date.day}';
}

class AttendanceBook {
  AttendanceBook(this.data, {DateTime Function()? clock})
    : now = clock ?? (() => demoNow.add(Duration(days: demoDayOffset)));

  final OnboardingData data;
  final DateTime Function() now;
  final Map<String, AttendStatus> _records = {};
  final Map<String, int> _lateMinutes = {};
  final Map<String, String> _reasons = {};

  void Function()? onChange;
  void notifyChanged() => onChange?.call();

  final Map<String, double> _pinnedPerPeriod = {};

  static const penaltyPerAbsence = 1000;
  static const tteokbokkiPrice = 5000;

  AttendStatus? statusOf(ClassSession s) => _records[s.key];
  int lateMinutesOf(ClassSession s) => _lateMinutes[s.key] ?? 0;

  String? reasonOf(ClassSession s) => _reasons[s.key];

  void record(ClassSession s, AttendStatus status, {int lateMinutes = 0, String? reason}) {
    if (status == AttendStatus.cancelled || _records[s.key] == AttendStatus.cancelled) _priceCache = null;
    _records[s.key] = status;
    if (reason != null &&
        (status == AttendStatus.absent || status == AttendStatus.excused || status == AttendStatus.cancelled)) {
      _reasons[s.key] = reason;
    } else {
      _reasons.remove(s.key);
    }
    if (status == AttendStatus.late) {
      _lateMinutes[s.key] = lateMinutes;
    } else {
      _lateMinutes.remove(s.key);
    }
    notifyChanged();
  }

  double perPeriodFor({required int tuition, required int scholarship}) {
    if (data.actualPaid == 0) return 0;
    return pricePerPeriod * (tuition - scholarship) / data.actualPaid;
  }

  int get recordedCount => _recordedSoFar.length;

  int lostTotalAt(double perPeriod) => _recordedSoFar
      .fold(0.0, (sum, s) => sum + (perPeriodOf(s) == 0 ? 0 : lostOf(s) * perPeriod / perPeriodOf(s)))
      .round();

  void changeMoney({required int tuition, required int scholarship, required bool keepPast}) {
    if (keepPast) {
      for (final s in _recordedSoFar) {
        _pinnedPerPeriod.putIfAbsent(s.key, () => pricePerPeriod);
      }
    } else {
      _pinnedPerPeriod.clear();
    }
    data
      ..tuition = tuition
      ..scholarship = scholarship;
    _priceCache = null;
    notifyChanged();
  }

  void changeHolidays(void Function(OnboardingData data) edit) {
    for (final s in _recordedSoFar) {
      _pinnedPerPeriod.putIfAbsent(s.key, () => pricePerPeriod);
    }
    edit(data);
    _priceCache = null;
    notifyChanged();
  }

  void clearAll() {
    _records.clear();
    _lateMinutes.clear();
    _reasons.clear();
    _pinnedPerPeriod.clear();
    _priceCache = null;
    notifyChanged();
  }

  void clear(ClassSession s) {
    if (_records[s.key] == AttendStatus.cancelled) _priceCache = null;
    _records.remove(s.key);
    _lateMinutes.remove(s.key);
    _reasons.remove(s.key);
    notifyChanged();
  }

  Map<String, dynamic> toJson() => {
    'data': data.toJson(),
    'records': {for (final e in _records.entries) e.key: e.value.name},
    'lateMinutes': _lateMinutes,
    'reasons': _reasons,
    'pinned': _pinnedPerPeriod,
  };

  static AttendanceBook fromJson(Map<String, dynamic> j, {DateTime Function()? clock}) {
    final book = AttendanceBook(OnboardingData.fromJson(j['data'] as Map<String, dynamic>), clock: clock);
    (j['records'] as Map).forEach((k, v) => book._records[k as String] = AttendStatus.values.byName(v as String));
    (j['lateMinutes'] as Map).forEach((k, v) => book._lateMinutes[k as String] = v as int);
    (j['reasons'] as Map).forEach((k, v) => book._reasons[k as String] = v as String);
    (j['pinned'] as Map).forEach((k, v) => book._pinnedPerPeriod[k as String] = (v as num).toDouble());
    return book;
  }

  DateTime get today {
    final n = now();
    return DateTime(n.year, n.month, n.day);
  }

  List<ClassSession> sessionsOn(DateTime day) {
    if (data.isHoliday(day)) return [];
    final list = [
      for (final s in data.subjects)
        if (s.weekdays.contains(day.weekday)) ClassSession(s, day),
    ];
    list.sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return list;
  }

  Iterable<ClassSession> sessionsUntil(DateTime until) sync* {
    for (var d = data.start; !d.isAfter(until) && !d.isAfter(data.end); d = d.add(const Duration(days: 1))) {
      yield* sessionsOn(d);
    }
  }

  bool isUpcoming(ClassSession s) => s.startsAt.isAfter(now());

  int get unrecordedCount => sessionsUntil(today).where((s) => !isUpcoming(s) && statusOf(s) == null).length;

  double? _priceCache;
  double get pricePerPeriod => _priceCache ??= _computePricePerPeriod();

  double _computePricePerPeriod() {
    var periods = data.totalPeriods();
    _records.forEach((key, status) {
      if (status != AttendStatus.cancelled) return;
      final name = key.split('@').first;
      periods -= data.subjects.firstWhere((s) => s.name == name).periods;
    });
    return periods <= 0 ? 0 : data.actualPaid / periods;
  }

  double perPeriodOf(ClassSession s) => _pinnedPerPeriod[s.key] ?? pricePerPeriod;

  double priceOf(ClassSession s) => statusOf(s) == AttendStatus.cancelled ? 0 : s.subject.periods * perPeriodOf(s);

  double keptOf(ClassSession s, [AttendStatus? status]) {
    final price = s.subject.periods * perPeriodOf(s);
    return switch (status ?? statusOf(s)) {
      AttendStatus.attended => price,
      AttendStatus.late =>
        price *
            lateKeptRatio(
              minutesLate: lateMinutesOf(s),
              classMinutes: s.subject.periods * minutesPerPeriod,
            ).clamp(0.0, 1.0),
      _ => 0,
    };
  }

  int get todayTotal => sessionsOn(today).fold(0.0, (sum, s) => sum + priceOf(s)).round();

  double recoveryRate({ClassSession? target, AttendStatus? ifStatus}) {
    var due = 0.0, kept = 0.0;
    for (final s in sessionsUntil(today)) {
      final status = (target != null && s.key == target.key) ? ifStatus : statusOf(s);
      if (status == null || status == AttendStatus.cancelled || status == AttendStatus.excused) continue;
      due += s.subject.periods * perPeriodOf(s);
      kept += keptOf(s, status);
    }
    return due == 0 ? 1 : kept / due;
  }

  /// 종강까지 남은 날 (0 이하면 종강일이 지났거나 오늘이 종강일)
  int get daysToEnd => DateTime(data.end.year, data.end.month, data.end.day).difference(today).inDays;
  bool get semesterOver => daysToEnd <= 0;

  int absenceLimit(Subject subject) => data.sessionCount(subject) ~/ data.absenceDenominator;

  int absencesOf(Subject subject) =>
      _records.entries.where((e) => e.value == AttendStatus.absent && e.key.startsWith('${subject.name}@')).length;

  Iterable<ClassSession> get _recordedSoFar => sessionsUntil(today).where((s) => statusOf(s) != null);

  double subjectRate(Subject subject) {
    var due = 0.0, kept = 0.0;
    for (final s in _recordedSoFar.where((s) => s.subject.name == subject.name)) {
      final status = statusOf(s);
      if (status == AttendStatus.cancelled || status == AttendStatus.excused) continue;
      due += priceOf(s);
      kept += keptOf(s);
    }
    return due == 0 ? 1 : kept / due;
  }

  double lostOf(ClassSession s) => switch (statusOf(s)) {
    AttendStatus.absent || AttendStatus.late => priceOf(s) - keptOf(s),
    _ => 0,
  };

  int get keptTotal => _recordedSoFar.fold(0.0, (sum, s) => sum + keptOf(s)).round();
  int get lostTotal => _recordedSoFar.fold(0.0, (sum, s) => sum + lostOf(s)).round();

  List<ClassSession> get unrecordedSessions =>
      sessionsUntil(today).where((s) => !isUpcoming(s) && statusOf(s) == null).toList();

  ClassSession? get nextSession {
    for (var d = today; !d.isAfter(data.end); d = d.add(const Duration(days: 1))) {
      for (final s in sessionsOn(d)) {
        if (isUpcoming(s)) return s;
      }
    }
    return null;
  }

  List<ClassSession> get nextWeekSessions {
    final monday = today.add(Duration(days: 8 - today.weekday));
    return [for (var i = 0; i < 7; i++) ...sessionsOn(monday.add(Duration(days: i)))];
  }

  List<ClassSession> get cancelledSessions =>
      sessionsUntil(data.end).where((s) => statusOf(s) == AttendStatus.cancelled).toList();

  static const makeupReason = '보강';
  bool hasMakeup(ClassSession s) => statusOf(s) == AttendStatus.cancelled && reasonOf(s) == makeupReason;
  int get professorDebt => cancelledSessions
      .where((s) => !hasMakeup(s))
      .fold(0.0, (sum, s) => sum + s.subject.periods * perPeriodOf(s))
      .round();

  List<ClassSession> upcomingOf(Subject subject) => sessionsOfSubject(subject).where(isUpcoming).toList();

  List<ClassSession> sessionsOfSubject(Subject subject) => [
    for (var d = data.start; !d.isAfter(data.end); d = d.add(const Duration(days: 1)))
      if (subject.weekdays.contains(d.weekday) && !data.isHoliday(d)) ClassSession(subject, d),
  ];

  int keptOfSubject(Subject subject) =>
      _recordedSoFar.where((s) => s.subject.name == subject.name).fold(0.0, (sum, s) => sum + keptOf(s)).round();

  int lostOfSubject(Subject subject) =>
      _recordedSoFar.where((s) => s.subject.name == subject.name).fold(0.0, (sum, s) => sum + lostOf(s)).round();

  int get currentWeek => today.difference(data.start).inDays ~/ 7 + 1;

  List<int> get weeklyLostCumulative {
    final weeks = List<double>.filled(currentWeek, 0);
    for (final s in _recordedSoFar) {
      weeks[s.date.difference(data.start).inDays ~/ 7] += lostOf(s);
    }
    var sum = 0.0;
    return [for (final w in weeks) (sum += w).round()];
  }

  bool? dayAttended(DateTime day) {
    final sessions = sessionsOn(day).where((s) => !isUpcoming(s)).toList();
    if (sessions.isEmpty) return null;
    final statuses = sessions.map(statusOf);
    if (statuses.any((st) => st == AttendStatus.absent)) return false;
    if (statuses.any((st) => st == AttendStatus.attended || st == AttendStatus.late)) return true;
    return null;
  }

  List<DateTime> get classDays => [
    for (var d = data.start; !d.isAfter(today); d = d.add(const Duration(days: 1)))
      if (sessionsOn(d).isNotEmpty) d,
  ];

  ({int current, int best}) get streak {
    var current = 0, best = 0;
    for (final d in classDays) {
      if (d == today && sessionsOn(d).any(isUpcoming)) continue;
      switch (dayAttended(d)) {
        case true:
          current++;
          best = max(best, current);
        case false:
          current = 0;
        case null:
          break;
      }
    }
    return (current: current, best: best);
  }

  List<({String reason, int count, int lost, bool excused})> get reasonStats {
    final map = <String, ({int count, double lost, bool excused})>{};
    for (final s in _recordedSoFar) {
      final status = statusOf(s);
      if (status != AttendStatus.absent && status != AttendStatus.excused) continue;
      final reason = reasonOf(s) ?? '기타';
      final prev = map[reason] ?? (count: 0, lost: 0.0, excused: status == AttendStatus.excused);
      map[reason] = (count: prev.count + 1, lost: prev.lost + lostOf(s), excused: prev.excused);
    }
    final list = [
      for (final e in map.entries)
        (reason: e.key, count: e.value.count, lost: e.value.lost.round(), excused: e.value.excused),
    ];
    list.sort((a, b) => b.count.compareTo(a.count));
    return list;
  }

  void seedDemoHistory() {
    final past = sessionsUntil(today.subtract(const Duration(days: 1))).toList();
    for (final s in past) {
      record(s, AttendStatus.attended);
    }
    if (past.isNotEmpty) clear(past.last);
    final todays = sessionsOn(today);
    if (todays.length > 1) record(todays.first, AttendStatus.attended);

    final todaySubjects = {for (final s in todays) s.subject.name};
    final cutoff = today.subtract(const Duration(days: 14));
    final candidates = past.where((s) => s.date.isBefore(cutoff) && !todaySubjects.contains(s.subject.name)).toList()
      ..shuffle(Random(7));
    const reasons = ['늦잠', '늦잠', '그냥', '늦잠', '아파서', '그냥', '늦잠', '알바'];
    var n = 0;
    if (candidates.isNotEmpty) record(candidates.removeLast(), AttendStatus.excused, reason: '공결');
    for (final s in candidates) {
      if (recoveryRate() <= 0.894) break;
      if (absencesOf(s.subject) >= absenceLimit(s.subject)) continue;
      if (recoveryRate(target: s, ifStatus: AttendStatus.absent) < 0.885) continue;
      record(s, AttendStatus.absent, reason: reasons[n++ % reasons.length]);
    }
    bool inRange() => recoveryRate() >= 0.885 && recoveryRate() < 0.895;
    final absents = candidates.where((s) => statusOf(s) == AttendStatus.absent).toList();
    for (final a in absents) {
      if (inRange()) break;
      for (final b in candidates) {
        if (statusOf(b) != AttendStatus.attended || b.subject.periods == a.subject.periods) continue;
        if (absencesOf(b.subject) >= absenceLimit(b.subject) && b.subject.name != a.subject.name) continue;
        final reason = reasonOf(a);
        record(a, AttendStatus.attended);
        record(b, AttendStatus.absent, reason: reason);
        if (inRange()) break;
        record(b, AttendStatus.attended);
        record(a, AttendStatus.absent, reason: reason);
      }
    }
  }
}

String formatRate(double rate) => '${(rate * 100).round()}%';
