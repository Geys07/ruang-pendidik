import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme

import 'package:ruangpendidik/screens/assessment_detail_screen.dart';
import 'package:ruangpendidik/screens/periodic_tahsin_detail_screen.dart';
import 'package:ruangpendidik/screens/periodic_tahfidz_detail_screen.dart';

class PeriodicAssessmentHistoryScreen extends StatefulWidget {
  final Kelas kelas;
  const PeriodicAssessmentHistoryScreen({super.key, required this.kelas});

  @override
  State<PeriodicAssessmentHistoryScreen> createState() => _PeriodicAssessmentHistoryScreenState();
}

class _PeriodicAssessmentHistoryScreenState extends State<PeriodicAssessmentHistoryScreen> {
  final List<String> _periodicTypes = [
    'Asesmen Sumatif Tengah Semester 1', 'Asesmen Sumatif Akhir Semester 1',
    'Asesmen Sumatif Tengah Semester 2', 'Asesmen Sumatif Akhir Semester 2',
  ];
  final List<String> _subjectCategories = ['Semua Mapel', 'Mapel Umum', 'Tahsin', 'Tahfidz'];
  final List<String> _periods = [
    '2026/2027 Ganjil', '2026/2027 Genap', '2025/2026 Ganjil', '2025/2026 Genap',
    '2024/2025 Ganjil', '2024/2025 Genap', '2023/2024 Ganjil', '2023/2024 Genap',
  ];

  late String _selectedType;
  late String _selectedCategory;
  late String _selectedPeriod;

  bool _isLoading = true;
  List<Map<String, dynamic>> _assessments = [];

  @override
  void initState() {
    super.initState();
    _selectedType = _periodicTypes[0];
    _selectedCategory = _subjectCategories[0];
    _selectedPeriod = _calculateCurrentPeriod();
    if (!_periods.contains(_selectedPeriod)) _periods.insert(0, _selectedPeriod);
    _fetchData();
  }

  String _calculateCurrentPeriod() {
    final now = DateTime.now();
    int year = now.year;
    return (now.month >= 7) ? "$year/${year+1} Ganjil" : "${year-1}/$year Genap";
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final parts = _selectedPeriod.split(' ');
      final years = parts[0].split('/');
      final semester = parts[1];

      DateTime startDate, endDate;
      if (semester == 'Ganjil') {
        startDate = DateTime(int.parse(years[0]), 7, 1);
        endDate = DateTime(int.parse(years[0]), 12, 31, 23, 59, 59);
      } else {
        startDate = DateTime(int.parse(years[1]), 1, 1);
        endDate = DateTime(int.parse(years[1]), 6, 30, 23, 59, 59);
      }

      var query = supabase.from('assessments').select()
          .eq('class_id', widget.kelas.id)
          .gte('date', startDate.toIso8601String())
          .lte('date', endDate.toIso8601String());

      final res = await query.order('date', ascending: false);

      List<Map<String, dynamic>> filtered = List<Map<String, dynamic>>.from(res).where((item) {
        String title = item['title'].toString();
        String mapel = item['mapel'].toString();
        String type = item['type']?.toString() ?? '';

        bool isPeriodic = type == 'Periodik' || title == _selectedType;
        if (!isPeriodic) return false;

        if (_selectedCategory == 'Tahsin') return mapel.contains('Tahsin');
        if (_selectedCategory == 'Tahfidz') return mapel.contains('Tahfidz');
        if (_selectedCategory == 'Mapel Umum') return !mapel.contains('Tahsin') && !mapel.contains('Tahfidz');

        return true;
      }).toList();

      if (mounted) {
        setState(() {
          _assessments = filtered;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _navigateToDetail(Map<String, dynamic> data) {
    final String mapel = data['mapel'].toString();
    final String id = data['id'].toString();

    if (mapel.contains('Tahsin')) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PeriodicTahsinDetailScreen(assessmentId: id))).then((_) => _fetchData());
    } else if (mapel.contains('Tahfidz')) {
      Navigator.push(context, MaterialPageRoute(builder: (_) => PeriodicTahfidzDetailScreen(assessmentId: id))).then((_) => _fetchData());
    } else {
      // PERBAIKAN: Menggunakan parameter assessmentId yang benar
      Navigator.push(context, MaterialPageRoute(builder: (_) => AssessmentDetailScreen(assessmentId: id))).then((_) => _fetchData());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Laporan Nilai Periodik", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Column(
        children: [
          // FILTER CARD
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<String>(
                  value: _selectedType,
                  isExpanded: true,
                  decoration: PastelTheme.inputDecoration("Jenis Ujian", icon: Icons.assignment_late_rounded),
                  items: _periodicTypes.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13), overflow: TextOverflow.ellipsis))).toList(),
                  onChanged: (v) { setState(() => _selectedType = v!); _fetchData(); },
                ),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(child: DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    isExpanded: true,
                    decoration: PastelTheme.inputDecoration("Kategori"),
                    items: _subjectCategories.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (v) { setState(() => _selectedCategory = v!); _fetchData(); },
                  )),
                  const SizedBox(width: 12),
                  Expanded(child: DropdownButtonFormField<String>(
                    value: _selectedPeriod,
                    isExpanded: true,
                    decoration: PastelTheme.inputDecoration("Periode"),
                    items: _periods.map((e) => DropdownMenuItem(value: e, child: Text(e, style: const TextStyle(fontSize: 13)))).toList(),
                    onChanged: (v) { setState(() => _selectedPeriod = v!); _fetchData(); },
                  )),
                ]),
              ],
            ),
          ),

          // LIST
          Expanded(
            child: _isLoading ? const Center(child: CircularProgressIndicator()) : _assessments.isEmpty ?
            Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.folder_off_rounded, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text("Belum ada data", style: TextStyle(color: Colors.grey))
            ])) :
            ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _assessments.length,
              itemBuilder: (context, index) {
                final item = _assessments[index];
                final mapel = item['mapel'];
                final date = DateTime.parse(item['date']);
                final isSpecial = mapel.toString().contains('Tahsin') || mapel.toString().contains('Tahfidz');

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [PastelTheme.shadow]),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(16),
                    onTap: () => _navigateToDetail(item),
                    leading: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: isSpecial ? PastelTheme.cardGreen : PastelTheme.cardBlue, borderRadius: BorderRadius.circular(16)),
                      child: Icon(isSpecial ? Icons.menu_book_rounded : Icons.description_rounded, color: isSpecial ? Colors.green : Colors.blue),
                    ),
                    title: Text(item['title'], style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const SizedBox(height: 4),
                      Text(mapel, style: TextStyle(color: Colors.blue.shade700, fontWeight: FontWeight.w600, fontSize: 12)),
                      const SizedBox(height: 4),
                      Text("${widget.kelas.name} • $_selectedPeriod", style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                      const SizedBox(height: 2),
                      Text(DateFormat('dd MMM yyyy', 'id_ID').format(date), style: TextStyle(color: Colors.grey[500], fontSize: 11)),
                    ]),
                    trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}