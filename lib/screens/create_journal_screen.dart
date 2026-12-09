import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/providers/journal_settings_provider.dart';
import 'package:ruangpendidik/screens/journal_settings_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class SectionInput {
  String title;
  List<TextEditingController> items;
  bool isRemovable;
  SectionInput({required this.title, required this.items, this.isRemovable = true});
}

class CreateJournalScreen extends StatefulWidget {
  final Map<String, dynamic>? journalToEdit;
  final String? classId;

  const CreateJournalScreen({super.key, this.journalToEdit, this.classId});

  @override
  State<CreateJournalScreen> createState() => _CreateJournalScreenState();
}

class _CreateJournalScreenState extends State<CreateJournalScreen> {
  final _titleController = TextEditingController();

  Kelas? _selectedClass;
  String? _selectedMapel;
  DateTime _selectedDate = DateTime.now();
  List<Kelas> _classList = [];
  List<String> _mapelList = [];
  bool _isLoading = false;

  final Map<String, TextEditingController> _absensiCtrls = {
    'Hadir': TextEditingController(text: '0'), 'Ijin': TextEditingController(text: '0'),
    'Sakit': TextEditingController(text: '0'), 'Absen': TextEditingController(text: '0'),
  };

  final List<SectionInput> _sections = [
    SectionInput(title: 'Materi', items: [TextEditingController()], isRemovable: false),
  ];

  @override
  void initState() {
    super.initState();
    _fetchClasses();
    _fetchMapels();
    if (widget.journalToEdit != null) _loadEditData();
  }

  Future<void> _fetchClasses() async {
    try {
      final res = await supabase.from('classes').select().order('name');
      if (mounted) setState(() {
        _classList = (res as List).map((e) => Kelas.fromSupabase(e)).toList();
        if (widget.journalToEdit != null) {
          final editClassId = widget.journalToEdit!['class_id']?.toString();
          _selectedClass = _classList.firstWhere((c) => c.id == editClassId, orElse: () => _classList.first);
        } else if (widget.classId != null) {
          _selectedClass = _classList.firstWhere((c) => c.id == widget.classId, orElse: () => _classList.first);
        }
      });
    } catch (_) {}
  }

