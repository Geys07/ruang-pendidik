import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/providers/sort_settings_provider.dart';

// Import Screens
import 'package:ruangpendidik/screens/add_student_form_screen.dart';
import 'package:ruangpendidik/screens/attendance_history_screen.dart';
import 'package:ruangpendidik/screens/create_journal_screen.dart';
import 'package:ruangpendidik/screens/daily_attendance_screen.dart';
import 'package:ruangpendidik/screens/import_students_screen.dart';
import 'package:ruangpendidik/screens/student_detail_screen.dart';
import 'package:ruangpendidik/screens/assessment_history_screen.dart';
import 'package:ruangpendidik/screens/periodic_assessment_history_screen.dart';
import 'package:ruangpendidik/screens/create_assessment_screen.dart';
import 'package:ruangpendidik/screens/create_tahsin_screen.dart';
import 'package:ruangpendidik/screens/create_tahfidz_screen.dart';
import 'package:ruangpendidik/screens/periodic_tahsin_assessment_screen.dart';
import 'package:ruangpendidik/screens/periodic_tahfidz_assessment_screen.dart';
import 'package:ruangpendidik/widgets/student_avatar.dart';

// --- PALET WARNA PASTEL ---
class PastelColors {
  static const Color bg = Color(0xFFF8F9FD);
  static const Color textDark = Color(0xFF424242);
  static const Color textGrey = Color(0xFFAAAAAA);

  static const Color cardBlue = Color(0xFFE3F2FD);
  static const Color cardGreen = Color(0xFFE8F5E9);
  static const Color cardOrange = Color(0xFFFFF3E0);
  static const Color cardPink = Color(0xFFFCE4EC);
  static const Color cardPurple = Color(0xFFF3E5F5);
  static const Color cardYellow = Color(0xFFFFFDE7);

  static final Color iconBlue = Colors.blue.shade400;
  static final Color iconGreen = Colors.green.shade400;
  static final Color iconOrange = Colors.orange.shade400;
  static final Color iconPurple = Colors.purple.shade400;
  static final Color iconPink = Colors.pink.shade400;
  static final Color iconRed = Colors.red.shade400;
}

class ClassDetailScreen extends StatefulWidget {
  final Kelas kelas;
  const ClassDetailScreen({super.key, required this.kelas});

  @override
  State<ClassDetailScreen> createState() => _ClassDetailScreenState();
}

class _ClassDetailScreenState extends State<ClassDetailScreen> {
  final TextEditingController _namaKelasController = TextEditingController();
  final TextEditingController _kodeKelasController = TextEditingController();
  late final Stream<List<Map<String, dynamic>>> _studentStream;

  @override
  void initState() {
    super.initState();
    // Stream ini akan memantau perubahan (termasuk delete) di tabel 'students'
    _studentStream = supabase
        .from('students')
        .stream(primaryKey: ['id'])
        .eq('class_name', widget.kelas.name);
  }

