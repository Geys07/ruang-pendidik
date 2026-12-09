import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:ruangpendidik/models/ai_models.dart';
import 'package:ruangpendidik/services/export_service.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class ResultViewerScreen extends StatefulWidget {
  final GeneratedContent content;

  const ResultViewerScreen({super.key, required this.content});

  @override
  State<ResultViewerScreen> createState() => _ResultViewerScreenState();
}

class _ResultViewerScreenState extends State<ResultViewerScreen> {
  bool _isExporting = false;

  Future<void> _exportToFile() async {
    setState(() => _isExporting = true);
    try {
      final path = await ExportService.export(widget.content);
      if (mounted && path != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Berhasil disimpan di: $path'), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal export: ${e.toString()}'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: Text(widget.content.topic, style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 80), // Tambah padding bawah
        child: _buildContentView(context),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isExporting ? null : _exportToFile,
        icon: _isExporting ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) : const Icon(Icons.download_rounded),
        label: Text(_isExporting ? 'MENGEXPOR...' : 'DOWNLOAD (.DOCX)'),
        backgroundColor: PastelTheme.primary,
      ),
    );
  }

  // ... (semua widget _build... lainnya sama persis seperti sebelumnya) ...
  Widget _buildContentView(BuildContext context) {
    try {
      switch (widget.content.type) {
        case 'QUIZ':
          final List<dynamic> quizData = json.decode(widget.content.jsonContent);
          return _buildQuizView(quizData);
        case 'RPP':
          final Map<String, dynamic> rppData = json.decode(widget.content.jsonContent);
          return _buildLessonPlanView(rppData);
        case 'RUBRIC':
          final Map<String, dynamic> rubricData = json.decode(widget.content.jsonContent);
          return _buildRubricView(rubricData);
        default:
          return Text("Tipe konten tidak dikenal: ${widget.content.type}");
      }
    } catch (e) {
      return _buildErrorView("Gagal mem-parsing konten JSON. Pastikan format dari AI sudah benar. Error: $e");
    }
  }

  Widget _buildErrorView(String message) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.red[50], borderRadius: PastelTheme.radius, border: Border.all(color: Colors.red.shade100)),
      child: Column(children: [
        Icon(Icons.error_outline_rounded, color: Colors.red[700], size: 40),
        const SizedBox(height: 16),
        const Text("Terjadi Kesalahan", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.red)),
        const SizedBox(height: 8),
        Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.red[800])),
      ]),
    );
  }

  // --- WIDGET UNTUK MENAMPILKAN QUIZ ---
  Widget _buildQuizView(List<dynamic> questions) {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: questions.length,
      itemBuilder: (context, index) {
        final question = questions[index] as Map<String, dynamic>;
        return _QuizItem(question: question, questionNumber: index + 1);
      },
    );
  }

  // --- WIDGET UNTUK MENAMPILKAN RPP / MODUL AJAR ---
  Widget _buildLessonPlanView(Map<String, dynamic> data) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRppSection("Informasi Umum", data['informasi_umum'] ?? {}),
        const SizedBox(height: 20),
        _buildRppSection("Komponen Inti", data['komponen_inti'] ?? {}),
        const SizedBox(height: 20),
        _buildRppKegiatanSection(data['kegiatan_pembelajaran'] ?? {}),
        const SizedBox(height: 20),
        _buildRppSection("Asesmen", data['asesmen'] ?? {}),
      ],
    );
  }

  // --- WIDGET UNTUK MENAMPILKAN RUBRIK ---
  Widget _buildRubricView(Map<String, dynamic> data) {
    final List<dynamic> rubricTable = data['tabel_rubrik'] ?? [];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(data['judul'] ?? 'Rubrik Penilaian', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text(data['deskripsi_tugas'] ?? 'Deskripsi tidak tersedia.', style: const TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 24),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: rubricTable.length,
          separatorBuilder: (context, index) => const SizedBox(height: 16),
          itemBuilder: (context, index) {
            final kriteria = rubricTable[index] as Map<String, dynamic>;
            final List<dynamic> levels = kriteria['level_penilaian'] ?? [];
            return Card(
              elevation: 2, shadowColor: Colors.black.withOpacity(0.1),
              shape: RoundedRectangleBorder(borderRadius: PastelTheme.radius),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("${kriteria['kriteria'] ?? 'Kriteria'} (Bobot: ${kriteria['bobot'] ?? '-'})".toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: PastelTheme.primary, fontSize: 14)),
                  const Divider(height: 24),
                  ...levels.map((level) {
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Chip(label: Text("${level['skor']}"), backgroundColor: Colors.amber[100]),
                      title: Text(level['label'] ?? 'Level', style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(level['deskripsi'] ?? 'Deskripsi level.'),
                    );
                  }),
                ]),
              ),
            );
          },
        ),
      ],
    );
  }

  // Helper untuk RPP
  Widget _buildRppSection(String title, Map<String, dynamic> sectionData) {
    return Card(
      elevation: 2, shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: PastelTheme.radius),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title.toUpperCase(), style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade500, fontSize: 12)),
            const Divider(height: 20),
            ...sectionData.entries.map((entry) {
              final String key = entry.key.replaceAll('_', ' ').capitalize();
              final value = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 2, child: Text(key, style: const TextStyle(fontWeight: FontWeight.bold))),
                  const SizedBox(width: 8),
                  Expanded(flex: 3, child: Text(value is List ? value.join(', ') : value.toString())),
                ]),
              );
            })
          ],
        ),
      ),
    );
  }

  // Helper spesifik untuk Kegiatan Pembelajaran RPP
  Widget _buildRppKegiatanSection(Map<String, dynamic> sectionData) {
     final List<dynamic> kegiatanInti = sectionData['kegiatan_inti'] ?? [];
    return Card(
      elevation: 2, shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: PastelTheme.radius),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('KEGIATAN PEMBELAJARAN', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey.shade500, fontSize: 12)),
            const Divider(height: 20),
            _buildRppKegiatanItem('Pendahuluan', sectionData['pendahuluan'] ?? ''),
            ...kegiatanInti.map((tahap) => _buildRppKegiatanItem(tahap['tahap'] ?? 'Tahap', tahap['kegiatan'] ?? '')),
            _buildRppKegiatanItem('Penutup', sectionData['penutup'] ?? ''),
          ],
        ),
      ),
    );
  }

  Widget _buildRppKegiatanItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title.toUpperCase(), style: TextStyle(color: PastelTheme.primary, fontWeight: FontWeight.bold, fontSize: 13)),
        const SizedBox(height: 4),
        Text(description),
      ]),
    );
  }
}

