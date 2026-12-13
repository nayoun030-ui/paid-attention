import 'package:flutter/material.dart';

import '../model/attendance.dart';
import 's05_home.dart';
import 's07_stats.dart';
import 's09_timetable_tab.dart';
import 's11_settings.dart';

void goToTab(BuildContext context, AttendanceBook book, {required int from, required int to}) {
  if (from == to) return;
  final Widget page = switch (to) {
    0 => HomeScreen(book: book),
    1 => TimetableTab(book: book),
    2 => StatsScreen(book: book),
    _ => SettingsScreen(book: book),
  };
  Navigator.of(context).pushReplacement(tabRoute(page));
}
