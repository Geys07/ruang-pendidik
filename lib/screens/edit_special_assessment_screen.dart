import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/surah_model.dart'; // Pastikan model Surah ada
import 'package:dropdown_search/dropdown_search.dart'; // Tambahkan package ini di pubspec.yaml jika belum

class EditSpecialAssessmentScreen extends StatefulWidget {
  final Map<String, dynamic> assessmentData; // Data lama dari DB
  final Kelas kelas;

  const EditSpecialAssessmentScreen({
    super.key,
    required this.assessmentData,
    required this.kelas,
  });

  @override
  State<EditSpecialAssessmentScreen> createState() => _EditSpecialAssessmentScreenState();
}

class _EditSpecialAssessmentScreenState extends State<EditSpecialAssessmentScreen> {
  final _titleController = TextEditingController();
  late DateTime _selectedDate;
  String _mapelType = ''; // 'Tahsin' atau 'Tahfidz'

  List<Student> _students = [];
  // Map Controller yang fleksibel (bisa simpan text ctrl atau object surah)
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
    _mapelType = widget.assessmentData['mapel']; // Tahsin / Tahfidz

    try {
      // 1. Ambil Siswa
      final response = await supabase
          .from('students')
          .select()
          .eq('class_name', widget.kelas.name)
          .order('name');

      final students = (response as List).map((data) => Student.fromSupabase(data)).toList();

      // 2. Ambil Data Nilai Lama
      final existingResults = widget.assessmentData['results'] as Map<String, dynamic>;

      // 3. Setup Controller
      final newControllers = <String, Map<String, dynamic>>{};

      for (var s in students) {
        final res = existingResults[s.id] as Map<String, dynamic>? ?? {};

        // Controller Dasar
        final ctrls = <String, dynamic>{
          'note': TextEditingController(text: (res['note'] ?? '').toString()),
          // Keterangan Lulus (String biasa, bukan controller)
          'keterangan': res['keterangan'] ?? 'L',
        };

        // Controller Khusus Tahsin
        if (_mapelType == 'Tahsin') {
          ctrls['buku'] = TextEditingController(text: (res['buku'] ?? '').toString());
          ctrls['halaman'] = TextEditingController(text: (res['halaman'] ?? '').toString());
        }
        // Controller Khusus Tahfidz
        else if (_mapelType == 'Tahfidz') {
          ctrls['ayat'] = TextEditingController(text: (res['ayat'] ?? '').toString());

          // Cari object Surah berdasarkan nama
          String savedSurahName = res['surah_name'] ?? '';
          Surah? selectedSurah;
          try {
            if (savedSurahName.isNotEmpty) {
              selectedSurah = surahList.firstWhere((e) => e.name == savedSurahName);
            } else {
              selectedSurah = surahList.isNotEmpty ? surahList.first : null;
            }
          } catch (_) {
            selectedSurah = surahList.isNotEmpty ? surahList.first : null;
          }
          ctrls['surah'] = selectedSurah;
        }

        newControllers[s.id] = ctrls;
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

  Future<void> _update() async {
    setState(() => _isLoading = true);

    Map<String, dynamic> results = {};

    for (var s in _students) {
      final c = _controllers[s.id]!;

      // Data Dasar
      Map<String, dynamic> studentRes = {
        'note': (c['note'] as TextEditingController).text,
        'keterangan': c['keterangan'],
      };

      // Data Khusus
      if (_mapelType == 'Tahsin') {
        studentRes['buku'] = (c['buku'] as TextEditingController).text;
        studentRes['halaman'] = (c['halaman'] as TextEditingController).text;
      } else if (_mapelType == 'Tahfidz') {
        studentRes['ayat'] = (c['ayat'] as TextEditingController).text;
        studentRes['surah_name'] = (c['surah'] as Surah?)?.name ?? '';
      }

      results[s.id] = studentRes;
    }

    try {
      await supabase.from('assessments').update({
        'title': _titleController.text,
        'date': _selectedDate.toIso8601String(),
        'results': results,
      }).eq('id', widget.assessmentData['id']);

      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data diperbarui')));
        Navigator.pop(context, true); // Sinyal sukses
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
        title: Text('Edit $_mapelType', style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF0F4F8), elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Judul & Tanggal
          Card(color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextFormField(controller: _titleController, decoration: const InputDecoration(labelText: 'Judul', border: OutlineInputBorder())),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_today), title: const Text("Tanggal"),
                  trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(DateFormat('d MMM y').format(_selectedDate)), const Icon(Icons.arrow_forward_ios, size: 14)]),
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030));
                    if(picked != null) setState(() => _selectedDate = picked);
                  },
                )
              ])
          ),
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

                    // INPUT KHUSUS BERDASARKAN TIPE
                    if (_mapelType == 'Tahsin') ...[
                      Row(children: [
                        Expanded(child: _buildTextField(c['buku'], 'Buku')),
                        const SizedBox(width: 8),
                        Expanded(child: _buildTextField(c['halaman'], 'Halaman', isNumber: true)),
                      ]),
                    ] else if (_mapelType == 'Tahfidz') ...[
                      DropdownSearch<Surah>(
                        items: surahList,
                        selectedItem: c['surah'] as Surah?,
                        itemAsString: (Surah s) => '${s.id}. ${s.name}',
                        onChanged: (v) => setState(() => c['surah'] = v),
                        dropdownDecoratorProps: const DropDownDecoratorProps(dropdownSearchDecoration: InputDecoration(labelText: "Surah", border: OutlineInputBorder())),
                        popupProps: const PopupProps.menu(showSearchBox: true),
                      ),
                      const SizedBox(height: 12),
                      _buildTextField(c['ayat'], 'Ayat'),
                    ],

                    const SizedBox(height: 12),
                    _buildTextField(c['note'], 'Catatan (Opsional)'),
                    const SizedBox(height: 12),

                    // RADIO BUTTON LULUS
                    Row(children: [
                      const Text("Ket: ", style: TextStyle(fontWeight: FontWeight.bold)),
                      _buildRadio(s.id, 'L', c),
                      const Text("L"),
                      const SizedBox(width: 16),
                      _buildRadio(s.id, 'L-', c),
                      const Text("L-"),
                    ])
                  ],
                ),
              ),
            );
          })
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: ElevatedButton(onPressed: _update, style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.symmetric(vertical: 16)), child: const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
      ),
    );
  }

  Widget _buildTextField(TextEditingController ctrl, String label, {bool isNumber = false}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: isNumber ? TextInputType.number : TextInputType.text,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12)),
    );
  }

  Widget _buildRadio(String id, String val, Map<String, dynamic> c) {
    return Radio<String>(
      value: val,
      groupValue: c['keterangan'],
      activeColor: Colors.blue,
      onChanged: (v) => setState(() => c['keterangan'] = v),
    );
  }
}