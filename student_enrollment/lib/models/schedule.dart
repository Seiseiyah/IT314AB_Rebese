class Schedule {
  final int? id;
  final int subjectId;
  final String dayOfWeek;
  final String startTime;
  final String endTime;
  final String room;
  final int slotCapacity;

  const Schedule({
    this.id,
    required this.subjectId,
    required this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.slotCapacity,
  });

  factory Schedule.fromRow(Map<String, dynamic> row) => Schedule(
    id: row['schedule_id'] as int?,
    subjectId: (row['subject_id'] as int?) ?? 0,
    dayOfWeek: row['day_of_week'] as String? ?? '',
    startTime: row['start_time']?.toString() ?? '',
    endTime: row['end_time']?.toString() ?? '',
    room: row['room'] as String? ?? '',
    slotCapacity: (row['slot_capacity'] as int?) ?? 0,
  );
}
  