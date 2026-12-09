import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
// Note: StudentAvatar is imported but not explicitly used in this snippet,
// so the import line is kept for compatibility if it were used.

class EditAssessmentScreen extends StatefulWidget {
  final String assessmentId;

  const EditAssessmentScreen({super.key, required this.assessmentId});

  @override
  State<EditAssessmentScreen> createState() => _EditAssessmentScreenState();
}

class _EditAssessmentScreenState extends State<EditAssessmentScreen> {
  bool _isLoading = true;
  // ignore: unused_field
  Map<String, dynamic>? _assessment;
  List<Student> _students = [];
  Map<String, TextEditingController> _scoreControllers = {};

  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  String? _selectedMapel;
  List<String> _mapels = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _dateController.dispose();
    _scoreControllers.values.forEach((c) => c.dispose());
    super.dispose();
  }

  Future<void> _fetchData() async {
    try {
      // 1. Ambil detail assessment
      final res = await supabase
          .from('assessments')
          .select()
          .eq('id', widget.assessmentId) // FIX 1: Panggil eq sebelum single()
          .single();

      final classId = res['class_id'];

      // A. Ambil Nama Kelas dari tabel 'classes' menggunakan classId
      final classRes = await supabase
          .from('classes')
          .select('name')
          .eq('id', classId) // FIX 2: Panggil eq sebelum single()
          .single();

      final className = classRes['name'];

      // 2. Ambil daftar mata pelajaran (Mapel)
      final mapelRes = await supabase.from('subjects').select('name').order('name');
      final mapels = (mapelRes as List).map((e) => e['name'] as String).toList();


      // 3. Ambil data siswa di kelas terkait menggunakan class_name
      final studentsRes = await supabase
          .from('students')
          .select()
          .eq('class_name', className)
          .order('name');

      final students = (studentsRes as List).map((e) => Student.fromSupabase(e)).toList();
      Map<String, dynamic> currentResults = res['results'] ?? {};

      // Inisialisasi controller nilai
      for (var s in students) {
        final initialScore = currentResults[s.id]?.toString() ?? '';
        _scoreControllers[s.id] = TextEditingController(text: initialScore);
      }

      if (mounted) {
        setState(() {
          _assessment = res;
          _students = students;
          _mapels = mapels;
          _titleController.text = res['title'] ?? '';
          _selectedMapel = res['mapel'];

          if (res['date'] != null) {
            _dateController.text = res['date'];
          } else {
            _dateController.text = DateFormat('yyyy-MM-dd').format(DateTime.now());
          }

          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error memuat data: $e')));
      }
    }
  }

  Future<void> _saveAssessment() async {
    setState(() => _isLoading = true);
    Map<String, dynamic> newResults = {};
    _students.forEach((s) {
      final scoreText = _scoreControllers[s.id]?.text.trim();
      if (scoreText != null && scoreText.isNotEmpty) {
        // Coba konversi ke angka
        try {
          final numValue = num.parse(scoreText);
          newResults[s.id] = numValue.toInt() == numValue ? numValue.toInt() : numValue.toDouble();
        } catch (_) {
          newResults[s.id] = scoreText;
        }
      } else {
        newResults[s.id] = '-';
      }
    });

    try {
      await supabase
          .from('assessments')
          .update({
        'title': _titleController.text,
        'mapel': _selectedMapel,
        'date': _dateController.text,
        'results': newResults,
      })
          .eq('id', widget.assessmentId);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nilai berhasil diperbarui!')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_dateController.text) ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      setState(() {
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  void _showMapelPicker() {
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => ListView.builder(
      itemCount: _mapels.length,
      itemBuilder: (_, i) => ListTile(title: Text(_mapels[i]), onTap: () {
        setState(() => _selectedMapel = _mapels[i]); Navigator.pop(context);
      }),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Edit Nilai', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.black),
            onPressed: () => Navigator.pop(context)
        ),
        actions: [
          TextButton(
            onPressed: _isLoading ? null : _saveAssessment,
            child: const Text("Simpan", style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // Form fields (Title)
          TextFormField(
            controller: _titleController,
            decoration: const InputDecoration(
              labelText: "Judul Penilaian",
              border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
            ),
          ),
          const SizedBox(height: 16),
          // Form fields (Mapel)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.book_rounded),
            title: Text(_selectedMapel ?? "Pilih Mata Pelajaran"),
            onTap: _showMapelPicker,
            trailing: const Icon(Icons.arrow_drop_down),
          ),
          const Divider(),
          // Form fields (Date)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_rounded),
            title: Text(_dateController.text.isNotEmpty
                ? DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.parse(_dateController.text))
                : "Pilih Tanggal Penilaian"),
            onTap: () => _selectDate(context),
            trailing: const Icon(Icons.edit_calendar_rounded),
          ),
          const Divider(),

          const SizedBox(height: 24),
          const Text("Input Nilai Siswa", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
          const SizedBox(height: 12),

          // List Nilai Siswa with TextFields
          ..._students.map((s) {
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [PastelTheme.shadow],
              ),
              child: ListTile(
                leading: const Icon(Icons.person_rounded),
                title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w500)),
                trailing: SizedBox(
                  width: 70,
                  child: TextFormField(
                    controller: _scoreControllers[s.id],
                    keyboardType: TextInputType.number,
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      hintText: "Nilai",
                      border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(8))),
                      contentPadding: const EdgeInsets.all(8),
                      isDense: true,
                      fillColor: PastelTheme.bg,
                      filled: true,
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}