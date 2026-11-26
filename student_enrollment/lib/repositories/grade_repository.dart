import 'package:postgres/postgres.dart';
import '../core/db_connection.dart';
import '../models/grade.dart';

class GradeRepository {
  Future<Grade?> fetchByEnrollment(int enrollmentId) async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      Sql.named(
        'SELECT gradeid, enrollment_id, score::float8 as score, remarks FROM grades WHERE enrollment_id = @id LIMIT 1;',
      ),
      parameters: {'id': enrollmentId},
    );
    if (result.isEmpty) return null;
    return Grade.fromRow(result.first.toColumnMap());
  }

  Future<void> upsert(Grade grade) async {
    final conn = await DbConnection.instance.connect();
    final existing = await fetchByEnrollment(grade.enrollmentId);

    if (existing != null) {
      await conn.execute(
        Sql.named(
          'UPDATE grades SET score = @score, remarks = @remarks WHERE enrollment_id = @id;',
        ),
        parameters: {
          'score': grade.score,
          'remarks': grade.remarks,
          'id': grade.enrollmentId,
        },
      );
    } else {
      await conn.execute(
        Sql.named(
          'INSERT INTO grades (enrollment_id, score, remarks) VALUES (@id, @score, @remarks);',
        ),
        parameters: {
          'id': grade.enrollmentId,
          'score': grade.score,
          'remarks': grade.remarks,
        },
      );
    }
  }
}
