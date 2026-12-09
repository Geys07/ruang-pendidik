import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/assessment_model.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/providers/card_settings_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ruangpendidik/screens/edit_special_assessment_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Theme
import 'package:ruangpendidik/widgets/student_avatar.dart'; // Avatar

class TahsinDetailScreen extends StatefulWidget {
  final String assessmentId;
  const TahsinDetailScreen({super.key, required this.assessmentId});

  @override
  State<TahsinDetailScreen> createState() => _TahsinDetailScreenState();
}

class _TahsinDetailScreenState extends State<TahsinDetailScreen> {
  bool _isLoading = true;
  Assessment? _assessment;
  Kelas? _kelas;
  List<Student> _students = [];
  String _schoolName = 'SEKOLAH';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CardSettingsProvider>(context, listen: false).loadSettings();
    });
    _fetchSchoolInfo();
    _fetchData();
  }

  Future<void> _fetchSchoolInfo() async {
    // ... Logic fetch school name sama ...
    final user = supabase.auth.currentUser;
    if (user != null) {
      try {
        final res = await supabase.from('school_info').select('school_name').eq('user_id', user.id).maybeSingle();
        if (res != null && res['school_name'] != null) setState(() => _schoolName = res['school_name'].toString().toUpperCase());
      } catch (_) {}
    }
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final assessmentRes = await supabase.from('assessments').select().eq('id', widget.assessmentId).single();
      final assessment = Assessment.fromSupabase(assessmentRes);
      final classRes = await supabase.from('classes').select().eq('id', assessment.classId).single();
      final kelas = Kelas.fromSupabase(classRes);
      final studentRes = await supabase.from('students').select().eq('class_name', kelas.name).order('name');
      final students = (studentRes as List).map((data) => Student.fromSupabase(data)).toList();

      setState(() {
        _assessment = assessment;
        _kelas = kelas;
        _students = students;
        _isLoading = false;
      });
    } catch (e) { if(mounted) setState(() => _isLoading = false); }
  }

  Map<String, dynamic> _getStudentResult(String studentId) {
    if (_assessment != null && _assessment!.results.containsKey(studentId)) {
      return _assessment!.results[studentId] as Map<String, dynamic>;
    }
    return {};
  }

  Future<void> _deleteAssessment() async {
    // ... Logic delete sama ...
    final confirm = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Hapus?'), actions: [TextButton(onPressed: ()=>Navigator.pop(ctx,false), child: const Text("Batal")), TextButton(onPressed: ()=>Navigator.pop(ctx,true), child: const Text("Hapus", style: TextStyle(color: Colors.red)))])) ?? false;
    if (confirm) {
      await supabase.from('assessments').delete().eq('id', widget.assessmentId);
      if(mounted) Navigator.pop(context, true);
    }
  }

  Future<void> _shareToWhatsApp() async {
    if (_assessment == null || _kelas == null) return;
    if (_schoolName == 'SEKOLAH') await _fetchSchoolInfo();

    String message = '*$_schoolName*\n\n📋 *Laporan Tahsin*\nKelas : ${_kelas!.name}\nTanggal : ${DateFormat('dd MMMM yyyy', 'id_ID').format(_assessment!.date)}\n--------------------------------\n';

    int no = 1;
    for (var student in _students) {
      final res = _getStudentResult(student.id);
      final buku = res['buku'] ?? '-';
      final hal = res['halaman'] ?? '-';
      final ket = res['keterangan'] ?? 'L';
      message += '$no. ${student.name}\n   📖 Buku: $buku (Hal: $hal)\n   ✅ Ket: $ket\n';
      no++;
    }

    final url = Uri.parse('https://wa.me/?text=${Uri.encodeComponent(message)}');
    if (await canLaunchUrl(url)) await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Detail Tahsin', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
              icon: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [PastelTheme.shadow]), child: const Icon(Icons.edit_rounded, color: Colors.black, size: 20)),
              onPressed: () async {
                final result = await Navigator.push(context, MaterialPageRoute(builder: (_) => EditSpecialAssessmentScreen(assessmentData: {'id': _assessment!.id, 'title': _assessment!.title, 'mapel': 'Tahsin', 'date': _assessment!.date.toIso8601String(), 'results': _assessment!.results}, kelas: _kelas!)));
                if (result == true) _fetchData();
              }
          ),
        ],
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(gradient: LinearGradient(colors: [PastelTheme.cardGreen, Colors.green.shade50], begin: Alignment.topLeft, end: Alignment.bottomRight), borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(DateFormat('EEEE, d MMMM yyyy', 'id_ID').format(_assessment!.date), style: TextStyle(color: Colors.green.shade800, fontWeight: FontWeight.w600, fontSize: 12)),
                Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)), child: const Text("Tahsin", style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.green)))
              ]),
              const SizedBox(height: 12),
              Text(_assessment!.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: PastelTheme.textDark)),
              const SizedBox(height: 4),
              Text("Kelas ${_kelas!.name}", style: TextStyle(color: Colors.green.shade900.withOpacity(0.6), fontSize: 16, fontWeight: FontWeight.w500)),
            ]),
          ),
          const SizedBox(height: 24),
          ..._students.map((student) {
            final result = _getStudentResult(student.id);
            final buku = result['buku'] ?? '-';
            final halaman = result['halaman'] ?? '-';
            final ket = result['keterangan'] ?? '-';
            final note = result['note'] ?? '';

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.grey.shade100)),
              child: Column(children: [
                Row(children: [
                  StudentAvatar(student: student, radius: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15))),
                  Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6), decoration: BoxDecoration(color: ket == 'L' ? PastelTheme.cardGreen : PastelTheme.cardOrange, borderRadius: BorderRadius.circular(20)), child: Text(ket, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: ket == 'L' ? Colors.green : Colors.orange))),
                ]),
                const Divider(height: 24),
                Row(children: [
                  Expanded(child: _infoBox("Buku", buku)),
                  const SizedBox(width: 12),
                  Expanded(child: _infoBox("Halaman", halaman)),
                ]),
                if(note.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 12), child: Text("Catatan: $note", style: const TextStyle(fontStyle: FontStyle.italic, color: Colors.grey, fontSize: 12)))
              ]),
            );
          }),
          const SizedBox(height: 30),
          Row(children: [
            Expanded(child: ElevatedButton.icon(onPressed: _shareToWhatsApp, icon: const Icon(Icons.share_rounded, color: Colors.white), label: const Text("Share WA"), style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF25D366), padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))))),
            const SizedBox(width: 12),
            Expanded(child: ElevatedButton.icon(onPressed: _deleteAssessment, icon: const Icon(Icons.delete_rounded, color: Colors.white), label: const Text("Hapus"), style: ElevatedButton.styleFrom(backgroundColor: Colors.red.shade400, padding: const EdgeInsets.symmetric(vertical: 16), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))))),
          ]),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _infoBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.textDark))
      ]),
    );
  }
}