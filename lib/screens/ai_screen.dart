import 'package:flutter/material.dart';
import 'package:ruangpendidik/database/ai_db_helper.dart';
import 'package:ruangpendidik/models/ai_models.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:intl/intl.dart';

// --- IMPORTS --- 
import 'package:ruangpendidik/screens/ai/quiz_generator_screen.dart';
import 'package:ruangpendidik/screens/ai/rpp_generator_screen.dart';
import 'package:ruangpendidik/screens/ai/rubric_generator_screen.dart';
import 'package:ruangpendidik/screens/ai/result_viewer_screen.dart'; // <-- AKTIFKAN INI

class AiScreen extends StatefulWidget {
  const AiScreen({super.key});

  @override
  State<AiScreen> createState() => _AiScreenState();
}

class _AiScreenState extends State<AiScreen> {
  late Future<List<GeneratedContent>> _historyFuture;
  final AiDbHelper _dbHelper = AiDbHelper();

  @override
  void initState() {
    super.initState();
    _refreshHistory();
  }

  void _refreshHistory() {
    setState(() {
      _historyFuture = _dbHelper.getHistory();
    });
  }

  void _navigateToGenerator(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen))
        .then((result) {
          if (result == true) {
            _refreshHistory();
          }
        });
  }

  // --- PERUBAHAN DI SINI ---
  void _navigateToResultViewer(GeneratedContent content) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => ResultViewerScreen(content: content)));
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('AI Generator', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _buildHeader(),
          const SizedBox(height: 24),
          _buildGeneratorMenu(),
          const SizedBox(height: 32),
          _buildHistorySection(),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: PastelTheme.primary.withOpacity(0.1),
        borderRadius: PastelTheme.radius,
      ),
      child: Row(
        children: [
          Icon(Icons.auto_awesome_rounded, size: 40, color: PastelTheme.primary),
          const SizedBox(width: 16),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pusat AI Guru', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
                SizedBox(height: 4),
                Text('Buat soal, RPP, dan rubrik penilaian secara otomatis.', style: TextStyle(fontSize: 14, color: PastelTheme.textGrey)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGeneratorMenu() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Pilih Generator', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          children: [
            _buildMenuButton(
              icon: Icons.quiz_rounded,
              label: 'Bank Soal',
              color: PastelTheme.cardBlue,
              iconColor: Colors.blue.shade700,
              onPressed: () => _navigateToGenerator(const QuizGeneratorScreen()),
            ),
            _buildMenuButton(
              icon: Icons.article_rounded,
              label: 'Modul Ajar',
              color: PastelTheme.cardGreen,
              iconColor: Colors.green.shade700,
              onPressed: () => _navigateToGenerator(const RppGeneratorScreen()),
            ),
            _buildMenuButton(
              icon: Icons.grading_rounded,
              label: 'Rubrik',
              color: PastelTheme.cardOrange,
              iconColor: Colors.orange.shade700,
              onPressed: () => _navigateToGenerator(const RubricGeneratorScreen()),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMenuButton({required IconData icon, required String label, required Color color, required Color iconColor, required VoidCallback onPressed}) {
    return InkWell(
      onTap: onPressed,
      borderRadius: PastelTheme.radius,
      child: Container(
        decoration: BoxDecoration(
          color: color,
          borderRadius: PastelTheme.radius,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 36, color: iconColor),
            const SizedBox(height: 8),
            Text(label, style: TextStyle(fontWeight: FontWeight.bold, color: iconColor, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Riwayat Generate', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: PastelTheme.textDark)),
        const SizedBox(height: 16),
        FutureBuilder<List<GeneratedContent>>(
          future: _historyFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(child: Text('Gagal memuat riwayat: ${snapshot.error}'));
            }
            final history = snapshot.data ?? [];
            if (history.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text('Belum ada riwayat', style: TextStyle(color: Colors.grey)),
                ),
              );
            }
            return ListView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: history.length,
              itemBuilder: (context, index) => _buildHistoryItem(history[index]),
            );
          },
        ),
      ],
    );
  }

  Widget _buildHistoryItem(GeneratedContent content) {
    final Map<String, dynamic> details = {
      'QUIZ': {'icon': Icons.quiz_outlined, 'color': Colors.blue.shade700, 'label': 'Bank Soal'},
      'RPP': {'icon': Icons.article_outlined, 'color': Colors.green.shade700, 'label': 'Modul Ajar'},
      'RUBRIC': {'icon': Icons.grading_outlined, 'color': Colors.orange.shade700, 'label': 'Rubrik'},
    };

    final detail = details[content.type] ?? details['QUIZ']!;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: PastelTheme.radius,
        boxShadow: [PastelTheme.shadow],
      ),
      child: ListTile(
        onTap: () => _navigateToResultViewer(content),
        leading: Icon(detail['icon'], color: detail['color']),
        title: Text(content.topic, style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Text('${detail['label']} • ${content.subject}', maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text(DateFormat('d MMM', 'id_ID').format(content.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ),
    );
  }
}
