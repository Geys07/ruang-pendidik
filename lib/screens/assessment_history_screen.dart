import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

// Import Layar Detail
import 'package:ruangpendidik/screens/assessment_detail_screen.dart';
import 'package:ruangpendidik/screens/tahsin_detail_screen.dart';
import 'package:ruangpendidik/screens/tahfidz_detail_screen.dart';

// Import Layar Input
import 'package:ruangpendidik/screens/create_assessment_screen.dart';
import 'package:ruangpendidik/screens/create_tahsin_screen.dart';
import 'package:ruangpendidik/screens/create_tahfidz_screen.dart';

class AssessmentHistoryScreen extends StatefulWidget {
  final Kelas kelas;
  const AssessmentHistoryScreen({super.key, required this.kelas});

  @override
  State<AssessmentHistoryScreen> createState() => _AssessmentHistoryScreenState();
}

class _AssessmentHistoryScreenState extends State<AssessmentHistoryScreen> {
  DateTime _selectedMonth = DateTime.now();
  String _selectedMapel = 'Semua Mapel';
  List<String> _mapelList = ['Semua Mapel'];

  List<Map<String, dynamic>> _assessments = [];
  bool _isLoading = true;
  int _kkm = 75;

  @override
  void initState() {
    super.initState();
    _fetchKKM();
    _fetchMapelList();
    _fetchAssessments();
  }

  String _calculateAcademicYear(DateTime date) {
    int year = date.year;
    int month = date.month;
    // Juli - Desember = Ganjil
    if (month >= 7) {
      return "$year/${year + 1} Ganjil";
    }
    // Januari - Juni = Genap
    else {
      return "${year - 1}/$year Genap";
    }
  }

  Future<void> _fetchKKM() async {
    final user = supabase.auth.currentUser;
    if(user != null) {
      try {
        final res = await supabase.from('grading_settings').select('kkm').eq('user_id', user.id).maybeSingle();
        if(res != null) setState(() => _kkm = res['kkm'] ?? 75);
      } catch (_) {}
    }
  }

  Future<void> _fetchMapelList() async {
    try {
      final res = await supabase.from('assessments').select('mapel').eq('class_id', widget.kelas.id);
      final Set<String> mapels = {'Semua Mapel'};
      for(var item in res) mapels.add(item['mapel']);
      if(mounted) setState(() => _mapelList = mapels.toList());
    } catch(e) {
      debugPrint("Error mapel: $e");
    }
  }

  Future<void> _fetchAssessments() async {
    setState(() => _isLoading = true);
    try {
      final startOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month, 1);
      final endOfMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1, 0);

      var query = supabase.from('assessments').select()
          .eq('class_id', widget.kelas.id)
          .neq('type', 'Periodik') // Filter: HANYA HARIAN
          .gte('date', startOfMonth.toIso8601String())
          .lte('date', endOfMonth.toIso8601String());

      if (_selectedMapel != 'Semua Mapel') {
        query = query.eq('mapel', _selectedMapel);
      }

      final res = await query.order('date', ascending: false);

      final filteredList = List<Map<String, dynamic>>.from(res).where((item) {
        String title = item['title'].toString().toLowerCase();
        // Filter tambahan manual untuk memastikan
        return !title.contains('sumatif') && !title.contains('semester');
      }).toList();