  // --- DIALOGS ---
  void _showAddStudentDialog() {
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
            const Text('Tambah Siswa', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
            const SizedBox(height: 24),
            _buildSoftButton(
              icon: Icons.person_add_rounded,
              label: "Input Manual",
              color: PastelColors.cardBlue,
              iconColor: PastelColors.iconBlue,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => AddStudentFormScreen(kelas: widget.kelas)));
              },
            ),
            const SizedBox(height: 12),
            _buildSoftButton(
              icon: Icons.upload_file_rounded,
              label: "Import Excel (Bulk)",
              color: PastelColors.cardGreen,
              iconColor: PastelColors.iconGreen,
              onTap: () {
                Navigator.pop(context);
                Navigator.push(context, MaterialPageRoute(builder: (_) => ImportStudentsScreen(kelas: widget.kelas)));
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _showAssessmentTypeDialog() {
    _showSelectionDialog("Pilih Jenis Nilai Harian", [
      {'label': 'Mapel Umum', 'icon': Icons.book_rounded, 'color': PastelColors.cardBlue, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateAssessmentScreen(kelas: widget.kelas)))},
      {'label': 'Tahsin', 'icon': Icons.menu_book_rounded, 'color': PastelColors.cardGreen, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateTahsinScreen(kelas: widget.kelas)))},
      {'label': 'Tahfidz', 'icon': Icons.mic_rounded, 'color': PastelColors.cardPurple, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateTahfidzScreen(kelas: widget.kelas)))},
    ]);
  }

  void _showPeriodicAssessmentDialog() {
    final periods = [
      'Asesmen Sumatif Tengah Semester 1', 'Asesmen Sumatif Akhir Semester 1',
      'Asesmen Sumatif Tengah Semester 2', 'Asesmen Sumatif Akhir Semester 2',
    ];

    showModalBottomSheet(
        context: context,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
        builder: (ctx) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              const Text("Pilih Periode", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.separated(
                  itemCount: periods.length,
                  separatorBuilder: (_,__) => const SizedBox(height: 10),
                  itemBuilder: (ctx, i) => ListTile(
                    tileColor: PastelColors.bg,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    title: Text(periods[i], style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                    trailing: const Icon(Icons.chevron_right_rounded, color: PastelColors.textGrey),
                    onTap: () {
                      Navigator.pop(ctx);
                      _showPeriodicMapelTypeDialog(periods[i]);
                    },
                  ),
                ),
              )
            ],
          ),
        )
    );
  }

  void _showPeriodicMapelTypeDialog(String title) {
    _showSelectionDialog("Jenis Nilai Periodik", [
      {'label': 'Mapel Umum', 'icon': Icons.book_rounded, 'color': PastelColors.cardBlue, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateAssessmentScreen(kelas: widget.kelas, periodicTitle: title)))},
      {'label': 'Tahsin', 'icon': Icons.menu_book_rounded, 'color': PastelColors.cardGreen, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => PeriodicTahsinAssessmentScreen(kelas: widget.kelas, periodicTitle: title)))},
      {'label': 'Tahfidz', 'icon': Icons.mic_rounded, 'color': PastelColors.cardPurple, 'onTap': () => Navigator.push(context, MaterialPageRoute(builder: (_) => PeriodicTahfidzAssessmentScreen(kelas: widget.kelas, periodicTitle: title)))},
    ]);
  }

  void _showSelectionDialog(String title, List<Map<String, dynamic>> options) {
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
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
            const SizedBox(height: 20),
            ...options.map((opt) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildSoftButton(
                icon: opt['icon'],
                label: opt['label'],
                color: opt['color'],
                iconColor: Colors.black54,
                onTap: () {
                  Navigator.pop(context);
                  opt['onTap']();
                },
              ),
            )).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildSoftButton({required IconData icon, required String label, required Color color, required Color iconColor, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
        child: Row(
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 16),
            Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
            const Spacer(),
            const Icon(Icons.chevron_right_rounded, color: Colors.black26),
          ],
        ),
      ),
    );
  }

  void _showEditKelasDialog() {
    _namaKelasController.text = widget.kelas.name;
    _kodeKelasController.text = widget.kelas.code ?? '';

    showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text("Edit Kelas"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: _namaKelasController, decoration: const InputDecoration(labelText: "Nama Kelas", border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))))),
              const SizedBox(height: 12),
              TextField(controller: _kodeKelasController, decoration: const InputDecoration(labelText: "Kode (Opsional)", border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))))),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal", style: TextStyle(color: Colors.grey))),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: PastelColors.iconBlue, shape: const StadiumBorder()),
              onPressed: () async {
                if (_namaKelasController.text.isNotEmpty) {
                  await supabase.from('classes').update({
                    'name': _namaKelasController.text.trim(),
                    'code': _kodeKelasController.text.trim().isNotEmpty ? _kodeKelasController.text.trim() : null,
                  }).eq('id', widget.kelas.id);
                  setState(() {
                    widget.kelas.name = _namaKelasController.text.trim();
                    widget.kelas.code = _kodeKelasController.text.trim();
                  });
                  if(mounted) Navigator.pop(ctx);
                }
              },
              child: const Text("Simpan", style: TextStyle(color: Colors.white)),
            )
          ],
        )
    );
  }

  void _deleteKelas() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Kelas?', style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text('PERINGATAN: Menghapus kelas ini akan menghapus PERMANEN semua siswa, absensi, dan nilai di dalamnya.'),
        actions: [
          TextButton(child: const Text('Batal'), onPressed: () => Navigator.pop(ctx, false)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: const StadiumBorder()),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      if (!mounted) return;
      showDialog(context: context, barrierDismissible: false, builder: (ctx) => const Center(child: CircularProgressIndicator()));

      try {
        // Hapus Foto
        final studentsRes = await supabase.from('students').select('id').eq('class_name', widget.kelas.name);
        final List<String> studentIds = (studentsRes as List).map((e) => e['id'].toString()).toList();
        if (studentIds.isNotEmpty) {
          try { await supabase.storage.from('foto-siswa').remove(studentIds.map((id) => '$id.webp').toList()); } catch (_) {}
        }

        // Hapus Data
        await supabase.from('students').delete().eq('class_name', widget.kelas.name);
        await supabase.from('attendances').delete().eq('class_id', widget.kelas.id);
        await supabase.from('assessments').delete().eq('class_id', widget.kelas.id);
        await supabase.from('classes').delete().eq('id', widget.kelas.id);

        if (mounted) {
          Navigator.pop(context); Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Kelas berhasil dihapus'), backgroundColor: Colors.green));
        }
      } catch (e) {
        if (mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e'), backgroundColor: Colors.red));
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelColors.bg,
      body: CustomScrollView(
        slivers: [
          // 1. HEADER MODERN
          SliverAppBar(
            backgroundColor: PastelColors.bg,
            expandedHeight: 180.0,
            pinned: true,
            elevation: 0,
            centerTitle: true,
            leading: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)]),
                  child: const Icon(Icons.arrow_back_rounded, color: PastelColors.textDark, size: 20),
                ),
                onPressed: () => Navigator.pop(context)
            ),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16.0),
                child: PopupMenuButton<String>(
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8)]),
                      child: const Icon(Icons.more_vert_rounded, color: PastelColors.textDark, size: 20),
                    ),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    onSelected: (val) {
                      if(val == 'edit') _showEditKelasDialog();
                      if(val == 'delete') _deleteKelas();
                    },
                    itemBuilder: (ctx) => [
                      const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit_rounded, size: 20), SizedBox(width: 8), Text("Edit Kelas")])),
                      const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete_rounded, color: Colors.red, size: 20), SizedBox(width: 8), Text("Hapus Kelas", style: TextStyle(color: Colors.red))])),
                    ]
                ),
              )
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(colors: [Color(0xFFE1F5FE), Color(0xFFE0F7FA)], begin: Alignment.topCenter, end: Alignment.bottomCenter),
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
                ),
                child: StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _studentStream,
                    builder: (context, snapshot) {
                      final count = snapshot.data?.length ?? 0;
                      return Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 40),
                          Hero(tag: "class_icon_${widget.kelas.id}", child: const Icon(Icons.class_rounded, size: 48, color: Color(0xFF4DD0E1))),
                          const SizedBox(height: 12),
                          Text(widget.kelas.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: PastelColors.textDark)),
                          const SizedBox(height: 4),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                            child: Text("$count Siswa", style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: PastelColors.iconBlue)),
                          )
                        ],
                      );
                    }
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 2. MENU UTAMA GRID
                  const Text("Aktivitas Kelas", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
                  const SizedBox(height: 16),
                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    childAspectRatio: 1.3,
                    children: [
                      _buildMenuCard("Absensi", Icons.check_circle_rounded, PastelColors.cardGreen, PastelColors.iconGreen, () => Navigator.push(context, MaterialPageRoute(builder: (_) => DailyAttendanceScreen(kelas: widget.kelas)))),
                      _buildMenuCard("Nilai Harian", Icons.assessment_rounded, PastelColors.cardOrange, PastelColors.iconOrange, _showAssessmentTypeDialog),
                      _buildMenuCard("Nilai Periodik", Icons.event_note_rounded, PastelColors.cardBlue, PastelColors.iconBlue, _showPeriodicAssessmentDialog),
                      _buildMenuCard("Jurnal", Icons.book_rounded, PastelColors.cardPurple, PastelColors.iconPurple, () => Navigator.push(context, MaterialPageRoute(builder: (_) => CreateJournalScreen(classId: widget.kelas.id,)))),
                    ],
                  ),

                  const SizedBox(height: 30),

                  // 3. MENU SKUNDER (CHIPS)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    clipBehavior: Clip.none,
                    child: Row(
                      children: [
                        // FIX 1: Menghapus parameter kelas karena AttendanceHistoryScreen tidak menerimanya
                        _buildChipMenu("Riwayat Absen", Icons.history_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => AttendanceHistoryScreen(kelasAwal: widget.kelas)))),
                        const SizedBox(width: 12),
                        _buildChipMenu("Riwayat Nilai", Icons.history_edu_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => AssessmentHistoryScreen(kelas: widget.kelas)))),
                        const SizedBox(width: 12),
                        _buildChipMenu("Laporan Periodik", Icons.summarize_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => PeriodicAssessmentHistoryScreen(kelas: widget.kelas)))),
                      ],
                    ),
                  ),

                  const SizedBox(height: 30),

                  // 4. LIST SISWA
                  StreamBuilder<List<Map<String, dynamic>>>(
                    stream: _studentStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                      final rawList = snapshot.data?.map((data) => Student.fromSupabase(data)).toList() ?? [];
                      final sortProvider = Provider.of<SortSettingsProvider>(context);
                      final students = sortProvider.sortStudents(rawList);

                      return Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text("Daftar Siswa (${students.length})", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelColors.textDark)),
                              IconButton(
                                onPressed: _showAddStudentDialog,
                                style: IconButton.styleFrom(backgroundColor: PastelColors.cardPink, padding: const EdgeInsets.all(8)),
                                // FIX 2: Menghapus const pada Icon
                                icon: Icon(Icons.person_add_rounded, color: PastelColors.iconPink, size: 22),
                              )
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (students.isEmpty)
                            Center(child: Padding(padding: const EdgeInsets.all(20), child: Text("Belum ada siswa", style: TextStyle(color: Colors.grey[400]))))
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: students.length,
                              separatorBuilder: (_,__) => const SizedBox(height: 12),
                              itemBuilder: (ctx, i) {
                                final s = students[i];
                                return Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    leading: StudentAvatar(student: s, radius: 24),
                                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                    subtitle: Text("NIS: ${s.id}", style: TextStyle(fontSize: 12, color: Colors.grey[500])),
                                    // FIX 3: Menghapus const pada Icon
                                    trailing: Icon(Icons.chevron_right_rounded, color: Colors.grey[300]),
                                    onTap: () async {
                                      // PERBAIKAN UTAMA: Menangkap hasil dan memicu setState
                                      final result = await Navigator.push(
                                          context,
                                          MaterialPageRoute(builder: (_) => StudentDetailScreen(
                                              student: s,
                                              kelas: widget.kelas
                                          ))
                                      );

                                      if (result == true) {
                                        // Paksa refresh lokal untuk memastikan StreamBuilder bereaksi.
                                        setState(() {
                                          // Kosong, hanya untuk memicu rebuild ClassDetailScreen
                                          // yang akan membuat StreamBuilder me-refresh UI dengan data terbaru.
                                        });
                                      }
                                    },
                                  ),
                                );
                              },
                            ),
                          const SizedBox(height: 40),
                        ],
                      );
                    },
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildMenuCard(String title, IconData icon, Color bgColor, Color iconColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [BoxShadow(color: bgColor.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: iconColor),
            const SizedBox(height: 12),
            Text(title, textAlign: TextAlign.center, style: TextStyle(fontWeight: FontWeight.bold, color: iconColor.withOpacity(0.8), fontSize: 14)),
          ],
        ),
      ),
    );
  }

  Widget _buildChipMenu(String label, IconData icon, VoidCallback onTap) {
    return ActionChip(
      elevation: 0,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: BorderSide(color: Colors.grey.shade200)),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      avatar: Icon(icon, size: 18, color: Colors.grey[600]),
      label: Text(label, style: TextStyle(color: Colors.grey[700], fontWeight: FontWeight.w600)),
      onPressed: onTap,
    );
  }
}