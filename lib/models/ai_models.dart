class GeneratedContent {
  final int? id;
  final String type;      // "QUIZ", "RPP", atau "RUBRIC"
  final String subject;   // Mapel
  final String topic;     // Topik
  final DateTime createdAt;
  final String jsonContent; // Hasil JSON dari AI

  GeneratedContent({
    this.id,
    required this.type,
    required this.subject,
    required this.topic,
    required this.createdAt,
    required this.jsonContent,
  });

  // Konversi dari Map (data dari database) ke object
  factory GeneratedContent.fromMap(Map<String, dynamic> map) {
    return GeneratedContent(
      id: map['id'],
      type: map['type'],
      subject: map['subject'],
      topic: map['topic'],
      createdAt: DateTime.parse(map['created_at']),
      jsonContent: map['json_content'],
    );
  }

  // Konversi dari object ke Map (untuk disimpan ke database)
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'type': type,
      'subject': subject,
      'topic': topic,
      'created_at': createdAt.toIso8601String(),
      'json_content': jsonContent,
    };
  }
}
