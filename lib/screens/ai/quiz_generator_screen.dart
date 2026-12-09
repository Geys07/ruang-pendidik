import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ruangpendidik/database/ai_db_helper.dart';
import 'package:ruangpendidik/models/ai_models.dart';
import 'package:ruangpendidik/services/ai_service.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'dart:convert'; // Untuk menangani FormatException

class QuizGeneratorScreen extends StatefulWidget {
  const QuizGeneratorScreen({super.key});

  @override
  State<QuizGeneratorScreen> createState() => _QuizGeneratorScreenState();
}

class _QuizGeneratorScreenState extends State<QuizGeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _aiService = AiService();
  final _dbHelper = AiDbHelper();

  final _mapelController = TextEditingController();
  final _jenjangController = TextEditingController();
  final _topikController = TextEditingController();
  final _jumlahController = TextEditingController(text: '5');

  String _selectedKesulitan = 'Sedang';
  String _selectedBloom = 'C3 (Aplikasi)';
  String _selectedGayaBahasa = 'Formal';
  File? _imageFile;
  bool _isLoading = false;

  @override
  void dispose() {
    _mapelController.dispose();
    _jenjangController.dispose();
    _topikController.dispose();
    _jumlahController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final XFile? pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() => _imageFile = File(pickedFile.path));
    }
  }

  Future<void> _generateQuiz() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final jsonContent = await _aiService.generateQuiz(
        mapel: _mapelController.text,
        jenjang: _jenjangController.text,
        topik: _topikController.text,
        kesulitan: _selectedKesulitan,
        bloom: _selectedBloom.split(' ').first,
        jumlah: int.parse(_jumlahController.text),
        gayaBahasa: _selectedGayaBahasa,
        imageBytes: _imageFile != null ? await _imageFile!.readAsBytes() : null,
      );

      final decoded = json.decode(jsonContent);
      if (decoded is! List) throw const FormatException('AI response is not a List');

      final newContent = GeneratedContent(
        type: 'QUIZ',
        subject: _mapelController.text,
        topic: _topikController.text,
        createdAt: DateTime.now(),
        jsonContent: jsonContent,
      );

      await _dbHelper.insertHistory(newContent);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Bank soal berhasil dibuat!'), backgroundColor: Colors.green));
        Navigator.pop(context, true);
      }

    } catch (e) {
      if (mounted) {
        String errorMessage = 'Terjadi kesalahan. Silakan coba lagi.';
        if (e is FormatException) {
          errorMessage = 'Gagal memproses format dari AI. Coba ubah parameter Anda dan generate ulang.';
        } else if (e.toString().contains('API key')) {
          errorMessage = 'Kunci API Google Gemini tidak valid atau belum diatur di ai_service.dart.';
        } else {
          errorMessage = 'Gagal membuat soal: ${e.toString()}';
        }
        _showErrorDialog(errorMessage);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showErrorDialog(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Icon(Icons.error_outline_rounded, color: Colors.red.shade700, size: 48),
        title: const Text('Generate Gagal', style: TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message, textAlign: TextAlign.center),
        actions: [
          TextButton(child: const Text('Mengerti'), onPressed: () => Navigator.pop(context)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Generator Bank Soal', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildSectionCard([
              _buildHeader('Detail Soal', Icons.notes_rounded, Colors.blue.shade700),
              _buildTextField(_mapelController, 'Mata Pelajaran', 'Contoh: Matematika'),
              _buildTextField(_jenjangController, 'Jenjang / Kelas', 'Contoh: SMA Kelas 10'),
              _buildTextField(_topikController, 'Topik / Bab', 'Contoh: Persamaan Kuadrat'),
            ]),
            const SizedBox(height: 20),
            _buildSectionCard([
              _buildHeader('Kriteria Soal', Icons.rule_rounded, Colors.green.shade700),
              _buildDropdown('Tingkat Kesulitan', ['Mudah', 'Sedang', 'Sulit'], _selectedKesulitan, (val) => setState(() => _selectedKesulitan = val!)),
              _buildDropdown('Taksonomi Bloom', [
                'C1 (Mengingat)', 'C2 (Memahami)', 'C3 (Aplikasi)',
                'C4 (Analisis)', 'C5 (Evaluasi)', 'C6 (Mencipta)'
              ], _selectedBloom, (val) => setState(() => _selectedBloom = val!)),
              _buildTextField(
                _jumlahController, 'Jumlah Soal', '',
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Jumlah soal wajib diisi';
                  final n = int.tryParse(val);
                  if (n == null) return 'Harap masukkan angka yang valid';
                  if (n <= 0) return 'Jumlah harus lebih dari 0';
                  if (n > 20) return 'Maksimal 20 soal per generate';
                  return null;
                },
              ),
            ]),
            const SizedBox(height: 20),
            _buildSectionCard([
              _buildHeader('Pengaturan Lanjutan', Icons.tune_rounded, Colors.purple.shade700),
              _buildDropdown('Gaya Bahasa', ['Formal', 'Kasual', 'Sederhana'], _selectedGayaBahasa, (val) => setState(() => _selectedGayaBahasa = val!)),
            ]),
            const SizedBox(height: 20),
            _buildSectionCard([
              _buildHeader('Konteks Tambahan (Opsional)', Icons.image_rounded, Colors.orange.shade700),
              _buildImagePicker(),
            ]),
            const SizedBox(height: 100), // Spacer for FAB
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity, height: 56,
          child: ElevatedButton.icon(
            icon: _isLoading ? const SizedBox.shrink() : const Icon(Icons.auto_awesome_rounded, color: Colors.white),
            label: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('GENERATE SOAL', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            onPressed: _isLoading ? null : _generateQuiz,
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 8, shadowColor: PastelTheme.primary.withOpacity(0.5)),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, String hint, {TextInputType keyboardType = TextInputType.text, String? Function(String?)? validator, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        // PERBAIKAN: Menggunakan parameter hintText, bukan hint
        decoration: PastelTheme.inputDecoration(label, hintText: hint),
        validator: validator ?? (val) => val == null || val.isEmpty ? '$label tidak boleh kosong' : null,
        textCapitalization: TextCapitalization.sentences,
      ),
    );
  }

  Widget _buildSectionCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: children),
    );
  }

  Widget _buildHeader(String title, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(title, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 14)),
      ]),
    );
  }

  Widget _buildDropdown(String label, List<String> items, String value, ValueChanged<String?> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: DropdownButtonFormField<String>(
        value: value,
        items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
        onChanged: onChanged,
        decoration: PastelTheme.inputDecoration(label),
        isExpanded: true,
      ),
    );
  }

  Widget _buildImagePicker() {
    return Column(
      children: [
        if (_imageFile != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12.0),
            child: ClipRRect(borderRadius: PastelTheme.radius, child: Image.file(_imageFile!, height: 150, width: double.infinity, fit: BoxFit.cover)),
          ),
        OutlinedButton.icon(
          icon: Icon(_imageFile == null ? Icons.add_photo_alternate_outlined : Icons.edit_outlined),
          label: Text(_imageFile == null ? 'Pilih Gambar' : 'Ganti Gambar'),
          onPressed: _pickImage,
          style: OutlinedButton.styleFrom(minimumSize: const Size(double.infinity, 50), foregroundColor: PastelTheme.primary, side: BorderSide(color: PastelTheme.primary.withOpacity(0.5)), shape: RoundedRectangleBorder(borderRadius: PastelTheme.radius)),
        ),
      ],
    );
  }
}