class Mapel {
  final String id;
  final String name;

  Mapel({required this.id, required this.name});

  factory Mapel.fromSupabase(Map<String, dynamic> data) {
    return Mapel(
      id: data['id'].toString(), // Convert ID ke String agar aman
      name: data['name'] ?? 'Tanpa Nama',
    );
  }
}