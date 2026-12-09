import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/providers/journal_settings_provider.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class JournalSettingsScreen extends StatelessWidget {
  const JournalSettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Pengaturan Jurnal', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Consumer<JournalSettingsProvider>(
        builder: (context, settings, child) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              // Info Card
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: BorderRadius.circular(16)),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Colors.blue),
                    const SizedBox(width: 12),
                    Expanded(child: Text("Atur kolom yang ingin ditampilkan saat membuat jurnal baru.", style: TextStyle(color: Colors.blue[900], fontSize: 13, height: 1.4))),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Settings Card
              Container(
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
                child: Column(
                  children: [
                    _buildSwitchTile("Mata Pelajaran", settings.showMapel, (val) => settings.toggleMapel(val)),
                    const Divider(height: 1, indent: 20, endIndent: 20),
                    _buildSwitchTile("Ringkasan Kehadiran", settings.showAttendanceSummary, (val) => settings.toggleAttendanceSummary(val)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, Function(bool) onChanged) {
    return SwitchListTile(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: PastelTheme.textDark)),
      value: value,
      onChanged: onChanged,
      activeColor: const Color(0xFFE040FB), // Ungu
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
    );
  }
}