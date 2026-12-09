import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/mapel_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme
import 'dart:math';

class MapelScreen extends StatefulWidget {
  const MapelScreen({super.key});

  @override
  State<MapelScreen> createState() => _MapelScreenState();
}

class _MapelScreenState extends State<MapelScreen> {
  final TextEditingController _mapelController = TextEditingController();
  List<Mapel> _mapelList = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMapels();
  }

  Future<void> _fetchMapels() async {
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;
      final response = await supabase.from('subjects').select().eq('user_id', userId).order('name', ascending: true);
      setState(() {
        _mapelList = (response as List).map((data) => Mapel.fromSupabase(data)).toList();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMapelDialog({Mapel? mapel}) {
    if (mapel != null) _mapelController.text = mapel.name; else _mapelController.clear();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(mapel == null ? 'Tambah Mapel' : 'Edit Mapel', style: const TextStyle(fontWeight: FontWeight.bold)),
        content: TextField(
          controller: _mapelController,
          decoration: PastelTheme.inputDecoration("Nama Mata Pelajaran", icon: Icons.book_rounded),
          textCapitalization: TextCapitalization.sentences,
        ),
        actions: [
          TextButton(child: const Text('Batal', style: TextStyle(color: Colors.grey)), onPressed: () => Navigator.pop(context)),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder()),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
            onPressed: () async {
              final name = _mapelController.text.trim();
              if (name.isNotEmpty) {
                final uid = supabase.auth.currentUser!.id;
                if (mapel != null) await supabase.from('subjects').update({'name': name}).eq('id', mapel.id);
                else await supabase.from('subjects').insert({'name': name, 'user_id': uid});
                _mapelController.clear();
                Navigator.pop(context);
                _fetchMapels();
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _deleteMapel(String id) async {
    // ... Dialog konfirmasi (sama seperti sebelumnya) ...
    // Saya langsung eksekusi delete untuk ringkas
    await supabase.from('subjects').delete().eq('id', id);
    _fetchMapels();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text('Mata Pelajaran', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _mapelList.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.library_books_rounded, size: 80, color: Colors.grey[300]), const SizedBox(height: 16), const Text('Belum ada mapel', style: TextStyle(color: Colors.grey))]))
          : ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: _mapelList.length,
        itemBuilder: (context, index) => _buildMapelCard(_mapelList[index]),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: PastelTheme.primary,
        onPressed: () => _showMapelDialog(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildMapelCard(Mapel mapel) {
    // Warna random pastel
    final colors = [PastelTheme.cardBlue, PastelTheme.cardGreen, PastelTheme.cardOrange, PastelTheme.cardPink, PastelTheme.cardPurple];
    final color = colors[Random(mapel.name.length).nextInt(colors.length)];
    final iconColor = [Colors.blue, Colors.green, Colors.orange, Colors.pink, Colors.purple][Random(mapel.name.length).nextInt(5)];

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [PastelTheme.shadow]),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12)),
          child: Text(mapel.name.isNotEmpty ? mapel.name[0].toUpperCase() : "?", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: iconColor)),
        ),
        title: Text(mapel.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: const Text("Ketuk untuk edit", style: TextStyle(fontSize: 12, color: Colors.grey)),
        trailing: IconButton(icon: const Icon(Icons.delete_rounded, color: Colors.red), onPressed: () => _deleteMapel(mapel.id)),
        onTap: () => _showMapelDialog(mapel: mapel),
      ),
    );
  }
}