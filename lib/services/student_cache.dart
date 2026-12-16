import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/student.dart';

class StudentCache {
  static const _cacheKey = 'students_cache';

  Future<void> save(List<Student> students) async {
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      _cacheKey,
      jsonEncode(students.map((student) => student.toJson()).toList()),
    );
    if (!saved) {
      throw StateError('Student data could not be saved for offline use.');
    }
  }

  Future<List<Student>> load() async {
    final preferences = await SharedPreferences.getInstance();
    final cached = preferences.getString(_cacheKey);
    if (cached == null) return [];

    final decoded = jsonDecode(cached);
    if (decoded is! List<dynamic>) {
      throw const FormatException(
        'The saved student list has an invalid shape.',
      );
    }
    return decoded
        .map((item) => Student.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> clear() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_cacheKey);
  }
}
