import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:campus_connect/models/student.dart';
import 'package:campus_connect/services/student_cache.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('student cache persists records for offline loading', () async {
    SharedPreferences.setMockInitialValues({});
    const student = Student(
      id: 5,
      name: 'Maria Reyes',
      email: 'maria@example.edu',
      course: 'Information Technology',
      yearLevel: 2,
      studentNumber: '2025-00005',
    );
    final cache = StudentCache();

    await cache.save([student]);
    final cachedStudents = await cache.load();

    expect(cachedStudents, hasLength(1));
    expect(cachedStudents.single.name, student.name);
    expect(cachedStudents.single.studentNumber, student.studentNumber);

    await cache.clear();

    expect(await cache.load(), isEmpty);
  });
}
