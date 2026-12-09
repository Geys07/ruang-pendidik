import 'package:flutter/material.dart';
import 'package:ruangpendidik/database/ai_db_helper.dart';
import 'package:ruangpendidik/models/ai_models.dart';
import 'package:ruangpendidik/services/ai_service.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'dart:convert';

class RppGeneratorScreen extends StatefulWidget {
  const RppGeneratorScreen({super.key});

  @override
  State<RppGeneratorScreen> createState() => _RppGeneratorScreenState();
}

class _RppGeneratorScreenState extends State<RppGeneratorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _aiService = AiService();
  final _dbHelper = AiDbHelper();

  final _mapelController = TextEditingController();
  final _jenjangController = TextEditingController();
  final _topikController = TextEditingController();
  final _tujuanController = TextEditingController();

  String _selectedModel = 'Problem-Based Learning (PBL)';
  String _selectedGayaBahasa = 'Formal'; // <-- BARU
  bool _isLoading = false;

  @override
  void dispose() {
    _mapelController.dispose();
    _jenjangController.dispose();
    _topikController.dispose();
    _tujuanController.dispose();
    super.dispose();
  }

  Future<void> _generateRpp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final jsonContent = await _aiService.generateLessonPlan(
        mapel: _mapelController.text,
        jenjang: _jenjangController.text,
        topik: _topikController.text,
        tujuan: _tujuanController.text,
        modelPembelajaran: _selectedModel,
        gayaBahasa: _selectedGayaBahasa, // <-- BARU
      );
      
      final decoded = json.decode(jsonContent);
      if (decoded is! Map) throw const FormatException('AI response is not a Map');

      final newContent = GeneratedContent(
        type: 'RPP',
        subject: _mapelController.text,
        topic: _topikController.text,
        createdAt: DateTime.now(),
        jsonContent: jsonContent,
      );

      await _dbHelper.insertHistory(newContent);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Modul Ajar berhasil dibuat!'), backgroundColor: Colors.green));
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
           errorMessage = 'Gagal membuat Modul Ajar: ${e.toString()}';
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
        title: const Text('Generator Modul Ajar', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _buildSectionCard([
              _buildHeader('Detail Modul Ajar', Icons.article_rounded, Colors.blue.shade700),
              _buildTextField(_mapelController, 'Mata Pelajaran', 'Contoh: Biologi'),
              _buildTextField(_jenjangController, 'Fase / Jenjang / Kelas', 'Contoh: Fase E / SMA Kelas 10'),
              _buildTextField(_topikController, 'Topik / Bab', 'Contoh: Keanekaragaman Hayati'),
              _buildTextField(_tujuanController, 'Tujuan Pembelajaran', 'Contoh: Peserta didik dapat mengklasifikasikan...', maxLines: 3),
            ]),
            const SizedBox(height: 20),
            _buildSectionCard([
              _buildHeader('Metodologi', Icons.insights_rounded, Colors.green.shade700),
              _buildDropdown('Model Pembelajaran', [
                'Problem-Based Learning (PBL)',
                'Project-Based Learning (PjBL)',
                'Discovery Learning',
                'Inquiry Learning',
                'Contextual Teaching and Learning (CTL)',
              ], _selectedModel, (val) => setState(() => _selectedModel = val!)),
            ]),
            const SizedBox(height: 20),
            _buildSectionCard([
              _buildHeader('Pengaturan Lanjutan', Icons.tune_rounded, Colors.purple.shade700),
              _buildDropdown('Gaya Bahasa', ['Formal', 'Kasual', 'Sederhana'], _selectedGayaBahasa, (val) => setState(() => _selectedGayaBahasa = val!)),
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
            label: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Text('GENERATE MODUL AJAR', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
            onPressed: _isLoading ? null : _generateRpp,
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 8, shadowColor: PastelTheme.primary.withOpacity(0.5)),
          ),
        ),
      ),
    );
  }

  // ... (helper widgets tidak berubah) ...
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

  Widget _buildTextField(TextEditingController controller, String label, String hint, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        textCapitalization: TextCapitalization.sentences,
        decoration: PastelTheme.inputDecoration(label, hintText: hint),
        validator: (val) => val == null || val.isEmpty ? '$label tidak boleh kosong' : null,
      ),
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
}
