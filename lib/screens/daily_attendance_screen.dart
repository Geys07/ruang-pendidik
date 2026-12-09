import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/scanner_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Import Avatar

class DailyAttendanceScreen extends StatefulWidget {
  final Kelas kelas;
  final DateTime? initialDate;

  const DailyAttendanceScreen({super.key, required this.kelas, this.initialDate});

  @override
  State<DailyAttendanceScreen> createState() => _DailyAttendanceScreenState();
}

class _DailyAttendanceScreenState extends State<DailyAttendanceScreen> {
  DateTime _selectedDate = DateTime.now();
  String _selectedSubject = 'Absensi Harian';

  List<Student> _students = [];
  Map<String, String> _attendanceStatus = {};
  Map<String, TextEditingController> _attendanceNotes = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    if (widget.initialDate != null) {
      _selectedDate = widget.initialDate!;
    }
    _fetchStudentsAndAttendance();
  }

  Future<void> _fetchStudentsAndAttendance() async {
    setState(() => _isLoading = true);
    try {
      final studentResponse = await supabase.from('students').select().eq('class_name', widget.kelas.name).order('name');
      final students = (studentResponse as List).map((data) => Student.fromSupabase(data)).toList();

      final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
      final attendanceResponse = await supabase
          .from('attendances')
          .select('students')
          .eq('date', dateStr)
          .eq('class_id', widget.kelas.id)
          .eq('subject', _selectedSubject)
          .maybeSingle();

      final newStatus = <String, String>{};
      final newNotes = <String, TextEditingController>{};

      if (attendanceResponse != null) {
        final studentData = attendanceResponse['students'] as Map<String, dynamic>;
        for (var student in students) {
          newStatus[student.id] = studentData[student.id]?['status'] ?? 'H';
          newNotes[student.id] = TextEditingController(text: studentData[student.id]?['note'] ?? '');
        }
      } else {
        for (var student in students) {
          newStatus[student.id] = 'H';
          newNotes[student.id] = TextEditingController();
        }
      }

      if (mounted) {
        setState(() {
          _students = students;
          _attendanceStatus = newStatus;
          _attendanceNotes = newNotes;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveAttendance() async {
    setState(() => _isLoading = true);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    Map<String, dynamic> studentData = {};
    _attendanceStatus.forEach((studentId, status) {
      studentData[studentId] = {
        'status': status,
        'note': _attendanceNotes[studentId]?.text ?? ''
      };
    });

    try {
      await supabase.from('attendances').upsert({
        'date': dateStr,
        'class_id': widget.kelas.id,
        'class_name': widget.kelas.name,
        'students': studentData,
        'user_id': supabase.auth.currentUser!.id,
        'subject': _selectedSubject,
      }, onConflict: 'date, class_id, subject');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Absensi tersimpan'), backgroundColor: Colors.green));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _scanBarcode() async {
    final String? scannedCode = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => const ScannerScreen()));
    if (scannedCode != null) {
      if (_attendanceStatus.containsKey(scannedCode)) {
        setState(() { _attendanceStatus[scannedCode] = 'H'; });
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Siswa $scannedCode Hadir')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Siswa tidak ditemukan')));
      }
    }
  }

  void _setAllStatus(String status) {
    setState(() {
      for (var student in _students) {
        _attendanceStatus[student.id] = status;
      }
    });
  }

  void _pickDate() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: _selectedDate,
        firstDate: DateTime(2020),
        lastDate: DateTime.now(),
        builder: (context, child) {
          return Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: PastelTheme.primary)), child: child!);
        }
    );
    if(picked != null) {
      setState(() => _selectedDate = picked);
      _fetchStudentsAndAttendance();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Absensi Harian", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: PastelTheme.cardBlue, shape: BoxShape.circle), child: const Icon(Icons.qr_code_scanner_rounded, color: Colors.blue)),
            onPressed: _scanBarcode,
          )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // 1. INFO CARD
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text("Tanggal", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
                    ]),
                    IconButton(
                      onPressed: _pickDate,
                      icon: const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary),
                      style: IconButton.styleFrom(backgroundColor: PastelTheme.cardBlue),
                    )
                  ],
                ),
                const Divider(height: 24),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      const Text("Set Semua:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 12)),
                      const SizedBox(width: 8),
                      _buildQuickActionChip("Hadir", PastelTheme.cardGreen, Colors.green, () => _setAllStatus('H')),
                      const SizedBox(width: 8),
                      _buildQuickActionChip("Sakit", PastelTheme.cardOrange, Colors.orange, () => _setAllStatus('S')),
                      const SizedBox(width: 8),
                      _buildQuickActionChip("Izin", PastelTheme.cardBlue, Colors.blue, () => _setAllStatus('I')),
                      const SizedBox(width: 8),
                      _buildQuickActionChip("Absen", PastelTheme.cardPink, Colors.red, () => _setAllStatus('A')),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 2. LIST SISWA
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              itemCount: _students.length,
              itemBuilder: (context, index) {
                final student = _students[index];
                return _buildStudentAttendanceCard(student);
              },
            ),
          ),
        ],
      ),

      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity, height: 55,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _saveAttendance,
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
            child: const Text("SIMPAN ABSENSI", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _buildStudentAttendanceCard(Student student) {
    final currentStatus = _attendanceStatus[student.id] ?? 'H';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
      child: Column(
        children: [
          Row(
            children: [
              StudentAvatar(student: student, radius: 24),
              const SizedBox(width: 12),
              Expanded(child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: PastelTheme.textDark))),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStatusBubble("H", Colors.green, currentStatus, student.id),
              _buildStatusBubble("S", Colors.orange, currentStatus, student.id),
              _buildStatusBubble("I", Colors.blue, currentStatus, student.id),
              _buildStatusBubble("A", Colors.red, currentStatus, student.id),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBubble(String label, Color color, String currentStatus, String studentId) {
    final isSelected = currentStatus == label;
    return GestureDetector(
      onTap: () => setState(() => _attendanceStatus[studentId] = label),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 45, height: 45,
        decoration: BoxDecoration(
            color: isSelected ? color : Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: isSelected ? color : Colors.grey.shade200, width: 2),
            boxShadow: isSelected ? [BoxShadow(color: color.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 2))] : []
        ),
        alignment: Alignment.center,
        child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  Widget _buildQuickActionChip(String label, Color bgColor, Color textColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
        child: Text(label, style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 12)),
      ),
    );
  }
}