import 'package:flutter/foundation.dart';
import '../models/enrollment.dart';
import '../models/subject.dart';
import '../models/schedule.dart';
import '../models/grade.dart';
import '../repositories/enrollment_repository.dart';
import '../repositories/subject_repository.dart';

class EnrollmentViewModel extends ChangeNotifier {
  final EnrollmentRepository _enrollRepo = EnrollmentRepository();
  final SubjectRepository _subjectRepo = SubjectRepository();

  List<Enrollment> _enrollments = [];
  List<Subject> _subjects = [];
  final Map<int, Schedule> _schedules = {};
  final Map<int, Grade> _grades = {};
  bool _isLoading = true;

  List<Enrollment> get enrollments => _enrollments;
  List<Subject> get subjects => _subjects;
  bool get isLoading => _isLoading;

  Future<void> loadData(int studentId) async {
    _isLoading = true;
    notifyListeners();

    try {
      _subjects = await _subjectRepo.fetchAll();
      _enrollments = await _enrollRepo.fetchByStudent(studentId);
      _schedules.clear();
      _grades.clear();

      for (var e in _enrollments) {
        final schedules = await _enrollRepo.fetchSchedulesForSubject(
          e.subjectId,
        );
        if (schedules.isNotEmpty) {
          final matched = schedules.firstWhere(
            (s) => s.id == e.scheduleId,
            orElse: () => schedules.first,
          );
          _schedules[e.scheduleId] = matched;
        }

        final grade = await _enrollRepo.getGrade(e.id!);
        if (grade != null) _grades[e.id!] = grade;
      }
    } catch (e) {
      debugPrint('Error loading enrollments: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Schedule? getSchedule(int scheduleId) => _schedules[scheduleId];
  Grade? getGrade(int enrollmentId) => _grades[enrollmentId];

  Future<String?> enrollStudent(
    int studentId,
    int subjectId,
    int scheduleId,
  ) async {
    try {
      final isDup = await _enrollRepo.isDuplicate(studentId, subjectId);
      if (isDup) return 'Student is already enrolled in this subject.';

      await _enrollRepo.insert(
        Enrollment(
          studentId: studentId,
          subjectId: subjectId,
          scheduleId: scheduleId,
        ),
      );
      await loadData(studentId);
      return null; // Success
    } catch (e) {
      return 'Failed to enroll: $e';
    }
  }

  Future<void> dropEnrollment(int enrollmentId, int studentId) async {
    await _enrollRepo.drop(enrollmentId);
    await loadData(studentId);
  }

  Future<void> saveGrade(int enrollmentId, double score, int studentId) async {
    await _enrollRepo.saveGrade(enrollmentId, score);
    await loadData(studentId);
  }
}
