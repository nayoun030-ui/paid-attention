import 'package:flutter/material.dart';

import 'model/onboarding_data.dart';
import 'screens/s31_group_join.dart';
import 'screens/s35_group_home.dart';
import 'screens/s37_fine_receipt.dart';
import 'screens/s36_campus.dart';
import 'model/group.dart';
import 'screens/s01_money.dart';
import 'screens/s02_semester.dart';
import 'screens/s03_1_edit.dart';
import 'screens/s03_2_reading.dart';
import 'screens/s03_timetable.dart';
import 'screens/s04_done.dart';
import 'screens/s05_home.dart';
import 'screens/s07_stats.dart';
import 'screens/s09_timetable_tab.dart';
import 'screens/s10_subject_detail.dart';
import 'screens/s08_report.dart';
import 'screens/s11_settings.dart';
import 'screens/s23_unrecorded.dart';
import 'screens/s25_no_class.dart';
import 'model/attendance.dart';
import 'model/storage.dart';
import 'screens/s18_splash.dart';
import 'sound.dart';
import 'theme/tokens.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final saved = Uri.base.queryParameters['screen'] == null ? await AppStore.load() : null;
  Sfx.enabled = Uri.base.queryParameters['screen'] == null;
  runApp(PaidAttentionApp(saved: saved));
}

class PaidAttentionApp extends StatelessWidget {
  const PaidAttentionApp({super.key, this.saved});

  final AttendanceBook? saved;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Paid Attention',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        fontFamily: 'NotoSansKR',
        scaffoldBackgroundColor: AppColors.neutral50,
        colorScheme: ColorScheme.fromSeed(seedColor: AppColors.mint500, surface: AppColors.neutral50),
        snackBarTheme: const SnackBarThemeData(backgroundColor: AppColors.ink),
      ),
      home: _startScreen(saved),
    );
  }
}

Widget _startScreen(AttendanceBook? saved) {
  final screen = Uri.base.queryParameters['screen'];
  final data = OnboardingData();
  if (screen == null) {
    return SplashScreen(
      next: () => saved == null ? TuitionScreen(data: data) : HomeScreen(book: saved),
    );
  }
  return previewScreen(screen);
}

Widget previewScreen(String screen) {
  captureMode = true;
  final data = OnboardingData();
  final withSubjects = OnboardingData()..subjects = demoTimetable();
  return switch (screen) {
    '01a' => TuitionScreen(data: data),
    '18' => SplashScreen(next: () => TuitionScreen(data: data)),
    '01b' => ScholarshipScreen(data: data),
    '01c' => ActualPaidScreen(data: data),
    '02' => SemesterScreen(data: data),
    '25' => NoClassScreen(data: data),
    '03e' => TimetableScreen(data: data),
    '03s' => TimetableScreen(data: data, initialSheetOpen: true),
    '032' => const ReadingScreen(),
    '03l' => TimetableScreen(data: withSubjects),
    '031' => EditSubjectScreen(data: withSubjects, subject: withSubjects.subjects[2]),
    '04' => DoneScreen(data: withSubjects),
    '05' => homeFor(withSubjects),
    '15' => homeFor(withSubjects, overlay: HomeOverlay.toast),
    '06' => homeFor(withSubjects, overlay: HomeOverlay.absence),
    '06e' => homeFor(withSubjects, overlay: HomeOverlay.absence, reason: '공결'),
    '153' => homeFor(withSubjects, overlay: HomeOverlay.lateSuggest),
    '14h' => homeFor(withSubjects, clock: () => DateTime(2026, 10, 5, 15, 48)),
    '16' => homeFor(withSubjects, overlay: HomeOverlay.limit),
    '14' => homeFor(withSubjects, clock: () => demoNow.add(const Duration(days: 3))),
    '23' => UnrecordedScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '08' => ReportScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '05s' => homeFor(withSubjects, overlay: HomeOverlay.sheet),
    '07' => StatsScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '07b' => StatsScreen(book: AttendanceBook(withSubjects)..seedDemoHistory(), initialScroll: 606),
    '09' => TimetableTab(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '10' => () {
      final b = AttendanceBook(withSubjects)..seedDemoHistory();
      return SubjectDetailScreen(book: b, subject: withSubjects.subjects[2]);
    }(),
    '11' => SettingsScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '112' => NotifyTimeScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '111' => UnitsScreen(book: AttendanceBook(withSubjects)..seedDemoHistory()),
    '31' => GroupStartScreen(book: _groupBook(withSubjects, joined: false)),
    '31c' => _created(withSubjects),
    '31j' => GroupJoinScreen(book: _groupBook(withSubjects, joined: false)),
    '31a' => GroupAgreeScreen(book: _groupBook(withSubjects), group: _demoGroup(withSubjects)),
    '312' => LocationPermissionScreen(book: _groupBook(withSubjects)),
    '35' => GroupHomeScreen(book: _groupBook(withSubjects)),
    '33' => GroupHomeScreen(book: _groupBook(withSubjects), tab: 1),
    '34' => GroupHomeScreen(book: _groupBook(withSubjects), tab: 2),
    '37' => FineReceiptScreen(group: _demoGroup(withSubjects)),
    '37p' => FineReceiptScreen(group: _demoGroup(withSubjects), settled: false),
    '36' => CampusScreen(book: _groupBook(withSubjects)),
    '36d' => CampusDoneScreen(book: _groupBook(withSubjects)..data.campusName = '성결대학교'),
    _ => TuitionScreen(data: data),
  };
}

AttendanceBook _groupBook(OnboardingData d, {bool joined = true}) {
  final b = AttendanceBook(d)..seedDemoHistory();
  if (joined) b.data.groupName = '성결 3총사';
  groupsOf(b);
  return b;
}

Group _demoGroup(OnboardingData d) => groupsOf(_groupBook(d)).current!;

Widget _created(OnboardingData d) {
  final b = _groupBook(d, joined: false);
  final repo = groupsOf(b)..create('성결 3총사', myName: DemoGroupRepository.myName);
  return GroupCreatedScreen(book: b, group: repo.current!);
}
