class Grade {
  final int? id;
  final int enrollmentId;
  final double score;
  final String? remarks;

  const Grade({
    this.id,
    required this.enrollmentId,
    required this.score,
    this.remarks,
  });

  factory Grade.fromRow(Map<String, dynamic> row) {
    final rawScore = row['score'];
    double parsedScore = 0.0;

    if (rawScore is num) {
      parsedScore = rawScore.toDouble();
    } else if (rawScore is String) {
      parsedScore = double.tryParse(rawScore) ?? 0.0;
    }

    return Grade(
      id: row['gradeid'] as int?,
      enrollmentId: (row['enrollment_id'] as int?) ?? 0,
      score: parsedScore,
      remarks: row['remarks'] as String?,
    );
  }
}
