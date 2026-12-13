library;

class Subject {
  Subject({
    required this.name,
    required this.shortName,
    required this.weekdays,
    required this.hour,
    required this.minute,
    required this.periods,
    this.needsCheck = false,
  });

  String name;
  String shortName;
  List<int> weekdays;
  int hour;
  int minute;
  int periods;
  bool needsCheck;

  Map<String, dynamic> toJson() => {
    'name': name,
    'shortName': shortName,
    'weekdays': weekdays,
    'hour': hour,
    'minute': minute,
    'periods': periods,
    'needsCheck': needsCheck,
  };

  factory Subject.fromJson(Map<String, dynamic> j) => Subject(
    name: j['name'] as String,
    shortName: j['shortName'] as String,
    weekdays: [for (final d in j['weekdays'] as List) d as int],
    hour: j['hour'] as int,
    minute: j['minute'] as int,
    periods: j['periods'] as int,
    needsCheck: j['needsCheck'] as bool? ?? false,
  );

  Subject copy() => Subject(
    name: name,
    shortName: shortName,
    weekdays: List.of(weekdays),
    hour: hour,
    minute: minute,
    periods: periods,
    needsCheck: needsCheck,
  );
}

class Holiday {
  const Holiday(this.date, this.label, this.longLabel, {this.custom = false});

  factory Holiday.custom(DateTime date, String name) =>
      Holiday(DateTime(date.year, date.month, date.day), '${date.month}/${date.day} $name', name, custom: true);

  final DateTime date;
  final String label;
  final String longLabel;
  final bool custom;
}

class OnboardingData {
  int tuition = 3635000;
  int scholarship = 1200000;
  DateTime start = DateTime(2026, 9, 1);
  DateTime end = DateTime(2026, 12, 14);
  bool excludeExamWeeks = false;
  int absenceDenominator = 4; // 결석 한도: 과목 수업의 1/4(기본) 또는 1/3

  final List<Holiday> holidays = [
    Holiday(DateTime(2026, 9, 24), '9/24 추석', '추석 연휴'),
    Holiday(DateTime(2026, 10, 5), '10/5 대체공휴일', '개천절 대체공휴일'),
  ];

  List<Subject> subjects = [];

  int targetPercent = 90;
  int notifyBeforeMinutes = 10;
  bool notifyClassEnd = true;

  String? groupName;
  bool groupMine = false;
  String? campusName;
  int campusRadius = 500;
  bool remindUnrecorded = true;

  final List<MoneyUnit> units = defaultMoneyUnits();
  List<MoneyUnit> get activeUnits {
    final on = units.where((u) => u.on).toList();
    return on.isEmpty ? [units[1]] : on;
  }

  int get actualPaid => tuition - scholarship;

  Map<String, dynamic> toJson() => {
    'tuition': tuition,
    'scholarship': scholarship,
    'start': start.toIso8601String(),
    'end': end.toIso8601String(),
    'excludeExamWeeks': excludeExamWeeks,
    'absenceDenominator': absenceDenominator,
    'targetPercent': targetPercent,
    'notifyBeforeMinutes': notifyBeforeMinutes,
    'notifyClassEnd': notifyClassEnd,
    'remindUnrecorded': remindUnrecorded,
    'subjects': [for (final s in subjects) s.toJson()],
    'customHolidays': [
      for (final h in holidays)
        if (h.custom) {'date': h.date.toIso8601String(), 'name': h.longLabel},
    ],
    'units': [for (final u in units) u.toJson()],
    'groupName': groupName,
    'groupMine': groupMine,
    'campusName': campusName,
    'campusRadius': campusRadius,
  };

  static OnboardingData fromJson(Map<String, dynamic> j) {
    final d = OnboardingData()
      ..tuition = j['tuition'] as int
      ..scholarship = j['scholarship'] as int
      ..start = DateTime.parse(j['start'] as String)
      ..end = DateTime.parse(j['end'] as String)
      ..excludeExamWeeks = j['excludeExamWeeks'] as bool? ?? false
      ..absenceDenominator = j['absenceDenominator'] as int? ?? 4
      ..targetPercent = j['targetPercent'] as int? ?? 90
      ..notifyBeforeMinutes = j['notifyBeforeMinutes'] as int? ?? 10
      ..notifyClassEnd = j['notifyClassEnd'] as bool? ?? true
      ..remindUnrecorded = j['remindUnrecorded'] as bool? ?? true
      ..groupName = j['groupName'] as String?
      ..groupMine = j['groupMine'] as bool? ?? false
      ..campusName = j['campusName'] as String?
      ..campusRadius = j['campusRadius'] as int? ?? 500
      ..subjects = [for (final s in j['subjects'] as List) Subject.fromJson(s as Map<String, dynamic>)];
    for (final h in (j['customHolidays'] as List?) ?? const []) {
      final m = h as Map<String, dynamic>;
      d.addHoliday(DateTime.parse(m['date'] as String), m['name'] as String);
    }
    final units = j['units'] as List?;
    if (units != null) {
      d.units
        ..clear()
        ..addAll([for (final u in units) MoneyUnit.fromJson(u as Map<String, dynamic>)]);
    }
    return d;
  }

