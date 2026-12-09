class ScheduleModel {
  final int id;
  final String className;
  final String subjectName;
  final String day;
  final String startTime;
  final String endTime;

  ScheduleModel({
    required this.id,
    required this.className,
    required this.subjectName,
    required this.day,
    required this.startTime,
    required this.endTime,
  });

  factory ScheduleModel.fromSupabase(Map<String, dynamic> data) {
    return ScheduleModel(
      id: data['id'],
      className: data['class_name'] ?? '',
      subjectName: data['subject_name'] ?? '',
      day: data['day'] ?? '',
      startTime: data['start_time'] ?? '',
      endTime: data['end_time'] ?? '',
    );
  }
}