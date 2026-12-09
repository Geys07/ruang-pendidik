import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart'; // Import supabase client
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/screens/class_detail_screen.dart';

class KelasScreen extends StatefulWidget {
  const KelasScreen({super.key});

  @override
  State<KelasScreen> createState() => _KelasScreenState();
}

class _KelasScreenState extends State<KelasScreen> {
  final _formKey = GlobalKey<FormState>(); // Key untuk validasi form
  final TextEditingController _namaKelasController = TextEditingController();
  final TextEditingController _kodeKelasController = TextEditingController();

  // Mengganti Dialog dengan Modal Bottom Sheet yang lebih modern
  void _showAddClassSheet() {
    _namaKelasController.clear();
    _kodeKelasController.clear();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true, // Agar sheet bisa menyesuaikan saat keyboard muncul
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85, // Tinggi 85% layar
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            children: [
              // Handle Bar (Garis kecil di atas untuk indikasi geser)
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),

              // Header Sheet
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Tambah Kelas Baru",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.grey),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const Divider(),

              // Form Content
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24.0),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInputLabel("Nama Kelas"),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _namaKelasController,
                          validator: (value) => value == null || value.isEmpty ? 'Nama kelas wajib diisi' : null,
                          decoration: _modernInputDecoration(
                            hint: "Contoh: X MIPA 1",
                            icon: Icons.class_outlined,
                          ),
                        ),

                        const SizedBox(height: 20),

                        _buildInputLabel("Kode Kelas (Opsional)"),
                        const SizedBox(height: 8),
                        TextFormField(
                          controller: _kodeKelasController,
                          decoration: _modernInputDecoration(
                            hint: "Contoh: KD-001",
                            icon: Icons.qr_code,
                          ),
                        ),

                        const SizedBox(height: 30),

                        // Tombol Simpan Full Width
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.lightBlue,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: _saveData,
                            child: const Text(
                              'SIMPAN KELAS',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                        ),
                        // Padding bottom untuk keyboard
                        Padding(
                          padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // Fungsi Simpan Terpisah agar rapi
  Future<void> _saveData() async {
    if (_formKey.currentState!.validate()) {
      final String namaKelas = _namaKelasController.text.trim();

      try {
        // Tampilkan loading dialog kecil jika perlu, atau langsung proses
        await supabase.from('classes').insert({
          'name': namaKelas,
          'code': _kodeKelasController.text.trim().isNotEmpty
              ? _kodeKelasController.text.trim()
              : null,
          'user_id': supabase.auth.currentUser!.id,
        });

        if (mounted) {
          Navigator.of(context).pop(); // Tutup BottomSheet
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Kelas berhasil ditambahkan'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Gagal menyimpan: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // Widget Helper untuk Label
  Widget _buildInputLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.black87
      ),
    );
  }

  // Style Dekorasi Input Modern
  InputDecoration _modernInputDecoration({required String hint, required IconData icon}) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.grey),
      filled: true,
      fillColor: Colors.grey[50], // Agak abu sangat muda
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.lightBlue, width: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA), // Background lebih soft
      appBar: AppBar(
        title: const Text(
          'Daftar Kelas',
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black87, size: 20),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: supabase.from('classes').stream(primaryKey: ['id']),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Terjadi kesalahan: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildEmptyState();
          }
          final kelasList = snapshot.data!.map((data) => Kelas.fromSupabase(data)).toList();
          return _buildKelasList(kelasList);
        },
      ),
      // Floating Action Button (FAB) Modern
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddClassSheet, // Memanggil Bottom Sheet
        backgroundColor: Colors.lightBlue,
        icon: const Icon(Icons.add),
        label: const Text("Tambah Kelas"),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Pastikan path image benar, atau ganti icon jika image belum ada
          Image.asset(
            'assets/images/penguin.png',
            height: 180,
            fit: BoxFit.contain,
            errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.class_outlined, size: 100, color: Colors.grey),
          ),
          const SizedBox(height: 24),
          const Text(
            'Belum ada kelas',
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Buat kelas baru untuk memulai aktivitas',
            style: TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildKelasList(List<Kelas> kelasList) {
    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: kelasList.length,
      itemBuilder: (context, index) {
        final kelas = kelasList[index];
        return _buildKelasCard(kelas);
      },
    );
  }

  Widget _buildKelasCard(Kelas kelas) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            spreadRadius: 2,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16.0),
        child: InkWell(
          borderRadius: BorderRadius.circular(16.0),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ClassDetailScreen(kelas: kelas)),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 20.0),
            child: Row(
              children: [
                // Icon Container
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: const Icon(Icons.school_outlined, color: Colors.blue, size: 26),
                ),
                const SizedBox(width: 16),

                // Text Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        kelas.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (kelas.code != null && kelas.code!.isNotEmpty)
                        Text(
                          'Kode: ${kelas.code}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        )
                      else
                        Text(
                          'Aktif',
                          style: TextStyle(
                              fontSize: 12,
                              color: Colors.green[600],
                              fontWeight: FontWeight.w600
                          ),
                        ),
                    ],
                  ),
                ),

                // Arrow Icon
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.chevron_right, size: 20, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}