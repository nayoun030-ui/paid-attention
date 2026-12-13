import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'attendance.dart';

class AppStore {
  static const _key = 'paid_attention.book.v1';

  static Future<AttendanceBook?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return attach(AttendanceBook.fromJson(jsonDecode(raw) as Map<String, dynamic>), saveNow: false);
    } on Object {
      await prefs.remove(_key);
      return null;
    }
  }

  static AttendanceBook attach(AttendanceBook book, {bool saveNow = true}) {
    book.onChange = () => save(book);
    if (saveNow) save(book);
    return book;
  }

  static Future<void> save(AttendanceBook book) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(book.toJson()));
  }

  static Future<void> reset() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}
