import 'package:postgres/postgres.dart';
import '../core/db_connection.dart';
import '../models/student.dart';

class StudentRepository {
  Future<List<Student>> fetchAll() async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      'SELECT * FROM students ORDER BY studentname ASC;',
    );
    return result.map((row) => Student.fromRow(row.toColumnMap())).toList();
  }

  Future<Student> insert(Student student) async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      Sql.named(
        'INSERT INTO students '
        '(student_number, studentname, email, course, year_level_text, '
        ' is_active, age, hobby, favorite_subject, image) '
        'VALUES (@student_number, @studentname, @email, @course, '
        ' @year_level_text, @is_active, @age, @hobby, '
        ' @favorite_subject, @image) '
        'RETURNING *;',
      ),
      parameters: student.toRow(),
    );
    return Student.fromRow(result.first.toColumnMap());
  }

  Future<void> update(String originalStudentId, Student student) async {
    final conn = await DbConnection.instance.connect();
    final row = student.toRow();
    row['original_student_number'] = originalStudentId;
    await conn.execute(
      Sql.named(
        'UPDATE students SET '
        'student_number = @student_number, studentname = @studentname, '
        'email = @email, course = @course, '
        'year_level_text = @year_level_text, is_active = @is_active, '
        'age = @age, hobby = @hobby, favorite_subject = @favorite_subject, '
        'image = @image '
        'WHERE student_number = @original_student_number;',
      ),
      parameters: row,
    );
  }

  Future<void> delete(String studentId) async {
    final conn = await DbConnection.instance.connect();
    await conn.execute(
      Sql.named('DELETE FROM students WHERE student_number = @id;'),
      parameters: {'id': studentId},
    );
  }
}
