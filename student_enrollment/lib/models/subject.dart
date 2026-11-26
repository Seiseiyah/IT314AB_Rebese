class Subject {
  final int? id;
  final String code;
  final String name;
  final int units;
  final String? description;

  const Subject({this.id, required this.code, required this.name, required this.units, this.description});

  factory Subject.fromRow(Map<String, dynamic> row) => Subject(
        id: row['subject_id'] as int?,
        code: row['subject_code'] as String? ?? '',
        name: row['subject_name'] as String? ?? '',
        units: (row['units'] as int?) ?? 0,
        description: row['description'] as String?,
      );

  Map<String, dynamic> toRow() => {
        'subject_code': code,
        'subject_name': name,
        'units': units,
        'description': description,
      };
}