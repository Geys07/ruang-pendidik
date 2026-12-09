import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/periodic_tahsin_detail_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Import Avatar

class PeriodicTahsinAssessmentScreen extends StatefulWidget {
  final Kelas kelas;
  final String periodicTitle;
  const PeriodicTahsinAssessmentScreen({super.key, required this.kelas, required this.periodicTitle});

  @override
  _PeriodicTahsinAssessmentScreenState createState() => _PeriodicTahsinAssessmentScreenState();
}

class _PeriodicTahsinAssessmentScreenState extends State<PeriodicTahsinAssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();

  // Map Controller: studentId -> { 'makhraj': Ctrl, ... }
  Map<String, Map<String, TextEditingController>> _controllers = {};
  List<Student> _students = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  @override
  void dispose() {
    _controllers.values.forEach((map) {
      map.values.forEach((controller) {
        controller.dispose();
      });
    });
    super.dispose();
  }

  // --- LOGIKA RATA-RATA (TAHSIN) ---
  // Wajib: Makhraj, Kelancaran
  // Opsional: Tajwid, Ghorib
  void _calculateAverage(String studentId) {
    final makhraj = double.tryParse(_controllers[studentId]!['makhraj']!.text) ?? 0;
    final kelancaran = double.tryParse(_controllers[studentId]!['kelancaran']!.text) ?? 0;
    final tajwid = double.tryParse(_controllers[studentId]!['tajwid']!.text) ?? 0;
    final ghorib = double.tryParse(_controllers[studentId]!['ghorib']!.text) ?? 0;

    double totalScore = makhraj + kelancaran;
    int divisor = 2;

    if (tajwid > 0) {
      totalScore += tajwid;
      divisor++;
    }
    if (ghorib > 0) {
      totalScore += ghorib;
      divisor++;
    }

    final average = (divisor > 0) ? totalScore / divisor : 0;
    _controllers[studentId]!['rata_rata']!.text = average.toStringAsFixed(1);
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final response = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final students = (response as List).map((data) => Student.fromSupabase(data)).toList();
      final newControllers = <String, Map<String, TextEditingController>>{};

      for (var student in students) {
        newControllers[student.id] = {
          'makhraj': TextEditingController(text: '0'),
          'kelancaran': TextEditingController(text: '0'),
          'tajwid': TextEditingController(text: '0'),
          'ghorib': TextEditingController(text: '0'),
          'rata_rata': TextEditingController(text: '0.0'),
          'buku': TextEditingController(),
          'halaman': TextEditingController(),
        };

        void listener() => setState(() => _calculateAverage(student.id));

        newControllers[student.id]!['makhraj']!.addListener(listener);
        newControllers[student.id]!['kelancaran']!.addListener(listener);
        newControllers[student.id]!['tajwid']!.addListener(listener);
        newControllers[student.id]!['ghorib']!.addListener(listener);
      }

      setState(() {
        _students = students;
        _controllers = newControllers;
        _isLoading = false;
      });

    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAssessment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final results = <String, dynamic>{};
      for (var student in _students) {
        results[student.id] = {
          'makhraj': double.tryParse(_controllers[student.id]!['makhraj']!.text) ?? 0,
          'kelancaran': double.tryParse(_controllers[student.id]!['kelancaran']!.text) ?? 0,
          'tajwid': double.tryParse(_controllers[student.id]!['tajwid']!.text) ?? 0,
          'ghorib': double.tryParse(_controllers[student.id]!['ghorib']!.text) ?? 0,
          'rata_rata': double.tryParse(_controllers[student.id]!['rata_rata']!.text) ?? 0,
          'buku': _controllers[student.id]!['buku']!.text,
          'halaman': _controllers[student.id]!['halaman']!.text,
        };
      }

      final response = await supabase.from('assessments').insert({
        'title': widget.periodicTitle,
        'mapel': 'Tahsin',
        'type': 'Periodik',
        'date': _selectedDate.toIso8601String(),
        'results': results,
        'user_id': supabase.auth.currentUser!.id,
        'class_id': widget.kelas.id,
      }).select().single();

      final newId = response['id'].toString();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Penilaian berhasil disimpan'), backgroundColor: Colors.green));
        Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (_) => PeriodicTahsinDetailScreen(assessmentId: newId))
        );
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _selectDate() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
        builder: (context, child) {
          return Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: PastelTheme.primary)), child: child!);
        }
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: Text(widget.periodicTitle, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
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
            // CARD TANGGAL
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text("Tanggal Penilaian", style: TextStyle(color: Colors.grey, fontSize: 12)),
                    Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
                  ]),
                  IconButton(
                    onPressed: _selectDate,
                    icon: const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary),
                    style: IconButton.styleFrom(backgroundColor: PastelTheme.cardBlue),
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // LIST SISWA
            ..._students.map((student) => _buildStudentCard(student)),
            const SizedBox(height: 80),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity, height: 55,
          child: ElevatedButton(
            onPressed: _isSaving ? null : _saveAssessment,
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
            child: _isSaving
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('SIMPAN SEMUA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentCard(Student student) {
    final c = _controllers[student.id]!;
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Nama
          Row(children: [
            StudentAvatar(student: student, radius: 24),
            const SizedBox(width: 16),
            Text(student.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
          ]),
          const SizedBox(height: 20),

          // Input Nilai (Baris 1)
          Row(children: [
            Expanded(child: _buildScoreField(c['makhraj']!, 'Makhraj')),
            const SizedBox(width: 8),
            Expanded(child: _buildScoreField(c['tajwid']!, 'Tajwid')),
          ]),
          const SizedBox(height: 12),

          // Input Nilai (Baris 2)
          Row(children: [
            Expanded(child: _buildScoreField(c['kelancaran']!, 'Kelancaran')),
            const SizedBox(width: 8),
            Expanded(child: _buildScoreField(c['ghorib']!, 'Ghorib')),
          ]),

          const SizedBox(height: 16),
          // Rata-rata (Read Only)
          TextFormField(
            controller: c['rata_rata'],
            readOnly: true,
            textAlign: TextAlign.center,
            decoration: PastelTheme.inputDecoration("Rata-rata").copyWith(fillColor: PastelTheme.bg),
          ),

          const SizedBox(height: 16),
          const Text("Capaian Akhir", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
          const SizedBox(height: 8),

          // Input Capaian
          Row(children: [
            Expanded(child: _buildTextField(c['buku']!, 'Jilid/Buku')),
            const SizedBox(width: 8),
            Expanded(child: _buildTextField(c['halaman']!, 'Halaman')),
          ]),
        ],
      ),
    );
  }

  Widget _buildScoreField(TextEditingController ctrl, String label) {
    return TextFormField(
      controller: ctrl,
      textAlign: TextAlign.center,
      keyboardType: TextInputType.number,
      decoration: PastelTheme.inputDecoration(label).copyWith(contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8)),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label) {
    return TextFormField(
      controller: ctrl,
      textAlign: TextAlign.center,
      decoration: PastelTheme.inputDecoration(label).copyWith(contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8)),
    );
  }
}