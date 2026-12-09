class Assessment {
  final String id;
  final String title;
  final String mapel;
  final String type;
  final DateTime date;

  // PERBAIKAN 1: Ubah ke String karena ID di database adalah UUID
  final String classId;

  final String userId;

  // PERBAIKAN 2: Ubah ke dynamic agar bisa menampung JSON Tahsin/Tahfidz
  final Map<String, dynamic> results;

  Assessment({
    required this.id,
    required this.title,
    required this.mapel,
    required this.type,
    required this.date,
    required this.classId,
    required this.userId,
    required this.results,
  });

  factory Assessment.fromSupabase(Map<String, dynamic> data) {
    return Assessment(
      id: data['id'].toString(),
      title: data['title'] ?? '',
      mapel: data['mapel'] ?? '',
      type: data['type'] ?? '',
      date: DateTime.parse(data['date'] ?? DateTime.now().toIso8601String()),

      // PERBAIKAN 1: Pastikan dikonversi ke String
      classId: data['class_id'].toString(),

      userId: data['user_id'] ?? '',

      // PERBAIKAN 2: Handle JSON Map dengan aman
      results: data['results'] != null
          ? Map<String, dynamic>.from(data['results'])
          : {},
    );
  }
}