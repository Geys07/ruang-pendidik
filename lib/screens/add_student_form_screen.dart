import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class AddStudentFormScreen extends StatefulWidget {
  final Kelas? kelas;
  const AddStudentFormScreen({super.key, this.kelas});

  @override
  State<AddStudentFormScreen> createState() => _AddStudentFormScreenState();
}

class _AddStudentFormScreenState extends State<AddStudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nisController = TextEditingController();
  final _nameController = TextEditingController();
  Kelas? _selectedKelas;
  List<Kelas> _classList = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedKelas = widget.kelas;
    _fetchClasses();
  }

  Future<void> _fetchClasses() async {
    try {
      final res = await supabase.from('classes').select().order('name');
      final classes = (res as List).map((e) => Kelas.fromSupabase(e)).toList();
      setState(() {
        _classList = classes;
        if (_selectedKelas != null) {
          try { _selectedKelas = classes.firstWhere((c) => c.id == _selectedKelas!.id); } catch (_) {}
        }
      });
    } catch (_) {}
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedKelas == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih kelas dulu')));
      return;
    }

    // Ambil ID User yang sedang login
    final currentUserId = supabase.auth.currentUser?.id;
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Anda harus login untuk menambah siswa')));
      return;
    }


    setState(() => _isLoading = true);
    try {
      await supabase.from('students').insert({
        'id': _nisController.text.trim(),
        'name': _nameController.text.trim(),
        'class_name': _selectedKelas!.name,
        'user_id': currentUserId, // PERBAIKAN: Sertakan user_id
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Siswa berhasil ditambahkan')));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Tambah Siswa", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Center(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(color: PastelTheme.cardBlue, shape: BoxShape.circle),
                child: const Icon(Icons.person_add_rounded, size: 60, color: PastelTheme.primary),
              ),
            ),
            const SizedBox(height: 32),

            TextFormField(
              controller: _nisController,
              decoration: PastelTheme.inputDecoration("Nomor Induk Siswa (NIS)", icon: Icons.badge_rounded),
              keyboardType: TextInputType.number,
              validator: (val) => val!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nameController,
              decoration: PastelTheme.inputDecoration("Nama Lengkap", icon: Icons.person_rounded),
              validator: (val) => val!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),

            DropdownButtonFormField<Kelas>(
              value: _selectedKelas,
              decoration: PastelTheme.inputDecoration("Kelas", icon: Icons.class_rounded),
              items: _classList.map((c) => DropdownMenuItem(value: c, child: Text(c.name))).toList(),
              onChanged: (val) => setState(() => _selectedKelas = val),
            ),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveStudent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: PastelTheme.primary,
                  shape: const StadiumBorder(),
                  elevation: 4,
                  shadowColor: PastelTheme.primary.withOpacity(0.4),
                ),
                child: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text("SIMPAN DATA", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            )
          ],
        ),
      ),
    );
  }
}