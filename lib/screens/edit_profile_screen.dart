import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/widgets/user_avatar.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Nama file foto profil (digunakan oleh UserAvatar)
const String USER_PHOTO_FILENAME = 'user_profile_photo.webp';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final user = supabase.auth.currentUser;
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  bool _isLoading = false;
  String? _currentName;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  void _loadInitialData() {
    if (user == null) return;

    // Prioritas 1: 'display_name' (Nama custom)
    final customName = user!.userMetadata?['display_name'] as String?;
    // Prioritas 2: 'full_name' (Nama dari Google/Provider)
    final fullName = user!.userMetadata?['full_name'] as String?;
    final email = user!.email ?? '';

    _currentName = customName ?? fullName ?? email.split('@').first;
    _nameController.text = _currentName!;
  }

  // --- LOGIC FOTO PROFIL (LOCAL ONLY) ---
  Future<void> _processAndSaveLocalImage(ImageSource source) async {
    if (user == null) return;
    final picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 70);
    if (image == null) return;

    setState(() => _isLoading = true);
    try {
      final File sourceFile = File(image.path);

      // 1. Kompresi Gambar ke WEBP
      final Uint8List? result = await FlutterImageCompress.compressWithFile(
        sourceFile.absolute.path,
        minWidth: 200,
        minHeight: 200,
        quality: 60,
        format: CompressFormat.webp,
      );

      if (result == null) throw "Gagal memproses gambar";

      // 2. Simpan Lokal ke direktori aplikasi (menggunakan USER_PHOTO_FILENAME)
      final directory = await getApplicationDocumentsDirectory();
      final localPath = '${directory.path}/$USER_PHOTO_FILENAME';
      final localFile = File(localPath);
      await localFile.writeAsBytes(result);

      // 3. Notifikasi dan Sinyal Sukses
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto profil diperbarui secara lokal'), backgroundColor: Colors.green));
      }

    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengubah foto: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
      // Kirim sinyal sukses agar ProfileScreen me-refresh UI
      if (mounted) Navigator.pop(context, true);
    }
  }

  // --- FITUR BARU: HAPUS FOTO PROFIL ---
  Future<void> _deleteProfilePhoto() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Foto Profil?", style: TextStyle(fontWeight: FontWeight.bold)),
        content: const Text("Foto profil yang tersimpan secara lokal akan dihapus. Anda akan kembali menggunakan inisial nama."),
        actions: [
          TextButton(child: const Text("Batal"), onPressed: () => Navigator.pop(ctx, false)),
          TextButton(child: const Text("Hapus", style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    ) ?? false;

    if (confirm) {
      setState(() => _isLoading = true);
      try {
        final directory = await getApplicationDocumentsDirectory();
        final localPath = '${directory.path}/$USER_PHOTO_FILENAME';
        final localFile = File(localPath);

        if (await localFile.exists()) {
          await localFile.delete();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Foto profil berhasil dihapus'), backgroundColor: Colors.green));
          }
        } else {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Tidak ada foto profil yang dapat dihapus'), backgroundColor: Colors.orange));
          }
        }
      } catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus file: $e')));
      } finally {
        if (mounted) setState(() => _isLoading = false);
        // Kirim sinyal sukses agar ProfileScreen me-refresh UI
        if (mounted) Navigator.pop(context, true);
      }
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => SafeArea(
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Ganti Foto Profil", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildSourceOption(Icons.camera_alt_rounded, "Kamera", () => _processAndSaveLocalImage(ImageSource.camera)),
                  _buildSourceOption(Icons.photo_library_rounded, "Galeri", () => _processAndSaveLocalImage(ImageSource.gallery)),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSourceOption(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        onTap();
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

  // --- LOGIC UBAH NAMA (SIMPAN KE SUPABASE METADATA) ---
  Future<void> _saveName() async {
    if (!_formKey.currentState!.validate() || user == null) return;

    setState(() => _isLoading = true);
    final newName = _nameController.text.trim();

    try {
      // Update metadata field 'display_name' (untuk digunakan di seluruh aplikasi)
      await supabase.auth.updateUser(
          UserAttributes(
              data: {'display_name': newName}
          )
      );

      // Force user info refresh
      await supabase.auth.refreshSession();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nama pengguna berhasil diperbarui'), backgroundColor: Colors.green));
        Navigator.pop(context, true); // Signal success
      }
    } on AuthException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menyimpan nama: ${e.message}')));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Terjadi error: $e')));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = user?.email ?? '-';

    final initials = _currentName?.isNotEmpty == true ? _currentName!.split(' ').first[0] : email.substring(0, 1).toUpperCase();

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Edit Profil", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            // FOTO PROFIL (dengan Tombol Edit)
            Center(
              child: UserAvatar(
                radius: 60,
                initials: initials,
                fallbackEmail: email,
                canEdit: true,
                onEditTap: _showImageSourceSheet,
              ),
            ),
            const SizedBox(height: 16),

            // --- TOMBOL HAPUS FOTO PROFIL ---
            Center(
              child: TextButton.icon(
                onPressed: _isLoading ? null : _deleteProfilePhoto,
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text("Hapus Foto Profil", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 16),
            // --- AKHIR TOMBOL HAPUS FOTO PROFIL ---

            // FORM EDIT NAMA
            const Text("Nama Pengguna", style: TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _nameController,
              decoration: PastelTheme.inputDecoration("Nama yang akan ditampilkan di aplikasi"),
              validator: (val) => val!.trim().isEmpty ? 'Nama tidak boleh kosong' : null,
            ),
            const SizedBox(height: 16),

            // EMAIL (Read Only)
            const Text("Alamat Email", style: TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: email,
              readOnly: true,
              decoration: PastelTheme.inputDecoration("Email").copyWith(
                fillColor: Colors.grey[100],
              ),
            ),

            const SizedBox(height: 40),

            // TOMBOL SIMPAN
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveName,
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("SIMPAN PERUBAHAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}