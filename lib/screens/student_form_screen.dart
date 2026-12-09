import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/kelas_model.dart';

class StudentFormScreen extends StatefulWidget {
  final Student? student; // Jika null = Mode Tambah, Jika ada = Mode Edit
  final Kelas currentClass; // Kelas saat ini (default)

  const StudentFormScreen({super.key, this.student, required this.currentClass});

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();

  // Controller
  late TextEditingController _nisController;
  late TextEditingController _nameController;

  // Dropdown Values
  String? _selectedGender;
  String? _selectedClassId; // ID Kelas
  List<Kelas> _classList = [];

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Isi data awal jika mode edit
    _nisController = TextEditingController(text: widget.student?.id ?? '');
    _nameController = TextEditingController(text: widget.student?.name ?? '');
    _selectedClassId = widget.currentClass.id.toString(); // Default kelas saat ini

    // TODO: Load gender dari DB jika ada kolom gender di tabel students
    // _selectedGender = widget.student?.gender ?? 'Pria';
    _selectedGender = 'Pria'; // Default sementara

    _fetchClasses();
  }

  Future<void> _fetchClasses() async {
    try {
      final res = await supabase.from('classes').select().order('name');
      final classes = (res as List).map((e) => Kelas.fromSupabase(e)).toList();
      setState(() {
        _classList = classes;
      });
    } catch (e) {
      debugPrint("Error fetching classes: $e");
    }
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      // Cari nama kelas berdasarkan ID yang dipilih
      final selectedKelasName = _classList.firstWhere((c) => c.id == _selectedClassId).name;

      if (widget.student != null) {
        // MODE EDIT
        await supabase.from('students').update({
          'id': _nisController.text, // Jika NIS boleh diubah (hati-hati primary key)
          'name': _nameController.text,
          'class_name': selectedKelasName,
          // 'gender': _selectedGender, // Tambahkan kolom gender di DB jika perlu
        }).eq('id', widget.student!.id); // Where ID lama

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data siswa diperbarui')));
          Navigator.pop(context, true); // Return true = sukses
        }
      } else {
        // MODE TAMBAH (Opsional)
        await supabase.from('students').insert({
          'id': _nisController.text,
          'name': _nameController.text,
          'class_name': selectedKelasName,
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.student != null;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text(isEdit ? "Form Siswa" : "Tambah Siswa", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // HEADER ICON
              CircleAvatar(
                radius: 40,
                backgroundColor: Colors.indigo[50],
                child: const Icon(Icons.person_add_alt_1, size: 40, color: Colors.indigo),
              ),
              const SizedBox(height: 16),
              Text(isEdit ? "Edit Student" : "New Student", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text("Update student information", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 24),

              // BAGIAN INFORMASI PRIBADI
              _buildSectionTitle(Icons.person_outline, "Informasi Pribadi"),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel("Nomor Induk Siswa"),
                      TextFormField(
                        controller: _nisController,
                        // Jika NIS adalah Primary Key, mungkin sebaiknya readOnly saat Edit
                        // readOnly: isEdit,
                        decoration: _inputDecoration("Contoh: 12345"),
                        validator: (val) => val!.isEmpty ? 'NIS wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),

                      _buildLabel("Nama Siswa"),
                      TextFormField(
                        controller: _nameController,
                        decoration: _inputDecoration("Nama Lengkap"),
                        validator: (val) => val!.isEmpty ? 'Nama wajib diisi' : null,
                      ),
                      const SizedBox(height: 16),

                      _buildLabel("Jenis Kelamin"),
                      DropdownButtonFormField<String>(
                        value: _selectedGender,
                        decoration: _inputDecoration("Pilih Gender"),
                        items: ['Pria', 'Wanita'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                        onChanged: (val) => setState(() => _selectedGender = val),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              // BAGIAN INFORMASI KELAS
              _buildSectionTitle(Icons.home_work_outlined, "Informasi Kelas"),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                elevation: 0,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLabel("Kelas"),
                      DropdownButtonFormField<String>(
                        value: _selectedClassId,
                        decoration: _inputDecoration("Pilih Kelas"),
                        items: _classList.map((e) => DropdownMenuItem(value: e.id, child: Text(e.name))).toList(),
                        onChanged: (val) => setState(() => _selectedClassId = val),
                        validator: (val) => val == null ? 'Kelas wajib dipilih' : null,
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // TOMBOL SIMPAN
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveStudent,
                  icon: _isLoading ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.save_outlined),
                  label: const Text("Simpan", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5C6BC0), // Warna Indigo
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // FOOTER NOTE
              Row(
                children: const [
                  Icon(Icons.info_outline, size: 16, color: Colors.grey),
                  SizedBox(width: 8),
                  Expanded(child: Text("Semua field wajib diisi. Pastikan data benar.", style: TextStyle(fontSize: 12, color: Colors.grey))),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(IconData icon, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF5C6BC0)),
          const SizedBox(width: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 12, color: Colors.black54)),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: Color(0xFF5C6BC0))),
    );
  }
}