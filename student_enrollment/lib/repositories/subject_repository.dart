import 'package:postgres/postgres.dart';
import '../core/db_connection.dart';
import '../models/subject.dart';

class SubjectRepository {
  Future<List<Subject>> fetchAll() async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      'SELECT * FROM subjects ORDER BY subject_code ASC;',
    );
    return result.map((row) => Subject.fromRow(row.toColumnMap())).toList();
  }

  Future<void> insert(Subject subject) async {
    final conn = await DbConnection.instance.connect();
    await conn.execute(
      Sql.named(
        'INSERT INTO subjects (subject_code, subject_name, units, description) VALUES (@code, @name, @units, @desc);',
      ),
      parameters: {
        'code': subject.code,
        'name': subject.name,
        'units': subject.units,
        'desc': subject.description,
      },
    );
  }
}
