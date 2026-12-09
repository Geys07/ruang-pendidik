import 'package:flutter/material.dart';
import 'package:ruangpendidik/screens/create_journal_screen.dart'; // PERBAIKAN: Import CreateJournalScreen
import 'package:ruangpendidik/theme/pastel_theme.dart';

class JournalInfoScreen extends StatelessWidget {
  const JournalInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Tentang Jurnal", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.close_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: PastelTheme.cardPurple, shape: BoxShape.circle),
              child: const Icon(Icons.menu_book_rounded, size: 80, color: Colors.purple),
            ),
            const SizedBox(height: 32),
            const Text("Jurnal Mengajar Digital", style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: PastelTheme.textDark), textAlign: TextAlign.center),
            const SizedBox(height: 16),
            const Text(
              "Catat kegiatan belajar mengajar harian Anda dengan mudah. Fitur ini otomatis mencatat kehadiran, dan Anda bisa menambahkan info tambahan seperti Metode, Media, atau Catatan Khusus.",
              style: TextStyle(color: Colors.grey, fontSize: 15, height: 1.6),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 48),
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton.icon(
                // PERBAIKAN: Langsung arahkan ke CreateJournalScreen
                onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const CreateJournalScreen())),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text("Buat Jurnal Baru", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
              ),
            )
          ],
        ),
      ),
    );
  }
}