import 'package:flutter/foundation.dart';
import '../models/student.dart';
import '../repositories/student_repository.dart';

class StudentViewModel extends ChangeNotifier {
  final StudentRepository _repository = StudentRepository();

  List<Student> _students = [];
  bool _isLoading = true;
  String? _error;
  final Set<String> _favoriteStudentIds = {};

  List<Student> get students => List.unmodifiable(_students);
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadStudents() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      final list = await _repository.fetchAll();
      _students = list
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    } catch (e) {
      _error = 'Could not load students: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  bool isFavorite(Student student) =>
      _favoriteStudentIds.contains(student.studentId);

  void toggleFavorite(Student student) {
    if (!_favoriteStudentIds.add(student.studentId)) {
      _favoriteStudentIds.remove(student.studentId);
    }
    notifyListeners();
  }

  Future<bool> addStudent(Student student) async {
    try {
      final saved = await _repository.insert(student);
      _students.add(saved);
      _students.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Could not add student: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateStudent(String originalStudentId, Student updated) async {
    try {
      await _repository.update(originalStudentId, updated);
      final index = _students.indexWhere(
        (s) => s.studentId == originalStudentId,
      );
      if (index != -1) _students[index] = updated;
      _students.sort(
        (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
      );
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Could not update student: $e';
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteStudent(Student student) async {
    try {
      await _repository.delete(student.studentId);
      _students.removeWhere((s) => s.studentId == student.studentId);
      _favoriteStudentIds.remove(student.studentId);
      notifyListeners();
      return true;
    } catch (e) {
      _error = 'Could not delete student: $e';
      notifyListeners();
      return false;
    }
  }
}
