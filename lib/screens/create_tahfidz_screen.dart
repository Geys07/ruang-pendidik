import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/tahfidz_detail_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/widgets/student_avatar.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:ruangpendidik/models/surah_model.dart';

class CreateTahfidzScreen extends StatefulWidget {
  final Kelas kelas;
  const CreateTahfidzScreen({super.key, required this.kelas});

  @override
  State<CreateTahfidzScreen> createState() => _CreateTahfidzScreenState();
}

class _CreateTahfidzScreenState extends State<CreateTahfidzScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  bool _isSavingAll = false;
  List<Student> _students = [];

  final Map<String, String> _selectedSurah = {};
  final Map<String, TextEditingController> _ayatCtrls = {};
  final Map<String, TextEditingController> _catatanCtrls = {};
  final Map<String, String> _keteranganValues = {};

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    try {
      final res = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final students = (res as List).map((data) => Student.fromSupabase(data)).toList();

      setState(() {
        _students = students;
        for (var s in students) {
          _selectedSurah[s.id] = surahList.first.name; // Default
          _ayatCtrls[s.id] = TextEditingController();
          _catatanCtrls[s.id] = TextEditingController();
          _keteranganValues[s.id] = 'L';
        }
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSavingAll = true);
    Map<String, dynamic> results = {};

    for (var s in _students) {
      results[s.id] = {
        'surah_name': _selectedSurah[s.id],
        'ayat': _ayatCtrls[s.id]?.text ?? '',
        'note': _catatanCtrls[s.id]?.text ?? '',
        'keterangan': _keteranganValues[s.id] ?? 'L',
      };
    }

    try {
      final response = await supabase.from('assessments').insert({
        'title': 'Penilaian Tahfidz',
        'mapel': 'Tahfidz',
        'type': 'Tahfidz',
        'date': _selectedDate.toIso8601String(),
        'results': results,
        'user_id': supabase.auth.currentUser!.id,
        'class_id': widget.kelas.id,
      }).select().single();

      final newId = response['id'].toString();

      if(mounted) {
        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => TahfidzDetailScreen(assessmentId: newId)));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data Tahfidz Disimpan'), backgroundColor: Colors.green));
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      setState(() => _isSavingAll = false);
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
        title: const Text("Penilaian Tahfidz", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // CARD TANGGAL
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text("Tanggal Penilaian", style: TextStyle(color: Colors.grey, fontSize: 12)),
                Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
              ]),
              IconButton(onPressed: _selectDate, icon: const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary), style: IconButton.styleFrom(backgroundColor: PastelTheme.cardBlue))
            ]),
          ),
          const SizedBox(height: 24),
          ..._students.map((student) => _buildStudentCard(student)),
          const SizedBox(height: 80),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(width: double.infinity, height: 55, child: ElevatedButton(onPressed: _isSavingAll ? null : _save, style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5), child: _isSavingAll ? const CircularProgressIndicator(color: Colors.white) : const Text("SIMPAN SEMUA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)))),
      ),
    );
  }

  Widget _buildStudentCard(Student s) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [StudentAvatar(student: s, radius: 24), const SizedBox(width: 16), Text(s.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PastelTheme.textDark))]),
        const SizedBox(height: 20),
        DropdownSearch<Surah>(
          items: surahList,
          itemAsString: (Surah surah) => "${surah.id}. ${surah.name}",
          selectedItem: surahList.firstWhere((e) => e.name == _selectedSurah[s.id], orElse: () => surahList.first),
          onChanged: (val) => setState(() => _selectedSurah[s.id] = val!.name),
          dropdownDecoratorProps: DropDownDecoratorProps(dropdownSearchDecoration: PastelTheme.inputDecoration("Surah", icon: Icons.menu_book_rounded)),
          popupProps: const PopupProps.menu(showSearchBox: true),
        ),
        const SizedBox(height: 12),
        TextFormField(controller: _ayatCtrls[s.id], decoration: PastelTheme.inputDecoration("Ayat", icon: Icons.format_list_numbered_rounded)),
        const SizedBox(height: 12),
        TextFormField(controller: _catatanCtrls[s.id], decoration: PastelTheme.inputDecoration("Catatan", icon: Icons.note_alt_outlined)),
        const SizedBox(height: 16),
        Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(16)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Keterangan:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)), Row(children: [_buildRadio(s.id, "L"), const Text("L"), const SizedBox(width: 16), _buildRadio(s.id, "L-"), const Text("L-")])])),
      ]),
    );
  }

  Widget _buildRadio(String studentId, String val) {
    return Radio<String>(value: val, groupValue: _keteranganValues[studentId], activeColor: PastelTheme.primary, onChanged: (v) => setState(() => _keteranganValues[studentId] = v!));
  }
}