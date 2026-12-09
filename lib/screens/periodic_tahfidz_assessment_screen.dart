import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/surah_model.dart';
import 'package:ruangpendidik/screens/periodic_tahfidz_detail_screen.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Import Avatar

class PeriodicTahfidzAssessmentScreen extends StatefulWidget {
  final Kelas kelas;
  final String periodicTitle;
  const PeriodicTahfidzAssessmentScreen({super.key, required this.kelas, required this.periodicTitle});

  @override
  _PeriodicTahfidzAssessmentScreenState createState() => _PeriodicTahfidzAssessmentScreenState();
}

class _PeriodicTahfidzAssessmentScreenState extends State<PeriodicTahfidzAssessmentScreen> {
  final _formKey = GlobalKey<FormState>();
  DateTime _selectedDate = DateTime.now();

  // Controller Map: studentId -> { 'makhraj': Ctrl, 'surah': SurahObj, ... }
  Map<String, Map<String, dynamic>> _controllers = {};
  List<Student> _students = [];
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _fetchStudents();
  }

  // --- LOGIKA RATA-RATA (TAHFIDZ) ---
  // Wajib: Makhraj, Hafalan. Opsional: Tajwid
  void _calculateAverage(String studentId) {
    final ctrls = _controllers[studentId]!;
    final m = double.tryParse((ctrls['makhraj'] as TextEditingController).text) ?? 0;
    final h = double.tryParse((ctrls['hafalan'] as TextEditingController).text) ?? 0;
    final t = double.tryParse((ctrls['tajwid'] as TextEditingController).text) ?? 0;

    double total = m + h;
    int div = 2;

    if (t > 0) {
      total += t;
      div++;
    }

    final avg = (div > 0) ? total / div : 0;
    (ctrls['rata_rata'] as TextEditingController).text = avg.toStringAsFixed(1);
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final res = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final studs = (res as List).map((d) => Student.fromSupabase(d)).toList();

      final newCtrls = <String, Map<String, dynamic>>{};

      for (var s in studs) {
        newCtrls[s.id] = {
          'makhraj': TextEditingController(text: '0'),
          'tajwid': TextEditingController(text: '0'),
          'hafalan': TextEditingController(text: '0'),
          'rata_rata': TextEditingController(text: '0.0'),
          'ayat': TextEditingController(),
          'surah': surahList.isNotEmpty ? surahList.first : null, // Default
        };

        void listener() => setState(() => _calculateAverage(s.id));
        (newCtrls[s.id]!['makhraj'] as TextEditingController).addListener(listener);
        (newCtrls[s.id]!['tajwid'] as TextEditingController).addListener(listener);
        (newCtrls[s.id]!['hafalan'] as TextEditingController).addListener(listener);
      }

      setState(() { _students = studs; _controllers = newCtrls; _isLoading = false; });
    } catch (e) { if(mounted) setState(() => _isLoading = false); }
  }

  Future<void> _saveAssessment() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final results = <String, dynamic>{};
      for (var s in _students) {
        final c = _controllers[s.id]!;
        final surah = c['surah'] as Surah?;

        results[s.id] = {
          'makhraj': double.tryParse((c['makhraj'] as TextEditingController).text) ?? 0,
          'tajwid': double.tryParse((c['tajwid'] as TextEditingController).text) ?? 0,
          'hafalan': double.tryParse((c['hafalan'] as TextEditingController).text) ?? 0,
          'rata_rata': double.tryParse((c['rata_rata'] as TextEditingController).text) ?? 0,
          'surah_name': surah?.name ?? '',
          'ayat': (c['ayat'] as TextEditingController).text,
        };
      }

      final response = await supabase.from('assessments').insert({
        'title': widget.periodicTitle,
        'mapel': 'Tahfidz',
        'type': 'Periodik',
        'date': _selectedDate.toIso8601String(),
        'results': results,
        'user_id': supabase.auth.currentUser!.id,
        'class_id': widget.kelas.id,
      }).select().single();

      final newId = response['id'].toString();

      if (mounted) {
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => PeriodicTahfidzDetailScreen(assessmentId: newId)));
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data Tahfidz Disimpan'), backgroundColor: Colors.green));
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
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : Form(
        key: _formKey,
        child: ListView(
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
                IconButton(
                    icon: const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary),
                    style: IconButton.styleFrom(backgroundColor: PastelTheme.cardBlue),
                    onPressed: _selectDate
                )
              ]),
            ),
            const SizedBox(height: 24),

            // LIST SISWA
            ..._students.map((s) {
              final c = _controllers[s.id]!;
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    StudentAvatar(student: s, radius: 24),
                    const SizedBox(width: 16),
                    Text(s.name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PastelTheme.textDark))
                  ]),
                  const SizedBox(height: 20),

                  Row(children: [
                    Expanded(child: _buildScoreField(c['makhraj'], 'Makhraj')), const SizedBox(width: 8),
                    Expanded(child: _buildScoreField(c['tajwid'], 'Tajwid')), const SizedBox(width: 8),
                    Expanded(child: _buildScoreField(c['hafalan'], 'Hafalan')),
                  ]),
                  const SizedBox(height: 16),

                  TextFormField(
                      controller: c['rata_rata'],
                      readOnly: true,
                      textAlign: TextAlign.center,
                      decoration: PastelTheme.inputDecoration("Rata-rata").copyWith(fillColor: PastelTheme.bg)
                  ),
                  const SizedBox(height: 16),

                  const Text("Capaian Akhir", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                  const SizedBox(height: 8),

                  // Dropdown Surah
                  DropdownSearch<Surah>(
                    items: surahList,
                    itemAsString: (s) => "${s.id}. ${s.name}",
                    selectedItem: c['surah'],
                    onChanged: (v) => setState(() => c['surah'] = v),
                    dropdownDecoratorProps: DropDownDecoratorProps(
                        dropdownSearchDecoration: PastelTheme.inputDecoration("Pilih Surah", icon: Icons.menu_book_rounded)
                    ),
                    popupProps: const PopupProps.menu(showSearchBox: true),
                  ),
                  const SizedBox(height: 12),

                  _buildScoreField(c['ayat'], 'Ayat', isNumber: false),
                ]),
              );
            }),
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
                    : const Text("SIMPAN SEMUA", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16))
            )
        ),
      ),
    );
  }

  Widget _buildScoreField(TextEditingController ctrl, String label, {bool isNumber = true}) {
    return TextFormField(
      controller: ctrl,
      textAlign: TextAlign.center,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: PastelTheme.inputDecoration(label).copyWith(contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8)),
    );
  }
}