import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/surah_model.dart';
import 'package:dropdown_search/dropdown_search.dart';

class EditPeriodicTahfidzScreen extends StatefulWidget {
  final Map<String, dynamic> assessmentData;
  final Kelas kelas;

  const EditPeriodicTahfidzScreen({
    super.key,
    required this.assessmentData,
    required this.kelas,
  });

  @override
  State<EditPeriodicTahfidzScreen> createState() => _EditPeriodicTahfidzScreenState();
}

class _EditPeriodicTahfidzScreenState extends State<EditPeriodicTahfidzScreen> {
  final _titleController = TextEditingController();
  late DateTime _selectedDate;

  List<Student> _students = [];
  Map<String, Map<String, dynamic>> _controllers = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  Future<void> _initializeData() async {
    _titleController.text = widget.assessmentData['title'];
    _selectedDate = DateTime.parse(widget.assessmentData['date']);

    try {
      // Ambil Siswa (Gunakan class_name)
      final response = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final students = (response as List).map((data) => Student.fromSupabase(data)).toList();
      final existingResults = widget.assessmentData['results'] as Map<String, dynamic>;

      final newControllers = <String, Map<String, dynamic>>{};

      for (var s in students) {
        final res = existingResults[s.id] as Map<String, dynamic>? ?? {};

        String savedSurahName = res['surah_name'] ?? '';
        Surah? selectedSurah;
        if (savedSurahName.isNotEmpty) {
          try {
            selectedSurah = surahList.firstWhere((element) => element.name == savedSurahName);
          } catch (_) {
            selectedSurah = surahList.first;
          }
        } else {
          selectedSurah = surahList.isNotEmpty ? surahList.first : null;
        }

        newControllers[s.id] = {
          'makhraj': TextEditingController(text: (res['makhraj'] ?? 0).toString()),
          'tajwid': TextEditingController(text: (res['tajwid'] ?? 0).toString()),
          'hafalan': TextEditingController(text: (res['hafalan'] ?? 0).toString()),
          'rata_rata': TextEditingController(text: (res['rata_rata'] ?? 0).toString()),
          'ayat': TextEditingController(text: (res['ayat'] ?? '').toString()),
          'surah': selectedSurah,
        };

        void listener() => _calculateAverage(s.id, newControllers);
        (newControllers[s.id]!['makhraj'] as TextEditingController).addListener(listener);
        (newControllers[s.id]!['tajwid'] as TextEditingController).addListener(listener);
        (newControllers[s.id]!['hafalan'] as TextEditingController).addListener(listener);
      }

      setState(() {
        _students = students;
        _controllers = newControllers;
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  void _calculateAverage(String studentId, Map<String, Map<String, dynamic>> ctrls) {
    final makhraj = double.tryParse((ctrls[studentId]!['makhraj'] as TextEditingController).text) ?? 0;
    final hafalan = double.tryParse((ctrls[studentId]!['hafalan'] as TextEditingController).text) ?? 0;
    final tajwid = double.tryParse((ctrls[studentId]!['tajwid'] as TextEditingController).text) ?? 0;

    double totalScore = makhraj + hafalan;
    int divisor = 2;
    if (tajwid > 0) { totalScore += tajwid; divisor++; }

    final average = (divisor > 0) ? totalScore / divisor : 0;
    (ctrls[studentId]!['rata_rata'] as TextEditingController).text = average.toStringAsFixed(1);
  }

  Future<void> _update() async {
    setState(() => _isLoading = true);
    Map<String, dynamic> results = {};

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

    try {
      await supabase.from('assessments').update({
        'title': _titleController.text,
        'date': _selectedDate.toIso8601String(),
        'results': results,
      }).eq('id', widget.assessmentData['id']);

      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data Tahfidz diperbarui')));
        Navigator.pop(context, true);
      }
    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal update: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Edit Periodik Tahfidz', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF0F4F8), elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Judul
          Card(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Judul', border: InputBorder.none)),
          )),
          const SizedBox(height: 16),
          // Tanggal
          Card(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), child: ListTile(
            leading: const Icon(Icons.calendar_today), title: const Text("Tanggal"),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(DateFormat('d MMM y').format(_selectedDate)), const Icon(Icons.arrow_forward_ios, size: 14)]),
            onTap: () async {
              final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
              if(picked != null) setState(() => _selectedDate = picked);
            },
          )),
          const SizedBox(height: 16),

          // List Siswa
          ..._students.map((s) {
            final c = _controllers[s.id]!;
            return Card(
              color: Colors.white, margin: const EdgeInsets.only(bottom: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 12),
                    Row(children: [
                      Expanded(child: _buildField(c['makhraj']!, 'Makhraj', isNumber: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildField(c['tajwid']!, 'Tajwid', isNumber: true)),
                      const SizedBox(width: 8),
                      Expanded(child: _buildField(c['hafalan']!, 'Hafalan', isNumber: true)),
                    ]),
                    const SizedBox(height: 12),
                    TextField(
                      controller: c['rata_rata'],
                      readOnly: true,
                      textAlign: TextAlign.center,
                      decoration: InputDecoration(labelText: "Rata-rata", filled: true, fillColor: Colors.grey[100], border: OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
                    ),
                    const SizedBox(height: 12),
                    const Text("Capaian Akhir", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 8),
                    // Dropdown Surah
                    DropdownSearch<Surah>(
                      items: surahList,
                      selectedItem: c['surah'] as Surah?,
                      itemAsString: (Surah s) => '${s.id}. ${s.name}',
                      onChanged: (Surah? newValue) {
                        if (newValue != null) setState(() => c['surah'] = newValue);
                      },
                      popupProps: const PopupProps.menu(showSearchBox: true),
                      dropdownDecoratorProps: const DropDownDecoratorProps(dropdownSearchDecoration: InputDecoration(labelText: 'Surah', border: OutlineInputBorder())),
                    ),
                    const SizedBox(height: 8),
                    _buildField(c['ayat']!, 'Ayat'),
                  ],
                ),
              ),
            );
          })
        ],
      ),
      // FIX: Wrap dengan SafeArea untuk menghindari tabrakan navbar
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: ElevatedButton(
              onPressed: _update,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.symmetric(vertical: 16)),
              child: const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
          ),
        ),
      ),
    );
  }

  Widget _buildField(TextEditingController ctrl, String label, {bool isNumber = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      textAlign: TextAlign.center,
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8)),
    );
  }
}