// --- WIDGET STATEFUL UNTUK ITEM QUIZ ---
class _QuizItem extends StatefulWidget {
  final Map<String, dynamic> question;
  final int questionNumber;
  const _QuizItem({required this.question, required this.questionNumber});

  @override
  __QuizItemState createState() => __QuizItemState();
}

class __QuizItemState extends State<_QuizItem> {
  bool _showAnswer = false;

  @override
  Widget build(BuildContext context) {
    final List<dynamic> options = widget.question['pilihan'] ?? [];
    return Card(
      elevation: 2, shadowColor: Colors.black.withOpacity(0.1),
      shape: RoundedRectangleBorder(borderRadius: PastelTheme.radius),
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Soal No. ${widget.questionNumber}', style: TextStyle(color: Colors.grey.shade500, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text(widget.question['soal'] ?? 'Soal tidak tersedia.', style: const TextStyle(fontSize: 16, height: 1.5)),
            const SizedBox(height: 16),
            ...options.map((option) {
              final String optString = option.toString();
              final isCorrect = optString.startsWith(widget.question['kunci'] ?? '~');
              return Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade200),
                  borderRadius: BorderRadius.circular(10),
                  color: _showAnswer && isCorrect ? Colors.green[50] : Colors.transparent,
                ),
                child: Row(children: [
                  if(_showAnswer && isCorrect) Icon(Icons.check_circle, color: Colors.green.shade700, size: 20),
                  if(_showAnswer && isCorrect) const SizedBox(width: 8),
                  Expanded(child: Text(optString)),
                ]),
              );
            }),
            const SizedBox(height: 16),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Lihat Kunci Jawaban', style: TextStyle(color: PastelTheme.primary, fontWeight: FontWeight.bold)),
              onExpansionChanged: (isExpanded) => setState(() => _showAnswer = isExpanded),
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text("Kunci: ${widget.question['kunci']}", style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    Text(widget.question['pembahasan'] ?? 'Pembahasan tidak tersedia.'),
                  ]),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}

// Helper extension
extension StringExtension on String {
    String capitalize() {
      return "${this[0].toUpperCase()}${substring(1).toLowerCase()}";
    }
}
