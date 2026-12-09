import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart'; // Import supabase client
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:async';

// --- IMPORT LAYAR-LAYAR LAIN ---
import 'package:ruangpendidik/screens/ai_screen.dart'; // <-- TAMBAHKAN INI
import 'package:ruangpendidik/screens/download_barcode_screen.dart';
import 'package:ruangpendidik/screens/kelas_screen.dart';
import 'package:ruangpendidik/screens/mapel_screen.dart';
import 'package:ruangpendidik/screens/scanner_screen.dart';
import 'package:ruangpendidik/screens/settings_screen.dart';
import 'package:ruangpendidik/screens/schedule_screen.dart';
import 'package:ruangpendidik/models/schedule_model.dart';
import 'package:ruangpendidik/screens/student_list_screen.dart';
import 'package:ruangpendidik/screens/teaching_journal_screen.dart';
import 'package:ruangpendidik/screens/profile_screen.dart'; // Diperlukan untuk navigasi
import 'package:ruangpendidik/widgets/user_avatar.dart'; // Diperlukan untuk menampilkan foto

// Palette Warna Pastel Soft
class PastelColors {
  static const Color headerBlueLight = Color(0xFFCBEFFF);
  static const Color headerBlueDark = Color(0xFFADE2FF);
  static const Color bgGrey = Color(0xFFF8F9FD);
  static const Color cardBlue = Color(0xFFE3F2FD);
  static const Color cardGreen = Color(0xFFE8F5E9);
  static const Color cardOrange = Color(0xFFFFF3E0);
  static const Color cardPurple = Color(0xFFF3E5F5);
  static const Color cardPink = Color(0xFFFCE4EC);
  static const Color cardYellow = Color(0xFFFFFDE7);
  static const Color textDark = Color(0xFF424242);
  static const Color iconSoftBlue = Color(0xFF64B5F6);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _studentCount = 0;
  int _mapelCount = 0;
  int _classCount = 0;
  String _displayName = 'Guru';

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _fetchSummaryData();
  }

  String _getTodayName() {
    int weekday = DateTime.now().weekday;
    const days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
    return days[weekday - 1];
  }

  // --- FUNGSI FETCH NAMA USER DENGAN PRIORITAS CUSTOM NAME ---
  void _fetchUserData() {
    final user = supabase.auth.currentUser;
    if (user != null) {
      // Prioritas 1: 'display_name' (Nama custom dari edit profil)
      final customName = user.userMetadata?['display_name'] as String?;
      // Prioritas 2: 'full_name' (Nama dari Google/Provider)
      final fullName = user.userMetadata?['full_name'] as String?;
      // Prioritas 3: Nama dari Email
      final emailName = user.email?.split('@').first;

      setState(() {
        // PERBAIKAN: Jika customName ada, gunakan nama LENGKAP.
        if (customName != null && customName.isNotEmpty) {
          _displayName = customName;
        } else {
          // Jika tidak, gunakan nama depan dari nama provider/email.
          String name = fullName ?? emailName ?? 'Guru';
          _displayName = name.split(' ').first;
        }
      });
    }
  }
  // --- AKHIR FUNGSI FETCH NAMA USER ---

  Future<void> _fetchSummaryData() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final studentCount = await supabase.from('students').count(CountOption.exact);
      final mapelCount = await supabase.from('subjects').count(CountOption.exact).eq('user_id', userId);

      int classCount = 0;
      try {
        classCount = await supabase.from('classes').count(CountOption.exact);
      } catch (_) {}

      if (mounted) {
        setState(() {
          _studentCount = studentCount;
          _mapelCount = mapelCount;
          _classCount = classCount;
        });
      }
    } catch (e) {
      debugPrint("Error fetching summary: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = supabase.auth.currentUser;
    // Ambil inisial dari nama yang ditampilkan, jika nama lebih dari satu kata
    final initials = _displayName.isNotEmpty ? _displayName.split(' ').first[0] : '?';
    final email = user?.email ?? '';

    return Scaffold(
      backgroundColor: PastelColors.bgGrey,
      body: CustomScrollView(
        slivers: [
          // --- 1. HEADER BERGELOMBANG ---
          SliverAppBar(
            backgroundColor: PastelColors.bgGrey,
            pinned: false,
            floating: true,
            expandedHeight: 180.0,
            elevation: 0,
            flexibleSpace: FlexibleSpaceBar(
              background: ClipPath(
                clipper: WavyHeaderClipper(),
                child: Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [PastelColors.headerBlueLight, PastelColors.headerBlueDark],
                    ),
                  ),
                  padding: const EdgeInsets.fromLTRB(24.0, 70.0, 24.0, 0),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.start,
                          children: [
                            Text(
                              'Hai, $_displayName! 👋',
                              style: const TextStyle(
                                color: PastelColors.textDark,
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Semoga harimu menyenangkan.',
                              style: TextStyle(
                                  color: PastelColors.textDark.withOpacity(0.7),
                                  fontSize: 14,
                                  height: 1.2
                              ),
                              maxLines: 2,
                            ),
                          ],
                        ),
                      ),
                      // --- Menggunakan UserAvatar untuk foto profil ---
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.5),
                          shape: BoxShape.circle,
                        ),
                        child: UserAvatar(
                          radius: 26,
                          initials: initials,
                          fallbackEmail: email,
                        ),
                      ),
                      // --- AKHIR PERBAIKAN ---
                    ],
                  ),
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Column(
                children: [
                  // 1. Ringkasan Data
                  const SizedBox(height: 10),
                  _buildSummarySectionBold(),

                  // 2. Tombol Barcode
                  const SizedBox(height: 24),
                  _buildBarcodeSectionSoft(context),

                  // 3. JADWAL HARI INI
                  const SizedBox(height: 30),
                  _buildScheduleSectionSoft(),

                  // 4. Menu Horizontal
                  const SizedBox(height: 30),
                  _buildHorizontalMenu(context),

                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
      // Bottom Navigation Bar
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))],
        ),
        child: ClipRRect(
          borderRadius: const BorderRadius.only(topLeft: Radius.circular(30), topRight: Radius.circular(30)),
          child: BottomNavigationBar(
            backgroundColor: Colors.white,
            type: BottomNavigationBarType.fixed,
            selectedItemColor: PastelColors.iconSoftBlue,
            unselectedItemColor: Colors.grey[400],
            showSelectedLabels: false,
            showUnselectedLabels: false,
            currentIndex: 0,
            items: const [
              BottomNavigationBarItem(icon: Icon(Icons.home_rounded, size: 28), label: 'Home'),
              // Index 1 (Icon orang)
              BottomNavigationBarItem(icon: Icon(Icons.person_rounded, size: 28), label: 'Profil'),
              BottomNavigationBarItem(icon: Icon(Icons.settings_rounded, size: 28), label: 'Pengaturan'),
            ],
            onTap: (index) {
              if (index == 1) {
                // PERBAIKAN: Panggil _fetchUserData() setelah kembali dari ProfileScreen
                Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))
                    .then((_) {
                  // Memastikan data nama dan foto profil di-refresh
                  _fetchUserData();
                });
              } else if (index == 2) {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
              }
            },
          ),
        ),
      ),
    );
  }

  // --- WIDGET TAMBAHAN (DIAMBIL DARI HOME SCREEN ASLI) ---

  Widget _buildSummarySectionBold() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _SummaryBubble(icon: Icons.groups_rounded, count: _studentCount.toString(), label: 'Siswa', bgColor: PastelColors.cardBlue, iconColor: Colors.blue[400]!),
        _SummaryBubble(icon: Icons.menu_book_rounded, count: _mapelCount.toString(), label: 'Mapel', bgColor: PastelColors.cardOrange, iconColor: Colors.orange[400]!),
        _SummaryBubble(icon: Icons.school_rounded, count: _classCount.toString(), label: 'Kelas', bgColor: PastelColors.cardGreen, iconColor: Colors.green[400]!),
      ],
    );
  }

  Widget _buildBarcodeSectionSoft(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            icon: const Icon(Icons.qr_code_rounded),
            label: const Text('Scan Barcode'), // Text Updated
            onPressed: () async {
              final String? scannedCode = await Navigator.push<String>(
                context,
                MaterialPageRoute(builder: (context) => const ScannerScreen()),
              );
              if (scannedCode != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Barcode: $scannedCode')));
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PastelColors.cardPurple,
              foregroundColor: Colors.purple[400],
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton.icon(
            icon: const Icon(Icons.download_rounded),
            label: const Text('Download Barcode'), // Text Updated
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const DownloadBarcodeScreen()));
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PastelColors.cardPink,
              foregroundColor: Colors.pink[400],
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: const StadiumBorder(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHorizontalMenu(BuildContext context) {
    final menuItems = [
      {'label': 'Mapel', 'icon': Icons.book_rounded, 'color': PastelColors.cardPink, 'iconColor': Colors.pink[300], 'page': const MapelScreen()},
      {'label': 'Kelas', 'icon': Icons.school_rounded, 'color': PastelColors.cardGreen, 'iconColor': Colors.green[300], 'page': const KelasScreen()},
      {'label': 'Jadwal', 'icon': Icons.calendar_month_rounded, 'color': PastelColors.cardBlue, 'iconColor': Colors.blue[300], 'page': const ScheduleScreen()},
      {'label': 'Siswa', 'icon': Icons.people_rounded, 'color': PastelColors.cardPurple, 'iconColor': Colors.purple[300], 'page': const StudentListScreen()},
      {'label': 'Jurnal', 'icon': Icons.edit_note_rounded, 'color': PastelColors.cardOrange, 'iconColor': Colors.orange[300], 'page': const TeachingJournalScreen()},
      // --- PERUBAHAN DI SINI ---
      {'label': 'AI', 'icon': Icons.auto_awesome_rounded, 'color': PastelColors.cardYellow, 'iconColor': Colors.yellow[700], 'page': const AiScreen()},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.only(left: 4.0, bottom: 16.0),
          child: Text(
            'Menu Utama',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: PastelColors.textDark),
          ),
        ),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: menuItems.length,
            physics: const BouncingScrollPhysics(),
            itemBuilder: (context, index) {
              final data = menuItems[index];
              return Container(
                margin: const EdgeInsets.only(right: 16),
                child: _SoftMenuItem(
                  icon: data['icon'] as IconData,
                  label: data['label'] as String,
                  bgColor: data['color'] as Color,
                  iconColor: data['iconColor'] as Color,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => data['page'] as Widget),
                    ).then((_) {
                      _fetchSummaryData();
                    });
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildScheduleSectionSoft() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4.0, bottom: 16.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Jadwal Hari Ini (${_getTodayName()})',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: PastelColors.textDark),
              ),
              TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleScreen())),
                style: TextButton.styleFrom(foregroundColor: PastelColors.iconSoftBlue),
                child: const Text('Lihat Semua'),
              ),
            ],
          ),
        ),

        StreamBuilder<List<Map<String, dynamic>>>(
          stream: supabase.from('schedules').stream(primaryKey: ['id']).order('start_time', ascending: true),
          builder: (context, snapshot) {
            if (snapshot.hasError) return const Text("Gagal memuat jadwal");
            if (!snapshot.hasData) {
              return const Center(child: Padding(padding: EdgeInsets.all(20.0), child: CircularProgressIndicator()));
            }

            final allData = snapshot.data!;
            final todayName = _getTodayName();
            final todayData = allData.where((item) => item['day'] == todayName).toList();

            // --- ILUSTRASI JADWAL KOSONG (DIPERBESAR) ---
            if (todayData.isEmpty) {
              return Center(
                child: Container(
                  width: double.infinity, // Full width agar rapi
                  padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Column(
                    children: [
                      // Gambar diperbesar agar pas
                      Image.asset(
                          'assets/images/guru_santai.png',
                          height: 200,
                          fit: BoxFit.contain,
                          errorBuilder: (c, e, s) => Icon(Icons.weekend_rounded, size: 80, color: Colors.grey[300])),
                      const SizedBox(height: 16),
                      Text(
                        'Tidak ada jadwal hari ini.',
                        style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600, fontSize: 16),
                      ),
                      Text('Waktunya bersantai!', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
                    ],
                  ),
                ),
              );
            }

            return Column(
              children: todayData.map((item) {
                final schedule = ScheduleModel.fromSupabase(item);
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: PastelColors.iconSoftBlue.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))],
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: PastelColors.cardBlue, borderRadius: BorderRadius.circular(16)),
                      child: const Icon(Icons.access_time_filled_rounded, color: PastelColors.iconSoftBlue),
                    ),
                    title: Text(schedule.subjectName, style: const TextStyle(fontWeight: FontWeight.bold, color: PastelColors.textDark)),
                    subtitle: Text("${schedule.startTime} - ${schedule.endTime} • ${schedule.className}", style: TextStyle(color: Colors.grey[600])),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}

