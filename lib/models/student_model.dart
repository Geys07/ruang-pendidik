class Student {
  final String id; // NIS
  final String name;
  final String? gender;
  final String className;

  Student({
    required this.id,
    required this.name,
    this.gender,
    required this.className,
  });

  factory Student.fromSupabase(Map<String, dynamic> data) {
    return Student(
      id: data['id'],
      name: data['name'] ?? '',
      gender: data['gender'] ?? '',
      className: data['class_name'] ?? '', // Perbaikan
    );
  }
}
