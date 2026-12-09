class JournalModel {
  final int id;
  final String title;
  final String mapel; // Field Baru
  final String content;
  final String className;
  final String classId;
  final DateTime date;
  final Map<String, dynamic> additionalLabels;
  final String attendanceSummary;

  JournalModel({
    required this.id,
    required this.title,
    required this.mapel, // Required
    required this.content,
    required this.className,
    required this.classId,
    required this.date,
    required this.additionalLabels,
    required this.attendanceSummary,
  });

  factory JournalModel.fromSupabase(Map<String, dynamic> data) {
    return JournalModel(
      id: data['id'],
      title: data['title'] ?? '',
      mapel: data['mapel'] ?? '-', // Default dash jika kosong
      content: data['content'] ?? '',
      className: data['class_name'] ?? '',
      classId: data['class_id']?.toString() ?? '',
      date: DateTime.parse(data['date']),
      additionalLabels: data['additional_labels'] ?? {},
      attendanceSummary: data['attendance_summary'] ?? '',
    );
  }
}