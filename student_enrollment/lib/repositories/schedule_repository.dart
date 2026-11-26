import 'package:postgres/postgres.dart';
import '../core/db_connection.dart';
import '../models/schedule.dart';

class ScheduleRepository {
  Future<List<Schedule>> fetchAll() async {
    final conn = await DbConnection.instance.connect();
    final result = await conn.execute(
      'SELECT * FROM schedules ORDER BY day_of_week, start_time;',
    );
    return result.map((row) => Schedule.fromRow(row.toColumnMap())).toList();
  }

  Future<void> insert(Schedule schedule) async {
    final conn = await DbConnection.instance.connect();

    // Fix the time format to ensure it has seconds (e.g. "08:00" -> "08:00:00")
    String formatTime(String time) {
      if (time.length == 5) return '$time:00';
      return time;
    }

    await conn.execute(
      Sql.named(
        'INSERT INTO schedules (subject_id, day_of_week, start_time, end_time, room, slot_capacity) VALUES (@subjectId, @day, @start, @end, @room, @cap);',
      ),
      parameters: {
        'subjectId': schedule.subjectId,
        'day': schedule.dayOfWeek,
        'start': formatTime(schedule.startTime),
        'end': formatTime(schedule.endTime),
        'room': schedule.room,
        'cap': schedule.slotCapacity,
      },
    );
  }
}
