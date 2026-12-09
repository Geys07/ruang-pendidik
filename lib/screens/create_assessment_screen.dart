import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart'; // Import supabase client
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/assessment_detail_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Import Avatar

class CreateAssessmentScreen extends StatefulWidget {
  final Kelas kelas;
  final String? periodicTitle;
  const CreateAssessmentScreen({super.key, required this.kelas, this.periodicTitle});

  @override
  // ignore: library_private_types_in_public_api
  _CreateAssessmentScreenState createState() => _CreateAssessmentScreenState();
}

class _CreateAssessmentScreenState extends State<CreateAssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();

  String? _selectedMapel;
  DateTime _selectedDate = DateTime.now();
  Map<String, TextEditingController> _scoreControllers = {};

  List<Student> _students = [];
  List<String> _mapelList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.periodicTitle != null) {
      _titleController.text = widget.periodicTitle!;
    }
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      // 1. Fetch Siswa
      final studentRes = await supabase.from('students')
          .select().eq('class_name', widget.kelas.name).order('name');
      final students = (studentRes as List).map((data) => Student.fromSupabase(data)).toList();

      // 2. Fetch Mapel
      final mapelRes = await supabase.from('subjects')
          .select('name').eq('user_id', userId).order('name');
      final mapels = (mapelRes as List).map((e) => e['name'] as String).toList();

      if (mounted) {
        setState(() {
          _students = students;
          _mapelList = mapels;
          // Inisialisasi controller untuk setiap siswa
          _scoreControllers = { for (var s in students) s.id : TextEditingController(text: '') };
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    for (var c in _scoreControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _saveAssessment() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMapel == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih mata pelajaran dulu')));
      return;
    }

    setState(() => _isLoading = true);

    try {
      final scores = <String, int>{};
      _scoreControllers.forEach((studentId, controller) {
        // Jika kosong, anggap 0.
        scores[studentId] = int.tryParse(controller.text) ?? 0;
      });

      final response = await supabase.from('assessments').insert({
        'title': _titleController.text,
        'mapel': _selectedMapel,
        'type': widget.periodicTitle != null ? 'Periodik' : 'Mapel Umum',
        'date': _selectedDate.toIso8601String(),
        'results': scores,
        'user_id': supabase.auth.currentUser!.id,
        'class_id': widget.kelas.id,
      }).select().single();

      final newAssessmentId = response['id'].toString();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Penilaian disimpan'), backgroundColor: Colors.green));
        // FIX: Menggunakan parameter assessmentId
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => AssessmentDetailScreen(assessmentId: newAssessmentId)),
        );
      }

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e'), backgroundColor: Colors.red));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _pickDate() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030)
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    final isPeriodic = widget.periodicTitle != null;

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: Text(isPeriodic ? 'Input Nilai Periodik' : 'Input Nilai Harian', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.of(context).pop()),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // 1. CARD INFORMASI PENILAIAN
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Informasi Penilaian", style: TextStyle(color: PastelTheme.textGrey, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 16),

                  // Input Judul
                  TextFormField(
                    controller: _titleController,
                    readOnly: isPeriodic, // Readonly jika periodik karena judul dari parent
                    decoration: PastelTheme.inputDecoration("Judul Penilaian", icon: Icons.title_rounded),
                    validator: (val) => val!.isEmpty ? 'Wajib diisi' : null,
                  ),
                  const SizedBox(height: 16),

                  // Dropdown Mapel
                  DropdownButtonFormField<String>(
                    value: _selectedMapel,
                    decoration: PastelTheme.inputDecoration("Mata Pelajaran", icon: Icons.book_rounded),
                    items: _mapelList.map((m) => DropdownMenuItem(value: m, child: Text(m))).toList(),
                    onChanged: (val) => setState(() => _selectedMapel = val),
                  ),
                  const SizedBox(height: 16),

                  // Date Picker
                  InkWell(
                    onTap: _pickDate,
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                      decoration: BoxDecoration(
                          color: PastelTheme.cardBlue,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: Colors.blue.shade100)
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary),
                          const SizedBox(width: 12),
                          Text("Tanggal: ", style: TextStyle(color: Colors.blue.shade700)),
                          Text(DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate), style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue.shade900)),
                        ],
                      ),
                    ),
                  )
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text("Daftar Siswa", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 12),

            // 2. LIST INPUT NILAI SISWA
            ..._students.map((student) => _buildStudentInputCard(student)),

            const SizedBox(height: 80), // Spacer untuk FAB
          ],
        ),
      ),

      // TOMBOL SIMPAN MELAYANG
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveAssessment,
            style: ElevatedButton.styleFrom(
              backgroundColor: PastelTheme.primary,
              shape: const StadiumBorder(),
              elevation: 8,
              shadowColor: PastelTheme.primary.withOpacity(0.5),
            ),
            child: _isLoading
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('SIMPAN NILAI', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentInputCard(Student student) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.grey.shade200)
      ),
      child: Row(
        children: [
          StudentAvatar(student: student, radius: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                Text("#${student.id}", style: TextStyle(color: Colors.grey[400], fontSize: 12)),
              ],
            ),
          ),
          // Input Nilai (Kotak Kecil)
          Container(
            width: 80,
            decoration: BoxDecoration(
              color: PastelTheme.bg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: TextFormField(
              controller: _scoreControllers[student.id],
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: PastelTheme.textDark),
              decoration: const InputDecoration(
                hintText: "0",
                hintStyle: TextStyle(color: Colors.grey),
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          )
        ],
      ),
    );
  }
}