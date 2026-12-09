// File: lib/screens/about_screen.dart

import 'package:flutter/material.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Tentang Aplikasi", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      // PERBAIKAN: Wrap body content dengan SafeArea
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo Aplikasi
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [PastelTheme.shadow],
                ),
                child: Image.asset(
                    'assets/images/logo.png', // <-- Ganti 'logo.png' jika nama file Anda berbeda
                    height: 80,
                    width: 80,
                    errorBuilder: (context, error, stackTrace) {
                      // Fallback ke Icon jika logo tidak ditemukan
                      return const Icon(Icons.class_rounded, size: 80, color: PastelTheme.primary);
                    }
                ),
                // --- AKHIR PERBAIKAN ---
              ),
              const SizedBox(height: 24),

              // Nama dan Versi Aplikasi
              const Text("Ruang Pendidik", style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: PastelTheme.textDark)),
              const SizedBox(height: 4),
              const Text("Versi 1.0.0", style: TextStyle(fontSize: 14, color: PastelTheme.textGrey, fontStyle: FontStyle.italic)),
              const SizedBox(height: 30),

              // Deskripsi Aplikasi (Fokus pada Fungsi & Manfaat Guru)
              _buildInfoCard(
                title: "Fokus Aplikasi",
                icon: Icons.info_rounded,
                content: "Ruang Pendidik adalah asisten digital yang dirancang khusus untuk membebaskan Anda dari beban administrasi manual. Aplikasi ini memungkinkan Anda untuk mengelola data siswa, mencatat absensi harian, memasukkan nilai (baik harian maupun periodik), dan mendokumentasikan kegiatan mengajar dalam jurnal digital secara terpusat. Data Anda tersimpan dengan aman dan disinkronkan secara otomatis, memastikan semua informasi kelas Anda selalu akurat dan siap digunakan di perangkat mana pun.",
              ),

              const SizedBox(height: 16),

              // Hak Cipta
              const Divider(height: 40),
              Text("© 2025 Geys Amadda Dien", style: TextStyle(color: PastelTheme.textGrey, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoCard({required String title, required IconData icon, required String content}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [PastelTheme.shadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: PastelTheme.primary),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            ],
          ),
          const SizedBox(height: 12),
          Text(content, style: const TextStyle(fontSize: 14, height: 1.5)),
        ],
      ),
    );
  }
}