  Future<void> _fetchMapels() async {
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;
      final res = await supabase.from('subjects').select('name').eq('user_id', user.id).order('name');
      if (mounted) setState(() => _mapelList = (res as List).map((e) => e['name'] as String).toList());
    } catch (_) {}
  }

  void _loadEditData() {
    final data = widget.journalToEdit!;
    _titleController.text = data['title'] ?? '';
    _selectedMapel = data['mapel'];
    try { _selectedDate = DateTime.parse(data['date']); } catch (_) {}

    String summary = data['attendance_summary'] ?? '';
    if (summary.isNotEmpty) {
      final parts = summary.split(', ');
      for (var part in parts) {
        final kv = part.split(':');
        if (kv.length == 2) {
          String key = kv[0].trim();
          String val = kv[1].trim();
          if(key == 'H') _absensiCtrls['Hadir']?.text = val;
          if(key == 'I') _absensiCtrls['Ijin']?.text = val;
          if(key == 'S') _absensiCtrls['Sakit']?.text = val;
          if(key == 'A') _absensiCtrls['Absen']?.text = val;
        }
      }
    }

    if (data['additional_labels'] != null) {
      final labels = Map<String, dynamic>.from(data['additional_labels']);
      if (labels.isNotEmpty) {
        setState(() {
          _sections.clear();
          labels.forEach((key, value) {
            List<String> items = [];
            if (value is List) {
              items = List<String>.from(value);
            } else if (value is String) {
              items = [value];
            }

            List<TextEditingController> controllers = items.map((e) => TextEditingController(text: e)).toList();
            if (controllers.isEmpty) controllers.add(TextEditingController());
            _sections.add(SectionInput(title: key, items: controllers, isRemovable: key != 'Materi'));
          });

          if (!_sections.any((s) => s.title == 'Materi')) {
            _sections.insert(0, SectionInput(title: 'Materi', items: [TextEditingController()], isRemovable: false));
          }
        });
      }
    }
  }

  void _addSection(String title) => setState(() => _sections.add(SectionInput(title: title, items: [TextEditingController()])));
  void _removeSection(int index) => setState(() => _sections.removeAt(index));
  void _addItemToSection(int sectionIndex) => setState(() => _sections[sectionIndex].items.add(TextEditingController()));
  void _removeItemFromSection(int sectionIndex, int itemIndex) => setState(() => _sections[sectionIndex].items.removeAt(itemIndex));

  void _showAddLabelDialog() {
    final labelCtrl = TextEditingController();
    showDialog(context: context, builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text("Tambah Label Baru"),
      content: TextField(controller: labelCtrl, decoration: PastelTheme.inputDecoration("Contoh: Media, Tugas")),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
        ElevatedButton(
          style: ElevatedButton.styleFrom(backgroundColor: PastelTheme.primary, shape: const StadiumBorder()),
          onPressed: () { if (labelCtrl.text.isNotEmpty) { _addSection(labelCtrl.text); Navigator.pop(ctx); } },
          child: const Text("Tambah", style: TextStyle(color: Colors.white)),
        )
      ],
    ));
  }

  void _showMapelPicker() {
    if (_mapelList.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Belum ada mapel"))); return; }
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (ctx) => ListView.builder(
      padding: const EdgeInsets.all(20), itemCount: _mapelList.length,
      itemBuilder: (ctx, i) => ListTile(title: Text(_mapelList[i]), onTap: () { setState(() => _selectedMapel = _mapelList[i]); Navigator.pop(ctx); }),
    ));
  }

  void _showClassPicker() {
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (ctx) => ListView.builder(
      padding: const EdgeInsets.all(20), itemCount: _classList.length,
      itemBuilder: (ctx, i) => ListTile(title: Text(_classList[i].name), onTap: () { setState(() => _selectedClass = _classList[i]); Navigator.pop(ctx); }),
    ));
  }

  Future<void> _saveJournal() async {
    if (_selectedClass == null || _titleController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Kelas dan Judul wajib diisi")));
      return;
    }
    setState(() => _isLoading = true);

    Map<String, dynamic> dynamicContent = {};
    for (var sec in _sections) {
      List<String> items = sec.items.map((e) => e.text.trim()).where((t) => t.isNotEmpty).toList();
      if (items.isNotEmpty) dynamicContent[sec.title] = items;
    }

    String attendanceSummary = '';
    final settings = Provider.of<JournalSettingsProvider>(context, listen: false);
    if (settings.showAttendanceSummary) {
      attendanceSummary = "H:${_absensiCtrls['Hadir']!.text}, I:${_absensiCtrls['Ijin']!.text}, S:${_absensiCtrls['Sakit']!.text}, A:${_absensiCtrls['Absen']!.text}";
    }

    try {
      final payload = {
        'user_id': supabase.auth.currentUser!.id, 'class_id': _selectedClass!.id, 'class_name': _selectedClass!.name,
        'title': _titleController.text, 'date': _selectedDate.toIso8601String(), 'mapel': _selectedMapel ?? '-',
        'content': '', 'additional_labels': dynamicContent, 'attendance_summary': attendanceSummary,
        'created_at': DateTime.now().toIso8601String(),
      };
      if (widget.journalToEdit != null) await supabase.from('journals').update(payload).eq('id', widget.journalToEdit!['id']);
      else await supabase.from('journals').insert(payload);

      if (mounted) { Navigator.pop(context, true); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Berhasil Disimpan"), backgroundColor: Colors.green)); }
    } catch (e) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"))); }
    finally { if (mounted) setState(() => _isLoading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<JournalSettingsProvider>(context);

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Buat Jurnal Mengajar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.settings_outlined, color: Colors.black), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JournalSettingsScreen()))),
        ],
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // CARD INFORMASI UMUM
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Column(
              children: [
                _buildInfoTile(Icons.store_mall_directory_rounded, "Kelas", _selectedClass?.name ?? "Pilih Kelas", Colors.pink, _showClassPicker),
                const Divider(height: 1, indent: 60),
                _buildInfoTile(Icons.calendar_month_rounded, "Tanggal", DateFormat("EEE, dd MMM yyyy", "id_ID").format(_selectedDate), Colors.green, () async {
                  final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030), builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: PastelTheme.primary)), child: child!));
                  if(picked != null) setState(() => _selectedDate = picked);
                }),
                if (settings.showMapel) ...[
                  const Divider(height: 1, indent: 60),
                  _buildInfoTile(Icons.menu_book_rounded, "Mapel", _selectedMapel ?? "Pilih Mapel", Colors.blue, _showMapelPicker),
                ]
              ],
            ),
          ),
          const SizedBox(height: 20),

          // JUDUL
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text("Judul Jurnal", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54)),
              const SizedBox(height: 8),
              TextFormField(controller: _titleController, decoration: PastelTheme.inputDecoration("Masukkan judul jurnal")),
            ]),
          ),
          const SizedBox(height: 20),

          // ABSENSI (CONDITIONAL)
          if (settings.showAttendanceSummary) ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Ringkasan Absensi", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black54)),
                  const SizedBox(height: 16),
                  _buildAbsensiRow("Hadir", Colors.teal[300]!, _absensiCtrls['Hadir']!),
                  const SizedBox(height: 12),
                  _buildAbsensiRow("Ijin", Colors.blue[300]!, _absensiCtrls['Ijin']!),
                  const SizedBox(height: 12),
                  _buildAbsensiRow("Sakit", Colors.orange[300]!, _absensiCtrls['Sakit']!),
                  const SizedBox(height: 12),
                  _buildAbsensiRow("Absen", Colors.pink[300]!, _absensiCtrls['Absen']!),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],

          // SEKSI DINAMIS
          ..._sections.asMap().entries.map((entry) => _buildDynamicSection(entry.key, entry.value)),

          const SizedBox(height: 10),
          // TOMBOL TAMBAH LABEL
          Center(
            child: SizedBox(
              width: 180, height: 48,
              child: ElevatedButton.icon(
                onPressed: _showAddLabelDialog,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF22C55E), shape: const StadiumBorder(), elevation: 2),
                icon: const Icon(Icons.add_rounded, color: Colors.white),
                label: const Text("Tambah Label", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
          const SizedBox(height: 80),
        ],
      ),

      // --- PERBAIKAN: SAFE AREA DI BOTTOM NAVIGATION BAR ---
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
            color: Colors.white,
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, -5))]
        ),
        child: SafeArea( // TAMBAHKAN SAFE AREA DI SINI
          child: Padding(
            padding: const EdgeInsets.all(20), // Padding di dalam SafeArea
            child: SizedBox(
              width: double.infinity, height: 55,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveJournal,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE040FB), shape: const StadiumBorder(), elevation: 5),
                child: _isLoading
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text("SIMPAN JURNAL", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoTile(IconData icon, String label, String value, Color color, VoidCallback onTap) {
    return ListTile(
      leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: color)),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [Text(value, style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.w600)), const SizedBox(width: 8), const Icon(Icons.chevron_right_rounded, size: 18, color: Colors.grey)]),
      onTap: onTap,
    );
  }

  Widget _buildAbsensiRow(String label, Color color, TextEditingController ctrl) {
    return Row(
      children: [
        Container(width: 40, height: 40, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(12))),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            LinearProgressIndicator(value: 0, backgroundColor: Colors.grey[200], color: color, minHeight: 4, borderRadius: BorderRadius.circular(2)),
          ]),
        ),
        const SizedBox(width: 16),
        SizedBox(width: 40, child: TextField(controller: ctrl, keyboardType: TextInputType.number, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), decoration: const InputDecoration(border: InputBorder.none, hintText: "0")))
      ],
    );
  }

  Widget _buildDynamicSection(int idx, SectionInput section) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
      child: Column(
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Row(children: [
              Icon(section.title == "Materi" ? Icons.menu_book_rounded : Icons.flag_rounded, color: Colors.red[300]),
              const SizedBox(width: 12),
              Text(section.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ]),
            if (section.isRemovable) IconButton(icon: Icon(Icons.delete_outline_rounded, color: Colors.red[300]), onPressed: () => _removeSection(idx))
          ]),
          const SizedBox(height: 16),
          ListView.separated(
            shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
            itemCount: section.items.length, separatorBuilder: (_,__) => const SizedBox(height: 12),
            itemBuilder: (ctx, i) => Row(children: [
              Container(width: 24, height: 24, alignment: Alignment.center, decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle), child: Text("${i+1}", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey))),
              const SizedBox(width: 12),
              Expanded(child: TextFormField(controller: section.items[i], decoration: PastelTheme.inputDecoration("Masukkan ${section.title.toLowerCase()}...").copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12)))),
              if (section.items.length > 1 || i > 0) IconButton(icon: const Icon(Icons.remove_circle_outline, color: Colors.grey), onPressed: () => _removeItemFromSection(idx, i))
            ]),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => _addItemToSection(idx),
            borderRadius: BorderRadius.circular(12),
            child: Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 12), decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(12)), child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.add_circle_outline_rounded, size: 18, color: Color(0xFF22C55E)), SizedBox(width: 8), Text("Tambah Item", style: TextStyle(color: Color(0xFF22C55E), fontWeight: FontWeight.bold))])),
          )
        ],
      ),
    );
  }
}