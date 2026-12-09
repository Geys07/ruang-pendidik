import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/screens/grading_settings_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/screens/card_settings_screen.dart';
import 'package:ruangpendidik/screens/about_screen.dart'; // <-- Import laman baru

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  // Fungsi untuk menampilkan dialog konfirmasi keluar
  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Keluar Akun?", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Anda yakin ingin keluar dari aplikasi? Anda perlu masuk kembali untuk mengakses data."),
        actions: [
          TextButton(
            child: const Text("Batal", style: TextStyle(color: PastelTheme.textGrey)),
            onPressed: () => Navigator.pop(ctx), // Tutup dialog
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, shape: const StadiumBorder()),
            onPressed: () async {
              Navigator.pop(ctx); // Tutup dialog dulu
              await supabase.auth.signOut();
              // Arahkan kembali ke Wrapper yang akan mendeteksi status logout
              if (context.mounted) Navigator.popUntil(context, (route) => route.isFirst);
            },
            child: const Text("Keluar", style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Pengaturan", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        // PERBAIKAN 1: Hanya atur padding horizontal, padding vertikal diatur di dalam Column
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          // PERBAIKAN 2: Kontrol jarak vertikal secara simetris (30px atas, 30px bawah)
          Center(
            child: Column(
              children: [
                const SizedBox(height: 30), // Jarak atas ke AppBar (Simetri 1/2)
                const Icon(Icons.settings_suggest_rounded, size: 48, color: PastelTheme.primary),
                const SizedBox(height: 4), // Jarak antara ikon dan teks
                const Text(
                  "Kelola Preferensi Aplikasi Anda",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: PastelTheme.textDark,
                    letterSpacing: 0.5,
                  ),
                ),
                // Jarak bawah ke Section Header (18px di sini + 12px padding di _buildSectionHeader = 30px total)
                const SizedBox(height: 18),
              ],
            ),
          ),

          _buildSectionHeader("AKADEMIK"),
          _buildSettingsCard([
            _buildSettingItem(context, "Nilai & KKM", Icons.grade_rounded, Colors.orange, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const GradingSettingsScreen()))),
            _buildSettingItem(context, "Data Sekolah", Icons.school_rounded, Colors.blue, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const CardSettingsScreen(title: "Detail Sekolah")));
            }),
          ]),

          const SizedBox(height: 24),
          _buildSectionHeader("LAINNYA"),
          _buildSettingsCard([
            _buildSettingItem(context, "Tentang Aplikasi", Icons.info_rounded, Colors.purple, () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen()));
            }),
            _buildSettingItem(context, "Keluar", Icons.logout_rounded, Colors.red, () {
              _showLogoutConfirmation(context);
            }),
          ]),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 12),
      child: Text(title, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.2)),
    );
  }

  Widget _buildSettingsCard(List<Widget> children) {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
      child: Column(children: children),
    );
  }

  Widget _buildSettingItem(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: color, size: 22),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}