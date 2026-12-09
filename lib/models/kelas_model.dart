class Kelas {
  final String id;
  String name;
  String? code;

  Kelas({required this.id, required this.name, this.code});

  factory Kelas.fromSupabase(Map<String, dynamic> data) {
    return Kelas(
      id: data['id'],
      name: data['name'] ?? '',
      code: data['code'] ?? '',
    );
  }
}
