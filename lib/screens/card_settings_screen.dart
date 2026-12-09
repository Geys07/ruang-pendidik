import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/providers/card_settings_provider.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class CardSettingsScreen extends StatefulWidget {
  // --- PERBAIKAN: Tambahkan parameter title ---
  final String title;
  const CardSettingsScreen({super.key, this.title = "Pengaturan Kartu"});
  // --- AKHIR PERBAIKAN ---

  @override
  State<CardSettingsScreen> createState() => _CardSettingsScreenState();
}

class _CardSettingsScreenState extends State<CardSettingsScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final settings = Provider.of<CardSettingsProvider>(context, listen: false);
    _nameController.text = settings.schoolName;
    _addressController.text = settings.schoolAddress;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _saveSettings() {
    Provider.of<CardSettingsProvider>(context, listen: false).updateSchoolName(_nameController.text);
    Provider.of<CardSettingsProvider>(context, listen: false).updateSchoolAddress(_addressController.text);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengaturan disimpan'), backgroundColor: Colors.green));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<CardSettingsProvider>(context);

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        // --- PERBAIKAN: Gunakan widget.title ---
        title: Text(widget.title, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        // --- AKHIR PERBAIKAN ---
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Informasi Sekolah", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 16),

            // CARD FORM
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
              child: Column(
                children: [
                  TextFormField(controller: _nameController, decoration: PastelTheme.inputDecoration("Nama Sekolah", icon: Icons.school_rounded)),
                  const SizedBox(height: 16),
                  TextFormField(controller: _addressController, decoration: PastelTheme.inputDecoration("Alamat Sekolah", icon: Icons.location_on_rounded), maxLines: 2),
                  const SizedBox(height: 24),

                  // LOGO UPLOAD
                  Row(
                    children: [
                      Container(
                        width: 60, height: 60,
                        decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade300)),
                        child: settings.schoolLogoFile != null
                            ? ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(settings.schoolLogoFile!, fit: BoxFit.cover))
                            : const Icon(Icons.image_not_supported_rounded, color: Colors.grey),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => settings.pickSchoolLogo(),
                          icon: const Icon(Icons.upload_rounded),
                          label: const Text("Pilih Logo"),
                          style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              side: BorderSide(color: PastelTheme.primary),
                              foregroundColor: PastelTheme.primary,
                              shape: const StadiumBorder()
                          ),
                        ),
                      )
                    ],
                  )
                ],
              ),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton.icon(
                onPressed: _saveSettings,
                icon: const Icon(Icons.save_rounded, color: Colors.white),
                label: const Text("Simpan Pengaturan", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
              ),
            )
          ],
        ),
      ),
    );
  }
}