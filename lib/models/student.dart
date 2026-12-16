class Student {
  const Student({
    required this.id,
    required this.name,
    required this.email,
    required this.course,
    required this.yearLevel,
    this.studentNumber,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String name;
  final String email;
  final String course;
  final int yearLevel;
  final String? studentNumber;
  final String? createdAt;
  final String? updatedAt;

  factory Student.fromJson(Map<String, dynamic> json) {
    return Student(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String,
      course: json['course'] as String,
      yearLevel: (json['year_level'] as num).toInt(),
      studentNumber: json['student_number'] as String?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'course': course,
      'year_level': yearLevel,
      'student_number': studentNumber,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }
}

class StudentPage {
  const StudentPage({
    required this.students,
    required this.currentPage,
    required this.lastPage,
    required this.total,
  });

  final List<Student> students;
  final int currentPage;
  final int lastPage;
  final int total;

  factory StudentPage.fromJson(Map<String, dynamic> json) {
    return StudentPage(
      students: (json['data'] as List<dynamic>)
          .map((item) => Student.fromJson(item as Map<String, dynamic>))
          .toList(),
      currentPage: json['current_page'] as int,
      lastPage: json['last_page'] as int,
      total: json['total'] as int,
    );
  }
}
