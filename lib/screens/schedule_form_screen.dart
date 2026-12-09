import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/schedule_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme

class ScheduleFormScreen extends StatefulWidget {
  final ScheduleModel? schedule;
  const ScheduleFormScreen({super.key, this.schedule});

  @override
  State<ScheduleFormScreen> createState() => _ScheduleFormScreenState();
}

class _ScheduleFormScreenState extends State<ScheduleFormScreen> {
  final _formKey = GlobalKey<FormState>();

  String? _selectedClass;
  String? _selectedSubject;
  String _selectedDay = 'Senin';
  TimeOfDay _startTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _endTime = const TimeOfDay(hour: 9, minute: 0);

  List<String> _classList = [];
  List<String> _subjectList = [];
  final List<String> _days = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _fetchDropdownData();
    if (widget.schedule != null) _initEditData();
  }

  void _initEditData() {
    _selectedClass = widget.schedule!.className;
    _selectedSubject = widget.schedule!.subjectName;
    _selectedDay = widget.schedule!.day;
    _startTime = _parseTime(widget.schedule!.startTime);
    _endTime = _parseTime(widget.schedule!.endTime);
  }

  TimeOfDay _parseTime(String time) {
    final parts = time.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  Future<void> _fetchDropdownData() async {
    try {
      final userId = supabase.auth.currentUser!.id;
      final classesRes = await supabase.from('classes').select('name').eq('user_id', userId);
      final subjectsRes = await supabase.from('subjects').select('name').eq('user_id', userId);

      if (mounted) {
        setState(() {
          _classList = (classesRes as List).map((e) => e['name'] as String).toList();
          _subjectList = (subjectsRes as List).map((e) => e['name'] as String).toList();
        });
      }
    } catch (_) {}
  }

  Future<void> _saveSchedule() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedClass == null || _selectedSubject == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kelas dan Mapel harus dipilih")));
      return;
    }

    setState(() => _isLoading = true);
    final String startStr = "${_startTime.hour.toString().padLeft(2, '0')}:${_startTime.minute.toString().padLeft(2, '0')}";
    final String endStr = "${_endTime.hour.toString().padLeft(2, '0')}:${_endTime.minute.toString().padLeft(2, '0')}";

    try {
      final data = {
        'user_id': supabase.auth.currentUser!.id,
        'class_name': _selectedClass,
        'subject_name': _selectedSubject,
        'day': _selectedDay,
        'start_time': startStr,
        'end_time': endStr,
      };

      if (widget.schedule != null) {
        await supabase.from('schedules').update(data).eq('id', widget.schedule!.id);
      } else {
        await supabase.from('schedules').insert(data);
      }

      if (mounted) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jadwal berhasil disimpan")));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal: $e")));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickTime(bool isStart) async {
    final picked = await showTimePicker(context: context, initialTime: isStart ? _startTime : _endTime);
    if (picked != null) setState(() { if (isStart) _startTime = picked; else _endTime = picked; });
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.schedule != null;
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: Text(isEdit ? "Edit Jadwal" : "Buat Jadwal", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // CARD UTAMA
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
              child: Column(
                children: [
                  DropdownButtonFormField<String>(
                    value: _classList.contains(_selectedClass) ? _selectedClass : null,
                    decoration: PastelTheme.inputDecoration("Pilih Kelas", icon: Icons.class_rounded),
                    items: _classList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _selectedClass = v),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: _subjectList.contains(_selectedSubject) ? _selectedSubject : null,
                    decoration: PastelTheme.inputDecoration("Pilih Mata Pelajaran", icon: Icons.book_rounded),
                    items: _subjectList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _selectedSubject = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            const Text("Pilih Hari", style: TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10, runSpacing: 10,
              children: _days.map((day) {
                final isSelected = _selectedDay == day;
                return ChoiceChip(
                  label: Text(day),
                  selected: isSelected,
                  selectedColor: PastelTheme.primary,
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontWeight: FontWeight.bold),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.shade300)),
                  onSelected: (val) => setState(() => _selectedDay = day),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),
            const Text("Waktu Pelajaran", style: TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 12),

            Row(
              children: [
                Expanded(child: _buildTimeCard("Mulai", _startTime, () => _pickTime(true))),
                const SizedBox(width: 16),
                Expanded(child: _buildTimeCard("Selesai", _endTime, () => _pickTime(false))),
              ],
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveSchedule,
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5, shadowColor: PastelTheme.primary.withOpacity(0.4)),
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("SIMPAN", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildTimeCard(String label, TimeOfDay time, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
            const SizedBox(height: 4),
            Text(time.format(context), style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
          ],
        ),
      ),
    );
  }
}