      if(mounted) {
        setState(() {
          _assessments = filteredList;
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  int _countRemedial(Map<String, dynamic> results, String mapel) {
    if (mapel.contains('Tahsin') || mapel.contains('Tahfidz')) return 0;
    int count = 0;
    results.forEach((key, value) {
      int score = (value is int) ? value : (int.tryParse(value.toString()) ?? 0);
      if (score < _kkm) count++;
    });
    return count;
  }

  void _navigateToDetail(Map<String, dynamic> data) async {
    final String mapel = data['mapel'];
    final String id = data['id'].toString();

    // ignore: unused_local_variable
    bool? result;

    if (mapel.contains('Tahsin')) {
      result = await Navigator.push(context, MaterialPageRoute(builder: (_) => TahsinDetailScreen(assessmentId: id)));
    } else if (mapel.contains('Tahfidz')) {
      result = await Navigator.push(context, MaterialPageRoute(builder: (_) => TahfidzDetailScreen(assessmentId: id)));
    } else {
      // PERBAIKAN: Menggunakan parameter assessmentId yang benar
      result = await Navigator.push(context, MaterialPageRoute(builder: (_) => AssessmentDetailScreen(assessmentId: id)));
    }

    // Refresh data setelah kembali dari detail (jika ada edit/hapus)
    _fetchAssessments();
  }

  void _showAddDialog() {
    showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (context) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              const Text("Buat Penilaian Harian", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
              const SizedBox(height: 20),
              _buildOption(Icons.book_rounded, "Mapel Umum", PastelTheme.cardBlue, Colors.blue, () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => CreateAssessmentScreen(kelas: widget.kelas))).then((_) => _fetchAssessments());
              }),
              _buildOption(Icons.menu_book_rounded, "Tahsin", PastelTheme.cardGreen, Colors.green, () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => CreateTahsinScreen(kelas: widget.kelas))).then((_) => _fetchAssessments());
              }),
              _buildOption(Icons.mic_rounded, "Tahfidz", PastelTheme.cardPurple, Colors.purple, () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => CreateTahfidzScreen(kelas: widget.kelas))).then((_) => _fetchAssessments());
              }),
            ],
          ),
        )
    );
  }

  Widget _buildOption(IconData icon, String label, Color color, Color iconColor, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        tileColor: color,
        leading: Icon(icon, color: iconColor),
        title: Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: iconColor)),
        trailing: Icon(Icons.chevron_right_rounded, color: iconColor.withOpacity(0.5)),
      ),
    );
  }

  void _pickMonth() async {
    final picked = await showDatePicker(
        context: context,
        initialDate: _selectedMonth,
        firstDate: DateTime(2020),
        lastDate: DateTime(2030),
        builder: (context, child) {
          return Theme(
            data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: PastelTheme.primary)),
            child: child!,
          );
        }
    );
    if(picked != null) { setState(() => _selectedMonth = picked); _fetchAssessments(); }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Riwayat Nilai Harian", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
              icon: Container(padding: const EdgeInsets.all(8), decoration: const BoxDecoration(color: PastelTheme.cardBlue, shape: BoxShape.circle), child: const Icon(Icons.add_rounded, color: Colors.blue)),
              onPressed: _showAddDialog
          )
        ],
      ),
      body: Column(
        children: [
          // Filter
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Column(children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                IconButton(icon: const Icon(Icons.chevron_left_rounded), onPressed: () { setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1)); _fetchAssessments(); }),
                InkWell(onTap: _pickMonth, child: Container(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8), decoration: BoxDecoration(color: PastelTheme.cardPurple, borderRadius: BorderRadius.circular(12)), child: Row(children: [const Icon(Icons.calendar_month_rounded, size: 16, color: Colors.purple), const SizedBox(width: 8), Text(DateFormat('MMMM yyyy', 'id_ID').format(_selectedMonth), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.purple))]))),
                IconButton(icon: const Icon(Icons.chevron_right_rounded), onPressed: () { setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1)); _fetchAssessments(); }),
              ]),
              const SizedBox(height: 16),
              Container(padding: const EdgeInsets.symmetric(horizontal: 16), decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(12)), child: DropdownButtonHideUnderline(child: DropdownButton<String>(value: _mapelList.contains(_selectedMapel) ? _selectedMapel : _mapelList.first, isExpanded: true, icon: const Icon(Icons.keyboard_arrow_down_rounded, color: PastelTheme.primary), items: _mapelList.map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (val) { if(val != null) { setState(() => _selectedMapel = val); _fetchAssessments(); } })))
            ]),
          ),

          // List Content
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _assessments.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _assessments.length,
              itemBuilder: (context, index) {
                final item = _assessments[index];
                final mapel = item['mapel'];
                final isSpecial = mapel.contains('Tahsin') || mapel.contains('Tahfidz');
                final remedialCount = _countRemedial(item['results'], mapel);

                final DateTime date = DateTime.parse(item['date']);
                final String academicYear = _calculateAcademicYear(date);

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [PastelTheme.shadow]),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => _navigateToDetail(item),
                    leading: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: isSpecial ? PastelTheme.cardGreen : PastelTheme.cardBlue, borderRadius: BorderRadius.circular(16)),
                        child: Icon(isSpecial ? Icons.menu_book_rounded : Icons.assignment_rounded, color: isSpecial ? Colors.green : Colors.blue)
                    ),
                    title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 4),
                        Text(mapel, style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w600, fontSize: 12)),
                        const SizedBox(height: 4),

                        // TAMPILKAN ACADEMIC YEAR
                        Row(children: [
                          Icon(Icons.school_rounded, size: 12, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text("${widget.kelas.name} • $academicYear", style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                        ]),

                        const SizedBox(height: 2),
                        Row(children: [
                          Icon(Icons.calendar_today_rounded, size: 12, color: Colors.grey[500]),
                          const SizedBox(width: 4),
                          Text(DateFormat('dd MMM yyyy', 'id_ID').format(date), style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                        ]),

                        if (!isSpecial && remedialCount > 0)
                          Container(
                            margin: const EdgeInsets.only(top: 8),
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.red.shade100)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.warning_rounded, size: 14, color: Colors.red.shade400),
                                const SizedBox(width: 4),
                                Text("$remedialCount siswa < $_kkm", style: TextStyle(color: Colors.red.shade700, fontSize: 11, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          )
                      ],
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
                  ),
                );
              },
            ),
          )
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Gunakan icon jika asset tidak ada
          Image.asset('assets/images/penguin.png',
              height: 200,
              width: 300,
              fit: BoxFit.contain,
              errorBuilder: (c,e,s) => const Icon(Icons.folder_open, size: 80, color: Colors.grey)),
          const SizedBox(height: 16),
          const Text('Data penilaian harian tidak ditemukan', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _showAddDialog,
            icon: const Icon(Icons.add_circle_outline),
            label: const Text("Buat Penilaian"),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white, foregroundColor: const Color(0xFF3F51B5),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                elevation: 2, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30))
            ),
          )
        ],
      ),
    );
  }
}