  int sessionCount(Subject subject, {bool skipHolidays = true, DateTime? alsoOff}) {
    var count = 0;
    for (var d = start; !d.isAfter(end); d = d.add(const Duration(days: 1))) {
      if (!subject.weekdays.contains(d.weekday)) continue;
      if (skipHolidays && (isHoliday(d) || (alsoOff != null && sameDay(d, alsoOff)))) continue;
      if (skipHolidays && isExamWeek(d)) continue;
      count++;
    }
    return count;
  }

  bool isHoliday(DateTime d) => holidays.any((h) => sameDay(h.date, d));

  bool isExamWeek(DateTime d) {
    if (!excludeExamWeeks) return false;
    final week = d.difference(start).inDays ~/ 7 + 1;
    return week == 8 || week == weeks;
  }

  static bool sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  int get customHolidayCount => holidays.where((h) => h.custom).length;

  String get holidaySummary {
    final mine = customHolidayCount;
    final official = holidays.length - mine;
    return mine == 0 ? '공휴일 $official' : '공휴일 $official · 직접 $mine';
  }

  void addHoliday(DateTime date, String name) {
    if (isHoliday(date)) return;
    holidays
      ..add(Holiday.custom(date, name))
      ..sort((a, b) => a.date.compareTo(b.date));
  }

  void removeHoliday(Holiday h) {
    if (h.custom) holidays.remove(h);
  }

  List<Subject> subjectsOn(DateTime day) => [
    for (final s in subjects)
      if (s.weekdays.contains(day.weekday)) s,
  ];

  int totalPeriods({bool skipHolidays = true, DateTime? alsoOff}) {
    var total = 0;
    for (final s in subjects) {
      total += sessionCount(s, skipHolidays: skipHolidays, alsoOff: alsoOff) * s.periods;
    }
    return total;
  }

  double pricePerPeriod({bool skipHolidays = true, DateTime? alsoOff}) {
    final total = totalPeriods(skipHolidays: skipHolidays, alsoOff: alsoOff);
    return total == 0 ? 0 : actualPaid / total;
  }

  int sessionPrice(Subject s) => (s.periods * pricePerPeriod()).round();

  List<({Holiday holiday, Subject subject})> missedByHoliday() {
    final result = <({Holiday holiday, Subject subject})>[];
    for (final h in holidays) {
      for (final s in subjects) {
        if (s.weekdays.contains(h.date.weekday)) result.add((holiday: h, subject: s));
      }
    }
    return result;
  }

  int get weeks => ((end.difference(start).inDays + 1) / 7).ceil();
}

List<Subject> demoTimetable() => [
  Subject(name: '앱프로그래밍(1)', shortName: '앱프', weekdays: [1], hour: 15, minute: 0, periods: 3),
  Subject(name: '경제학원론', shortName: '경제', weekdays: [2, 4], hour: 10, minute: 0, periods: 3),
  Subject(name: '대학영어', shortName: '영어', weekdays: [2], hour: 13, minute: 0, periods: 2, needsCheck: true),
  Subject(name: '데이터베이스', shortName: 'DB', weekdays: [3], hour: 9, minute: 0, periods: 3),
  Subject(name: '자바웹프로그래밍(2)', shortName: '자바웹', weekdays: [3], hour: 13, minute: 0, periods: 4),
];

class MoneyUnit {
  MoneyUnit(this.name, this.price, this.counter, {this.on = false, this.custom = false});

  String name;
  int price;
  String counter;
  bool on;
  final bool custom;

  Map<String, dynamic> toJson() => {'name': name, 'price': price, 'counter': counter, 'on': on, 'custom': custom};

  factory MoneyUnit.fromJson(Map<String, dynamic> j) => MoneyUnit(
    j['name'] as String,
    j['price'] as int,
    j['counter'] as String,
    on: j['on'] as bool? ?? false,
    custom: j['custom'] as bool? ?? false,
  );

  String describe(num won) {
    final v = (won / price).toStringAsFixed(1);
    final dot = v.indexOf('.');
    return '$name ${formatWon(int.parse(v.substring(0, dot)))}${v.substring(dot)}$counter';
  }
}

List<MoneyUnit> defaultMoneyUnits() => [
  MoneyUnit('치킨', 20000, '마리', on: true),
  MoneyUnit('떡볶이', 5000, '인분', on: true),
  MoneyUnit('커피', 4500, '잔', on: true),
  MoneyUnit('학식', 6000, '끼'),
  MoneyUnit('마라탕', 13000, '그릇'),
  MoneyUnit('인생네컷', 4000, '장'),
  MoneyUnit('코인노래방', 500, '곡'),
  MoneyUnit('삼각김밥', 1500, '개'),
  MoneyUnit('알바 (최저시급)', 10320, '시간'),
  MoneyUnit('자취방 월세', 450000, '달'),
  MoneyUnit('내 알바 시급', 11000, '시간', on: true, custom: true),
];

const weekdayKo = ['', '월', '화', '수', '목', '금', '토', '일'];

String two(int n) => n.toString().padLeft(2, '0');

String formatWon(int value) {
  final digits = value.abs().toString();
  final buf = StringBuffer(value < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return buf.toString();
}
