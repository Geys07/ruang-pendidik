import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart'; // Import ini sekarang DIGUNAKAN untuk supabase
import 'package:ruangpendidik/models/journal_model.dart';
import 'package:ruangpendidik/screens/create_journal_screen.dart'; // Tambahkan import ini untuk fitur Edit

class JournalDetailScreen extends StatefulWidget {
  final JournalModel journal;
  const JournalDetailScreen({super.key, required this.journal});

  @override
  State<JournalDetailScreen> createState() => _JournalDetailScreenState();
}

class _JournalDetailScreenState extends State<JournalDetailScreen> {
  late JournalModel _journal;

  // Data dummy absensi (nanti bisa diambil dari tabel attendance)
  int _totalSiswa = 0;
  int _hadir = 0, _ijin = 0, _sakit = 0, _absen = 0;

  @override
  void initState() {
    super.initState();
    _journal = widget.journal;
    _fetchAttendanceSummary();
  }

  Future<void> _fetchAttendanceSummary() async {
    // Di sini Anda bisa menambahkan logika fetch data absensi real dari Supabase
    // Saat ini kita set default 0 sesuai desain
    if (mounted) setState(() {
      _totalSiswa = 0;
    });
  }

  // --- FUNGSI HAPUS JURNAL (Menggunakan supabase dari main.dart) ---
  Future<void> _deleteJournal() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Hapus Jurnal?"),
        content: const Text("Data jurnal ini akan dihapus permanen."),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("Batal", style: TextStyle(color: Colors.grey))
          ),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text("Hapus", style: TextStyle(color: Colors.red))
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await supabase.from('journals').delete().eq('id', _journal.id);
        if (mounted) {
          Navigator.pop(context, true); // Kembali ke list dan refresh
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Jurnal berhasil dihapus"), backgroundColor: Colors.green)
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text("Gagal menghapus: $e"), backgroundColor: Colors.red)
          );
        }
      }
    }
  }

  // --- FUNGSI EDIT JURNAL ---
  Future<void> _editJournal() async {
    // Siapkan data untuk dikirim ke form edit
    final journalMap = {
      'id': _journal.id,
      'class_id': _journal.classId,
      'title': _journal.title,
      'date': _journal.date.toIso8601String(),
      'mapel': _journal.mapel,
      'additional_labels': _journal.additionalLabels, // Kirim konten dinamis
    };

    final res = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateJournalScreen(
          journalToEdit: journalMap,
        ),
      ),
    );

    if (res == true) {
      // Refresh data jika berhasil edit
      try {
        final data = await supabase.from('journals').select().eq('id', _journal.id).single();
        if (mounted) {
          setState(() {
            _journal = JournalModel.fromSupabase(data);
          });
        }
      } catch (e) {
        debugPrint("Error refreshing journal: $e");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: const Text("Journal Detail", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.blue[50], shape: BoxShape.circle), child: const Icon(Icons.edit_outlined, color: Colors.blue, size: 20)),
            onPressed: _editJournal, // Panggil fungsi Edit
          ),
          IconButton(
            icon: Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.red[50], shape: BoxShape.circle), child: const Icon(Icons.delete_outline, color: Colors.red, size: 20)),
            onPressed: _deleteJournal, // Panggil fungsi Delete
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
        child: Column(
          children: [
            // --- HEADER ---
            Center(
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.indigo[50], shape: BoxShape.circle),
                    child: const Icon(Icons.menu_book_rounded, size: 32, color: Colors.indigo),
                  ),
                  const SizedBox(height: 16),
                  Text(_journal.title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: Colors.black87), textAlign: TextAlign.center),
                  const SizedBox(height: 8),
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_month, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(DateFormat("EEEE, d MMMM yyyy", "id_ID").format(_journal.date), style: const TextStyle(color: Colors.grey)),
                  ]),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // --- KELAS CARD ---
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.indigo[50], borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.school_outlined, color: Colors.indigo),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Kelas", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      Text(_journal.className, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // --- RINGKASAN ABSENSI ---
            const Row(children: [
              Icon(Icons.people_alt_outlined, size: 18, color: Colors.black54),
              SizedBox(width: 8),
              Text("Ringkasan Absensi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
            ]),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
              child: Column(
                children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                    const Text("Total Siswa", style: TextStyle(fontWeight: FontWeight.bold)),
                    Text("$_totalSiswa", style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: Colors.indigo)),
                  ]),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatCircle("Hadir", _hadir, Colors.teal),
                      _buildStatCircle("Ijin", _ijin, Colors.blue),
                      _buildStatCircle("Sakit", _sakit, Colors.orange),
                      _buildStatCircle("Absen", _absen, Colors.red),
                    ],
                  )
                ],
              ),
            ),
            const SizedBox(height: 24),

            // --- ISI JURNAL (DINAMIS) ---
            const Row(children: [
              Icon(Icons.description_outlined, size: 18, color: Colors.black54),
              SizedBox(width: 8),
              Text("Isi Jurnal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87)),
            ]),
            const SizedBox(height: 12),

            // Loop Content Dinamis
            if (_journal.additionalLabels.isNotEmpty)
              ..._journal.additionalLabels.entries.map((entry) {
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: Colors.indigo[50], borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.file_copy_outlined, size: 18, color: Colors.indigo)),
                        const SizedBox(width: 12),
                        Text(entry.key, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      ]),
                      const SizedBox(height: 16),
                      // List Item Bullet
                      if (entry.value is List)
                        ...(entry.value as List).map((item) => Padding(
                          padding: const EdgeInsets.only(bottom: 8.0, left: 8),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Padding(
                                padding: EdgeInsets.only(top: 6.0),
                                child: Icon(Icons.circle, size: 6, color: Colors.indigo),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Text(item.toString(), style: const TextStyle(color: Colors.black87, height: 1.5))),
                            ],
                          ),
                        )).toList()
                      else
                        Text(entry.value.toString()),
                    ],
                  ),
                );
              }),

            // Tampilan Footer Created Date
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                const Icon(Icons.access_time, size: 14, color: Colors.grey),
                const SizedBox(width: 6),
                Text("Created: ${DateFormat("d MMM yyyy HH:mm").format(DateTime.now())}", style: const TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCircle(String label, int count, Color color) {
    return Column(
      children: [
        Stack(
          alignment: Alignment.topRight,
          children: [
            Container(
              width: 50, height: 50,
              decoration: BoxDecoration(color: color.withOpacity(0.1), shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(label[0], style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20, color: color)),
            ),
            Container(
              width: 12, height: 12,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
            )
          ],
        ),
        const SizedBox(height: 8),
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
        Text("$count", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Text("0.0%", style: TextStyle(fontSize: 10, color: Colors.grey[400])),
      ],
    );
  }
}