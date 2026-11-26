class Student {
  final int? id;
  final String? image;
  final String name;
  final String course;
  final String yearLevel;
  final bool isActive;
  final int age;
  final String hobby;
  final String studentId;
  final String email;
  final String favoriteSubject;

  const Student({
    this.id,
    required this.image,
    required this.name,
    required this.course,
    required this.yearLevel,
    required this.isActive,
    required this.age,
    required this.hobby,
    required this.studentId,
    required this.email,
    required this.favoriteSubject,
  });

  factory Student.fromRow(Map<String, dynamic> row) {
    final image = row['image'];
    return Student(
      id: row['studentid'] as int?,
      image: image is String ? image : null,
      name: (row['studentname'] as String?) ?? '',
      course: (row['course'] as String?) ?? '',
      yearLevel: (row['year_level_text'] as String?) ?? '',
      isActive: (row['is_active'] as bool?) ?? true,
      age: (row['age'] as int?) ?? 0,
      hobby: (row['hobby'] as String?) ?? 'Not provided',
      studentId: (row['student_number'] as String?) ?? '',
      email: (row['email'] as String?) ?? '',
      favoriteSubject: (row['favorite_subject'] as String?) ?? 'Not provided',
    );
  }

  Map<String, dynamic> toRow() => {
    'student_number': studentId,
    'studentname': name,
    'email': email,
    'course': course,
    'year_level_text': yearLevel,
    'is_active': isActive,
    'age': age,
    'hobby': hobby,
    'favorite_subject': favoriteSubject,
    'image': image,
  };

  Student copyWith({
    int? id,
    String? image,
    String? name,
    String? course,
    String? yearLevel,
    bool? isActive,
    int? age,
    String? hobby,
    String? studentId,
    String? email,
    String? favoriteSubject,
  }) {
    return Student(
      id: id ?? this.id,
      image: image ?? this.image,
      name: name ?? this.name,
      course: course ?? this.course,
      yearLevel: yearLevel ?? this.yearLevel,
      isActive: isActive ?? this.isActive,
      age: age ?? this.age,
      hobby: hobby ?? this.hobby,
      studentId: studentId ?? this.studentId,
      email: email ?? this.email,
      favoriteSubject: favoriteSubject ?? this.favoriteSubject,
    );
  }
}
