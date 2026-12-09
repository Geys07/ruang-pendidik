import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:ruangpendidik/screens/student_form_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

// PENTING: Nama class diubah menjadi StudentDetailScreen agar sinkron dengan file lain
class StudentDetailScreen extends StatefulWidget {
  final Student student;
  final Kelas kelas;

  const StudentDetailScreen({super.key, required this.student, required this.kelas});

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late Student _student;
  bool _isLoading = false;
  File? _localImageFile;

  @override
  void initState() {
    super.initState();
    _student = widget.student;
    _loadProfilePicture();
  }

  Future<void> _loadProfilePicture() async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final photoDir = Directory('${directory.path}/student_photos');
      if (!await photoDir.exists()) await photoDir.create(recursive: true);

      final filePath = '${photoDir.path}/${_student.id}.webp';
      final file = File(filePath);

      if (await file.exists()) {
        if (mounted) setState(() => _localImageFile = file);
      } else {
        // Jika tidak ada di lokal, coba download dari Supabase
        try {
          final Uint8List? data = await supabase.storage.from('foto-siswa').download('${_student.id}.webp');
          if (data != null) {
            await file.writeAsBytes(data);
            if (mounted) setState(() => _localImageFile = file);
          }
        } catch (_) {
          // File tidak ada di server, biarkan null (pakai default avatar)
        }
      }
    } catch (_) {}
  }

  Future<void> _processAndUploadImage(XFile imageFile) async {
    setState(() => _isLoading = true);
    try {
      final File sourceFile = File(imageFile.path);

      // Kompresi Gambar
      final Uint8List? result = await FlutterImageCompress.compressWithFile(
        sourceFile.absolute.path,
        minWidth: 400,
        minHeight: 400,
        quality: 50,
        format: CompressFormat.webp,
      );

      if (result == null) throw "Gagal memproses gambar";

      // Simpan Lokal
      final directory = await getApplicationDocumentsDirectory();
      final photoDir = Directory('${directory.path}/student_photos');
      if (!await photoDir.exists()) await photoDir.create(recursive: true);

      final localPath = '${photoDir.path}/${_student.id}.webp';
      final localFile = File(localPath);
      await localFile.writeAsBytes(result);

      // Update UI Lokal segera
      setState(() {
        _localImageFile = localFile;
        // Bersihkan cache agar gambar baru muncul
        PaintingBinding.instance.imageCache.clear();
      });

      // Upload ke Server Supabase
      await supabase.storage.from('foto-siswa').uploadBinary(
          '${_student.id}.webp',
          result,
          fileOptions: const FileOptions(upsert: true)
      );

      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto diperbarui'), backgroundColor: Colors.green));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _changeProfilePicture() async {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Ganti Foto Profil", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildSourceOption(Icons.camera_alt_rounded, "Kamera", ImageSource.camera),
                _buildSourceOption(Icons.photo_library_rounded, "Galeri", ImageSource.gallery),
              ],
            )
          ],
        ),
      ),
    );
  }

  Widget _buildSourceOption(IconData icon, String label, ImageSource source) {
    return InkWell(
      onTap: () async {
        Navigator.pop(context);
        final picker = ImagePicker();
        final XFile? image = await picker.pickImage(source: source);
        if (image != null) {
          _processAndUploadImage(image);
        }
      },
      child: Column(
        children: [
          CircleAvatar(radius: 30, backgroundColor: PastelTheme.cardBlue, child: Icon(icon, color: PastelTheme.primary)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold))
        ],
      ),
    );
  }

  Future<void> _deleteStudent() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Siswa?"),
        content: Text("Yakin ingin menghapus ${_student.name}?"),
        actions: [
          TextButton(child: const Text("Batal"), onPressed: () => Navigator.pop(ctx, false)),
          TextButton(child: const Text("Hapus", style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    ) ?? false;

    if (confirm) {
      setState(() => _isLoading = true);
      try {
        // Hapus data dari DB
        await supabase.from('students').delete().eq('id', _student.id);

        // Hapus Foto dari Storage Server
        try { await supabase.storage.from('foto-siswa').remove(['${_student.id}.webp']); } catch (_) {}

        // Hapus Foto Lokal
        if (_localImageFile != null && await _localImageFile!.exists()) await _localImageFile!.delete();

        if (mounted) {
          // PERBAIKAN: Mengembalikan 'true' untuk sinyal refresh
          Navigator.pop(context, true);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Siswa dihapus'), backgroundColor: Colors.green));
        }
      } catch (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
        }
      }
    }
  }

  Future<void> _editStudentName() async {
    // Navigasi ke Form Edit
    final result = await Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => StudentFormScreen(student: _student, currentClass: widget.kelas))
    );

    // Jika ada update (result == true), refresh data
    if (result == true) {
      try {
        final res = await supabase.from('students').select().eq('id', _student.id).single();
        setState(() => _student = Student.fromSupabase(res));
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Profil Siswa", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // Card Foto & Info Utama
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(32), boxShadow: [PastelTheme.shadow]),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _changeProfilePicture,
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: PastelTheme.cardPurple,
                            // Tampilkan foto lokal jika ada, jika tidak null
                            backgroundImage: _localImageFile != null ? FileImage(_localImageFile!) : null,
                            // Jika foto null, tampilkan Icon default
                            child: _localImageFile == null
                                ? Text(_student.name.isNotEmpty ? _student.name[0].toUpperCase() : '?', style: const TextStyle(fontSize: 40, color: Colors.purple))
                                : null,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(color: PastelTheme.primary, shape: BoxShape.circle),
                          child: const Icon(Icons.camera_alt_rounded, color: Colors.white, size: 20),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(_student.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: PastelTheme.textDark), textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(color: PastelTheme.cardGreen, borderRadius: BorderRadius.circular(20)),
                      child: Text(_student.className, style: TextStyle(color: Colors.green[700], fontWeight: FontWeight.bold))
                  ),
                  const SizedBox(height: 32),
                  // Barcode
                  BarcodeWidget(barcode: Barcode.code128(), data: _student.id, width: 200, height: 70, drawText: false),
                  const SizedBox(height: 8),
                  Text(_student.id, style: const TextStyle(letterSpacing: 3, fontWeight: FontWeight.w600, color: Colors.grey)),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Menu Aksi
            Container(
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
              child: Column(children: [
                _buildMenuTile(Icons.edit_rounded, "Edit Data Siswa", Colors.orange, _editStudentName),
                const Divider(height: 1, indent: 20, endIndent: 20),
                _buildMenuTile(Icons.delete_rounded, "Hapus Siswa", Colors.red, _deleteStudent),
              ]),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMenuTile(IconData icon, String title, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap, contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}