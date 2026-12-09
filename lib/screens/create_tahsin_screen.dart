import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/tahsin_detail_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Import Avatar

class CreateTahsinScreen extends StatefulWidget {
  final Kelas kelas;
  const CreateTahsinScreen({super.key, required this.kelas});

  @override
  State<CreateTahsinScreen> createState() => _CreateTahsinScreenState();
}

class _CreateTahsinScreenState extends State<CreateTahsinScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();

  Map<String, TextEditingController> _bukuControllers = {};
  Map<String, TextEditingController> _halamanControllers = {};
  Map<String, TextEditingController> _notesControllers = {};
  Map<String, String> _keteranganLulus = {};

  List<Student> _students = [];
  bool _isLoading = true;
  bool _isSavingAll = false;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final response = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final students = (response as List).map((data) => Student.fromSupabase(data)).toList();

      setState(() {
        _students = students;
        _bukuControllers = { for (var s in students) s.id: TextEditingController() };
        _halamanControllers = { for (var s in students) s.id: TextEditingController() };
        _notesControllers = { for (var s in students) s.id: TextEditingController() };
        _keteranganLulus = { for (var s in students) s.id: 'L' };
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAllAssessments() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSavingAll = true);
    try {
      final results = <String, dynamic>{};
      for (var student in _students) {
        results[student.id] = {
          'buku': _bukuControllers[student.id]!.text,
          'halaman': _halamanControllers[student.id]!.text,
          'note': _notesControllers[student.id]!.text,
          'keterangan': _keteranganLulus[student.id],
        };
      }

      final response = await supabase.from('assessments').insert({
        'title': 'Penilaian Tahsin',
        'mapel': 'Tahsin',
        'type': 'Tahsin',
        'date': _selectedDate.toIso8601String(),
        'results': results,
        'user_id': supabase.auth.currentUser!.id,
        'class_id': widget.kelas.id,
      }).select().single();

      final newId = response['id'].toString();

      if (mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TahsinDetailScreen(assessmentId: newId)));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data berhasil disimpan'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _isSavingAll = false);
    }
  }

  void _selectDate() async {
    final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Penilaian Tahsin', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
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
            onPressed: _isSavingAll ? null : _saveAllAssessments,
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
            child: _isSavingAll ? const CircularProgressIndicator(color: Colors.white) : const Text('SIMPAN SEMUA', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentCard(Student student) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            StudentAvatar(student: student, radius: 24),
            const SizedBox(width: 16),
            Text(student.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
          ]),
          const SizedBox(height: 20),
          Row(children: [
            Expanded(child: TextFormField(controller: _bukuControllers[student.id], decoration: PastelTheme.inputDecoration("Buku/Jilid"))),
            const SizedBox(width: 12),
            Expanded(child: TextFormField(controller: _halamanControllers[student.id], decoration: PastelTheme.inputDecoration("Halaman"), keyboardType: TextInputType.number)),
          ]),
          const SizedBox(height: 12),
          TextFormField(controller: _notesControllers[student.id], decoration: PastelTheme.inputDecoration("Catatan (Opsional)", icon: Icons.note_alt_outlined)),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(16)),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Keterangan:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                Row(children: [
                  _buildRadio('L', student), const Text("L"), const SizedBox(width: 16),
                  _buildRadio('L-', student), const Text("L-"),
                ])
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildRadio(String val, Student student) {
    return Radio<String>(
      value: val,
      groupValue: _keteranganLulus[student.id],
      activeColor: PastelTheme.primary,
      onChanged: (v) => setState(() => _keteranganLulus[student.id] = v!),
    );
  }
}