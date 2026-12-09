import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/edit_assessment_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/widgets/student_avatar.dart';

class AssessmentDetailScreen extends StatefulWidget {
  final String assessmentId;

  const AssessmentDetailScreen({super.key, required this.assessmentId});

  @override
  State<AssessmentDetailScreen> createState() => _AssessmentDetailScreenState();
}

class _AssessmentDetailScreenState extends State<AssessmentDetailScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _assessment;
  List<Student> _students = [];
  Map<String, dynamic> _results = {};

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      // 1. Ambil detail assessment
      final res = await supabase
          .from('assessments')
          .select()
          .eq('id', widget.assessmentId)
          .single();

      final classId = res['class_id'];

      // A. Ambil Nama Kelas dari tabel 'classes' menggunakan classId
      final classRes = await supabase
          .from('classes')
          .select('name')
          .eq('id', classId)
          .single();

      final className = classRes['name'];

      // B. Ambil data siswa menggunakan class_name (sesuai struktur tabel students)
      final studentsRes = await supabase
          .from('students')
          .select()
          .eq('class_name', className) // PERBAIKAN: Menggunakan 'class_name'
          .order('name');

      if (mounted) {
        setState(() {
          _assessment = res;
          _results = res['results'] ?? {};
          _students = (studentsRes as List).map((e) => Student.fromSupabase(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // Error yang terjadi sekarang lebih informatif
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error memuat data: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Detail Nilai', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black),
            onPressed: () => Navigator.pop(context)
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded, color: Colors.black),
            onPressed: () async {
              // Navigasi ke Edit Screen dengan membawa ID
              final refresh = await Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => EditAssessmentScreen(assessmentId: widget.assessmentId)
                  )
              );
              // Refresh data jika kembali dari edit (dan ada perubahan)
              if (refresh == true) _fetchData();
            },
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _assessment == null
          ? const Center(child: Text("Data tidak ditemukan"))
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Header Detail
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [PastelTheme.shadow]
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    _assessment!['title'] ?? 'Tanpa Judul',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PastelTheme.textDark)
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.book_rounded, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                        "${_assessment!['mapel'] ?? '-'}",
                        style: TextStyle(color: Colors.grey[600])
                    ),
                    const SizedBox(width: 16),
                    const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.grey),
                    const SizedBox(width: 4),
                    Text(
                        _assessment!['date'] != null
                            ? DateFormat('dd MMM yyyy', 'id_ID').format(DateTime.parse(_assessment!['date']))
                            : '-',
                        style: TextStyle(color: Colors.grey[600])
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text("Daftar Nilai", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
          const SizedBox(height: 12),

          // List Nilai Siswa
          ..._students.map((s) {
            final score = _results[s.id] ?? '-';
            Color scoreColor = PastelTheme.textDark;

            // Logika warna nilai sederhana
            if (score is int || score is double) {
              final numScore = score as num;
              if (numScore < 75) scoreColor = Colors.red;
              else if (numScore >= 90) scoreColor = Colors.green;
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                // Border merah tipis jika remedial
                border: scoreColor == Colors.red ? Border.all(color: Colors.red.shade100) : null,
              ),
              child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: StudentAvatar(student: s, radius: 22),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                      color: scoreColor == Colors.green ? Colors.green.shade50 :
                      scoreColor == Colors.red ? Colors.red.shade50 : PastelTheme.bg,
                      borderRadius: BorderRadius.circular(12)
                  ),
                  child: Text(
                      "$score",
                      style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: scoreColor
                      )
                  ),
                ),
              ),
            );
          }),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}