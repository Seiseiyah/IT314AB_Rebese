import 'package:postgres/postgres.dart';
import '../core/db_connection.dart';
import '../models/enrollment.dart';
import '../models/schedule.dart';
import '../models/grade.dart';

class EnrollmentRepository {
  Future<List<Enrollment>> fetchByStudent(int studentId) async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      Sql.named('SELECT * FROM enrollments WHERE student_id = @id;'),
      parameters: {'id': studentId},
    );
    return result.map((row) => Enrollment.fromRow(row.toColumnMap())).toList();
  }

  Future<List<Schedule>> fetchSchedulesForSubject(int subjectId) async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      Sql.named('SELECT * FROM schedules WHERE subject_id = @id;'),
      parameters: {'id': subjectId},
    );
    return result.map((row) => Schedule.fromRow(row.toColumnMap())).toList();
  }

  Future<bool> isDuplicate(int studentId, int subjectId) async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      Sql.named(
        'SELECT 1 FROM enrollments WHERE student_id = @s AND subject_id = @sub LIMIT 1;',
      ),
      parameters: {'s': studentId, 'sub': subjectId},
    );
    return result.isNotEmpty;
  }

  Future<void> insert(Enrollment enrollment) async {
    final conn = await DbConnection.instance.connect();
    await conn.execute(
      Sql.named(
        'INSERT INTO enrollments (student_id, subject_id, schedule_id) VALUES (@s, @sub, @sched);',
      ),
      parameters: {
        's': enrollment.studentId,
        'sub': enrollment.subjectId,
        'sched': enrollment.scheduleId,
      },
    );
  }

  Future<void> drop(int enrollmentId) async {
    final conn = await DbConnection.instance.connect();
    await conn.execute(
      Sql.named('DELETE FROM enrollments WHERE enrollment_id = @id;'),
      parameters: {'id': enrollmentId},
    );
  }

  Future<Grade?> getGrade(int enrollmentId) async {
    final conn = await DbConnection.instance.connect();
    // The ::float8 cast ensures Neon sends the numeric value as a double
    final result = await conn.execute(
      Sql.named(
        'SELECT gradeid, enrollment_id, score::float8 as score FROM grades WHERE enrollment_id = @id LIMIT 1;',
      ),
      parameters: {'id': enrollmentId},
    );
    if (result.isEmpty) return null;
    return Grade.fromRow(result.first.toColumnMap());
  }

  Future<void> saveGrade(int enrollmentId, double score) async {
    final conn = await DbConnection.instance.connect();
    final existing = await getGrade(enrollmentId);
    if (existing != null) {
      await conn.execute(
        Sql.named(
          'UPDATE grades SET score = @score WHERE enrollment_id = @id;',
        ),
        parameters: {'score': score, 'id': enrollmentId},
      );
    } else {
      await conn.execute(
        Sql.named(
          'INSERT INTO grades (enrollment_id, score) VALUES (@id, @score);',
        ),
        parameters: {'id': enrollmentId, 'score': score},
      );
    }
  }
}
