class Enrollment {
  final int? id;
  final int studentId;
  final int subjectId;
  final int scheduleId;
  final String status;

  const Enrollment({
    this.id,
    required this.studentId,
    required this.subjectId,
    required this.scheduleId,
    this.status = 'Enrolled',
  });

  factory Enrollment.fromRow(Map<String, dynamic> row) => Enrollment(
    id: row['enrollment_id'] as int?,
    studentId: (row['student_id'] as int?) ?? 0,
    subjectId: (row['subject_id'] as int?) ?? 0,
    scheduleId: (row['schedule_id'] as int?) ?? 0,
    status: row['status'] as String? ?? 'Enrolled',
  );

  Map<String, dynamic> toRow() => {
    'student_id': studentId,
    'subject_id': subjectId,
    'schedule_id': scheduleId,
    'status': status,
  };
}
