import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:excel/excel.dart' as xls;
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:url_launcher/url_launcher.dart';

class ImportStudentsScreen extends StatefulWidget {
  final Kelas kelas;
  const ImportStudentsScreen({super.key, required this.kelas});

  @override
  State<ImportStudentsScreen> createState() => _ImportStudentsScreenState();
}

class _ImportStudentsScreenState extends State<ImportStudentsScreen> {
  File? _selectedFile;
  bool _isUploading = false;
  String? _statusMessage;

  final String _templateUrl =
      'https://www.dropbox.com/scl/fi/nftzs3fvct6gdm11w6n62/student-template-id-1.xlsx?rlkey=qiwsjovd75uauiuz28tee8koc&st=oahm5p4k&dl=1';

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['xlsx'],
    );

    if (result != null) {
      setState(() {
        _selectedFile = File(result.files.single.path!);
        _statusMessage = null;
      });
    }
  }

  Future<void> _uploadData() async {
    if (_selectedFile == null) return;

    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Anda harus login untuk mengimpor siswa')));
      return;
    }

    setState(() {
      _isUploading = true;
      _statusMessage = "Membaca file...";
    });

    try {
      var bytes = _selectedFile!.readAsBytesSync();
      var excel = xls.Excel.decodeBytes(bytes);

      List<Map<String, dynamic>> studentsToAdd = [];
      bool isFirstRow = true;

      for (var table in excel.tables.keys) {
        for (var row in excel.tables[table]!.rows) {
          if (isFirstRow) {
            isFirstRow = false;
            if (row.isNotEmpty && row[0]?.value.toString().toLowerCase().contains('nis') == true)
            continue;
          }

          if (row.isEmpty) continue;

          var nisCell = row[0];
          var nameCell = row[1];
          var genderCell = row[2];

          if (nisCell?.value.toString().toLowerCase() == 'nis') continue;

          if (nisCell != null && nameCell != null) {
            String nis = nisCell.value.toString().trim();
            String nama = nameCell.value.toString().trim();
            String gender = genderCell?.value.toString().trim() ?? 'Laki-laki''Perempuan';


            if (nis.isNotEmpty && nama.isNotEmpty) {
              studentsToAdd.add({
                'id': nis,
                'name': nama,
                'class_name': widget.kelas.name,
                'user_id': currentUserId, // PERBAIKAN: Sertakan user_id
                'gender': gender,
              });
            }
          }
        }
      }

      if (studentsToAdd.isNotEmpty) {
        setState(() => _statusMessage = "Mengupload ${studentsToAdd.length} siswa...");
        await supabase.from('students').upsert(studentsToAdd);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Import Berhasil!'), backgroundColor: Colors.green));
          Navigator.pop(context);
        }
      } else {
        setState(() => _statusMessage = "Tidak ada data valid ditemukan.");
      }

    } catch (e) {
      setState(() => _statusMessage = "Error: $e");
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _downloadTemplate() async {
    setState(() => _isUploading = true);
    final Uri uri = Uri.parse(_templateUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (mounted) setState(() => _statusMessage = "Mengarahkan ke tautan download...");
    } else {
      if (mounted) setState(() => _statusMessage = 'Gagal membuka tautan. Pastikan Anda terhubung ke internet.');
    }
    setState(() => _isUploading = false);
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Import Siswa", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // INSTRUCTION CARD & DOWNLOAD BUTTON
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: PastelTheme.radius),
              child: Column(
                children: [
                  const Icon(Icons.table_view_rounded, size: 48, color: PastelTheme.primary),
                  const SizedBox(height: 16),
                  const Text("Kelas Tujuan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.primary)),
                  const SizedBox(height: 4),
                  Text(widget.kelas.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22, color: PastelTheme.textDark)),
                  const Divider(height: 30),
                  const Text("Pastikan format file Anda sesuai template yang tersedia.", textAlign: TextAlign.center, style: TextStyle(color: PastelTheme.textDark)),
                  const SizedBox(height: 16),

                  // TOMBOL DOWNLOAD TEMPLATE
                  SizedBox(
                    width: double.infinity,
                    child: TextButton.icon(
                      onPressed: _isUploading ? null : _downloadTemplate,
                      icon: const Icon(Icons.cloud_download_rounded, size: 20),
                      label: const Text("DOWNLOAD TEMPLATE", style: TextStyle(fontWeight: FontWeight.bold)),
                      style: TextButton.styleFrom(backgroundColor: Colors.white, foregroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 2),
                    ),
                  )
                ],
              ),
            ),
            const SizedBox(height: 32),

            // UPLOAD AREA
            GestureDetector(
              onTap: _isUploading ? null : _pickFile,
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: PastelTheme.radius,
                    border: Border.all(color: _selectedFile != null ? Colors.green : Colors.grey.shade300, width: 2),
                    boxShadow: [PastelTheme.shadow]
                ),
                child: _selectedFile == null
                    ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.upload_file_rounded, size: 40, color: Colors.grey.shade400),
                  const SizedBox(height: 8),
                  Text("Pilih File Excel (.xlsx)", style: TextStyle(color: Colors.grey.shade600, fontWeight: FontWeight.bold))
                ])
                    : Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.check_circle_rounded, size: 40, color: Colors.green),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(_selectedFile!.path.split('/').last, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  TextButton(onPressed: _pickFile, child: const Text("Ganti File"))
                ]),
              ),
            ),

            if (_statusMessage != null)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Text(_statusMessage!, textAlign: TextAlign.center, style: TextStyle(color: _statusMessage!.contains("Error") ? Colors.red : Colors.blue, fontWeight: FontWeight.bold)),
              ),

            const Spacer(),
            SizedBox(
              height: 55,
              child: ElevatedButton(
                onPressed: (_selectedFile != null && !_isUploading) ? _uploadData : null,
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
                child: _isUploading ? const CircularProgressIndicator(color: Colors.white) : const Text("IMPORT SEKARANG", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            )
          ],
        ),
      ),
    );
  }
}