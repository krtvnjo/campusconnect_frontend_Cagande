import 'package:flutter_test/flutter_test.dart';
import 'package:campus_connect/models/student.dart';

void main() {
  test(
    'student JSON preserves optional student number and integer year level',
    () {
      final student = Student.fromJson({
        'id': 7,
        'name': 'Juan dela Cruz',
        'email': 'juan@example.edu',
        'course': 'Computer Science',
        'year_level': 3,
        'student_number': null,
        'created_at': '2026-01-01T10:00:00Z',
        'updated_at': '2026-01-01T10:00:00Z',
      });

      expect(student.yearLevel, 3);
      expect(student.studentNumber, isNull);
      expect(student.toJson()['student_number'], isNull);
    },
  );

  test('paginated student JSON maps pagination metadata and records', () {
    final page = StudentPage.fromJson({
      'data': [
        {
          'id': 7,
          'name': 'Juan dela Cruz',
          'email': 'juan@example.edu',
          'course': 'Computer Science',
          'year_level': 3,
          'student_number': '2025-00007',
        },
      ],
      'current_page': 2,
      'last_page': 4,
      'total': 31,
    });

    expect(page.students.single.studentNumber, '2025-00007');
    expect(page.currentPage, 2);
    expect(page.lastPage, 4);
    expect(page.total, 31);
  });
}