// --- WIDGET TAMBAHAN (DIAMBIL DARI HOME SCREEN ASLI) ---

class WavyHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 30);

    var firstControlPoint = Offset(size.width / 4, size.height);
    var firstEndPoint = Offset(size.width / 2.25, size.height - 40);
    path.quadraticBezierTo(firstControlPoint.dx, firstControlPoint.dy, firstEndPoint.dx, firstEndPoint.dy);

    var secondControlPoint = Offset(size.width - (size.width / 3.25), size.height - 80);
    var secondEndPoint = Offset(size.width, size.height - 50);
    path.quadraticBezierTo(secondControlPoint.dx, secondControlPoint.dy, secondEndPoint.dx, secondEndPoint.dy);

    path.lineTo(size.width, size.height - 50);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }
  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class _SummaryBubble extends StatelessWidget {
  final IconData icon; final String count; final String label; final Color bgColor; final Color iconColor;
  const _SummaryBubble({required this.icon, required this.count, required this.label, required this.bgColor, required this.iconColor});
  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width / 3.5,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
      decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(32)),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: iconColor, size: 32),
        const SizedBox(height: 12),
        Text(count, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: PastelColors.textDark)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: PastelColors.textDark.withOpacity(0.7), fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _SoftMenuItem extends StatelessWidget {
  final IconData icon; final String label; final Color bgColor; final Color iconColor; final VoidCallback onTap;
  const _SoftMenuItem({required this.icon, required this.label, required this.bgColor, required this.iconColor, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(onTap: onTap, child: Column(children: [
      Container(width: 70, height: 70, decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(28), boxShadow: [BoxShadow(color: bgColor.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4))]), child: Icon(icon, color: iconColor, size: 30)),
      const SizedBox(height: 8),
      Text(label, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: PastelColors.textDark)),
    ]));
  }
}