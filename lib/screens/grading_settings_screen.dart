import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class GradingSettingsScreen extends StatefulWidget {
  const GradingSettingsScreen({super.key});

  @override
  State<GradingSettingsScreen> createState() => _GradingSettingsScreenState();
}

class _GradingSettingsScreenState extends State<GradingSettingsScreen> {
  final _kkmController = TextEditingController();
  final _minAController = TextEditingController();
  final _minBController = TextEditingController();
  final _minCController = TextEditingController();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSettings();
  }

  Future<void> _fetchSettings() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final data = await supabase.from('grading_settings').select().eq('user_id', user.id).maybeSingle();
      if (data != null) {
        setState(() {
          _kkmController.text = data['kkm'].toString();
          _minAController.text = data['min_a'].toString();
          _minBController.text = data['min_b'].toString();
          _minCController.text = data['min_c'].toString();
        });
      } else {
        // Default values
        _kkmController.text = '75';
        _minAController.text = '92';
        _minBController.text = '83';
        _minCController.text = '75';
      }
    } catch (_) {} finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);
    try {
      final user = supabase.auth.currentUser;
      if (user != null) {
        await supabase.from('grading_settings').upsert({
          'user_id': user.id,
          'kkm': int.tryParse(_kkmController.text) ?? 75,
          'min_a': int.tryParse(_minAController.text) ?? 92,
          'min_b': int.tryParse(_minBController.text) ?? 83,
          'min_c': int.tryParse(_minCController.text) ?? 75,
        }, onConflict: 'user_id');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pengaturan disimpan'), backgroundColor: Colors.green));
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Atur KKM & Predikat", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: PastelTheme.cardYellow, borderRadius: BorderRadius.circular(20)),
              child: Row(children: [
                const Icon(Icons.lightbulb_outline_rounded, color: Colors.orange),
                const SizedBox(width: 12),
                const Expanded(child: Text("Atur batas nilai minimal untuk setiap predikat (A/B/C). Nilai di bawah batas C otomatis dianggap D.", style: TextStyle(color: Colors.brown, fontSize: 13))),
              ]),
            ),
            const SizedBox(height: 24),

            _buildInputCard("KKM (Minimal Lulus)", _kkmController, Colors.red),
            const SizedBox(height: 16),
            _buildInputCard("Batas Nilai A", _minAController, Colors.green),
            const SizedBox(height: 16),
            _buildInputCard("Batas Nilai B", _minBController, Colors.blue),
            const SizedBox(height: 16),
            _buildInputCard("Batas Nilai C", _minCController, Colors.orange),

            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton(
                onPressed: _saveSettings,
                style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder(), elevation: 5),
                child: const Text("SIMPAN PENGATURAN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildInputCard(String label, TextEditingController ctrl, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [PastelTheme.shadow]),
      child: Row(
        children: [
          Container(width: 4, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2))),
          const SizedBox(width: 16),
          Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark))),
          SizedBox(
            width: 80,
            child: TextField(
              controller: ctrl,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
              decoration: InputDecoration(
                filled: true, fillColor: PastelTheme.bg,
                contentPadding: const EdgeInsets.all(12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              ),
            ),
          )
        ],
      ),
    );
  }
}