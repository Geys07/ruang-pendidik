import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/journal_model.dart';
import 'package:ruangpendidik/screens/create_journal_screen.dart';
import 'package:ruangpendidik/screens/journal_detail_screen.dart';
import 'package:ruangpendidik/screens/journal_info_screen.dart';
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';

class TeachingJournalScreen extends StatefulWidget {
  const TeachingJournalScreen({super.key});

  @override
  State<TeachingJournalScreen> createState() => _TeachingJournalScreenState();
}

class _TeachingJournalScreenState extends State<TeachingJournalScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _isLoading = true;
  List<JournalModel> _journals = [];

  @override
  void initState() {
    super.initState();
    _fetchJournals();
  }

  // Fetch SEMUA jurnal (nanti difilter di tampilan)
  Future<void> _fetchJournals() async {
    setState(() => _isLoading = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) return;

      final res = await supabase
          .from('journals')
          .select()
          .eq('user_id', user.id)
          .order('date', ascending: false);

      if (mounted) {
        setState(() {
          _journals = (res as List).map((e) => JournalModel.fromSupabase(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- HELPER EXCEL & DOWNLOAD LOGIC ---
  xls.CellStyle createStyle({bool bold = false, bool border = true, String? hexColor, xls.HorizontalAlign align = xls.HorizontalAlign.Left}) {
    var style = xls.CellStyle(fontFamily: xls.getFontFamily(xls.FontFamily.Arial), verticalAlign: xls.VerticalAlign.Center, horizontalAlign: align);
    style.isBold = bold;
    if (hexColor != null) { style.backgroundColor = xls.ExcelColor.fromHexString(hexColor); style.fontColor = xls.ExcelColor.white; }
    if (border) { var b = xls.Border(borderStyle: xls.BorderStyle.Thin); style.leftBorder = b; style.rightBorder = b; style.topBorder = b; style.bottomBorder = b; }
    return style;
  }

  Future<void> _downloadDailyJournal() async {
    // Filter untuk download
    final dayJournals = _journals.where((j) => j.date.year == _selectedDate.year && j.date.month == _selectedDate.month && j.date.day == _selectedDate.day).toList();
    if (dayJournals.isEmpty) { ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tidak ada jurnal pada tanggal ini"))); return; }

    var excel = xls.Excel.createExcel();
    xls.Sheet sheet = excel['Sheet1'];
    excel.setDefaultSheet('Sheet1');

    Map<int, double> colWidths = {};
    void updateWidth(int col, String text) {
      double w = text.length.toDouble() * 1.3;
      if (w < 10) w = 10; if (w > 60) w = 60;
      if ((colWidths[col] ?? 0) < w) colWidths[col] = w;
    }

    Set<String> dynamicHeaders = {};
    for (var j in dayJournals) dynamicHeaders.addAll(j.additionalLabels.keys);
    List<String> labelKeys = dynamicHeaders.toList();
    List<String> headers = ["Date", "Class", "Mapel", "Title", "Materi", ...labelKeys, "Absensi"];

    var headerStyle = createStyle(bold: true, hexColor: "#4CAF50", align: xls.HorizontalAlign.Center);
    var dataStyle = createStyle(border: true);

    for (int i = 0; i < headers.length; i++) {
      var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
      cell.value = xls.TextCellValue(headers[i]); cell.cellStyle = headerStyle; updateWidth(i, headers[i]);
    }

    for (int i = 0; i < dayJournals.length; i++) {
      var j = dayJournals[i];
      int row = i + 1;
      List<String> rowValues = [DateFormat('yyyy-MM-dd').format(j.date), j.className, j.mapel, j.title, j.content];
      for (int c = 0; c < rowValues.length; c++) { var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: c, rowIndex: row)); cell.value = xls.TextCellValue(rowValues[c]); cell.cellStyle = dataStyle; updateWidth(c, rowValues[c]); }
      int colOffset = 5;
      for (int k = 0; k < labelKeys.length; k++) { String val = j.additionalLabels[labelKeys[k]]?.toString() ?? '-'; var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colOffset + k, rowIndex: row)); cell.value = xls.TextCellValue(val); cell.cellStyle = dataStyle; updateWidth(colOffset + k, val); }
      int absCol = colOffset + labelKeys.length;
      var cellAbs = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: absCol, rowIndex: row)); cellAbs.value = xls.TextCellValue(j.attendanceSummary); cellAbs.cellStyle = dataStyle; updateWidth(absCol, j.attendanceSummary);
    }
    colWidths.forEach((c, w) => sheet.setColumnWidth(c, w));

    String dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);
    String fileName = "Jurnal-$dateStr.xlsx";
    Directory? directory;
    if (Platform.isAndroid) { directory = Directory('/storage/emulated/0/Download'); if (!await directory.exists()) directory = await getExternalStorageDirectory(); } else { directory = await getApplicationDocumentsDirectory(); }
    directory ??= await getApplicationDocumentsDirectory();
    File file = File("${directory.path}/$fileName");
    await file.create(recursive: true);
    await file.writeAsBytes(excel.save()!);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("File disimpan: ${file.path}"), backgroundColor: Colors.green));
  }

  void _pickDate() async {
    final picked = await showDatePicker(context: context, initialDate: _selectedDate, firstDate: DateTime(2020), lastDate: DateTime(2030),
      builder: (context, child) => Theme(data: Theme.of(context).copyWith(colorScheme: const ColorScheme.light(primary: PastelTheme.primary)), child: child!),
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    // PERBAIKAN: Filter jurnal berdasarkan tanggal yang dipilih
    final filteredJournals = _journals.where((j) =>
    j.date.year == _selectedDate.year &&
        j.date.month == _selectedDate.month &&
        j.date.day == _selectedDate.day
    ).toList();

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Jurnal Mengajar", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.download_rounded, color: Colors.black), tooltip: "Download Excel", onPressed: _downloadDailyJournal),
          IconButton(icon: const Icon(Icons.info_outline_rounded, color: Colors.black), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JournalInfoScreen()))),
        ],
      ),
      body: Column(
        children: [
          // --- 1. FILTER TANGGAL ---
          Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: PastelTheme.radius, boxShadow: [PastelTheme.shadow]),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text("Tanggal Jurnal", style: TextStyle(color: Colors.grey[400], fontSize: 12, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(DateFormat('d MMMM yyyy', 'id_ID').format(_selectedDate), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
                ]),
                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.calendar_month_rounded, color: PastelTheme.primary),
                  ),
                )
              ],
            ),
          ),

          // --- 2. LIST JURNAL ---
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredJournals.isEmpty // PERBAIKAN: Cek list yang sudah difilter
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.library_books_rounded, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text('Tidak ada jurnal pada tanggal ini', style: TextStyle(color: Colors.grey))
            ]))
                : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
              itemCount: filteredJournals.length, // Gunakan filteredJournals
              itemBuilder: (context, index) => _buildJournalCard(filteredJournals[index]), // Gunakan filteredJournals
            ),
          ),
        ],
      ),

      // --- FAB ---
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: SizedBox(
          width: double.infinity,
          height: 55,
          child: ElevatedButton.icon(
            onPressed: () async {
              final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const CreateJournalScreen()));
              if (res == true) _fetchJournals();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: PastelTheme.primary,
              shape: const StadiumBorder(),
              elevation: 8,
              shadowColor: PastelTheme.primary.withOpacity(0.4),
            ),
            icon: const Icon(Icons.add_rounded, color: Colors.white),
            label: const Text("BUAT JURNAL BARU", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ),
    );
  }

  Widget _buildJournalCard(JournalModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () async {
            final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => JournalDetailScreen(journal: item)));
            if (res == true) _fetchJournals();
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Icon Indicator
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: PastelTheme.cardPurple, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Icons.menu_book_rounded, color: Colors.purple),
                ),
                const SizedBox(width: 16),

                // Content
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(item.className, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.purple[300])),
                          Text(DateFormat('dd/MM/yy').format(item.date), style: TextStyle(fontSize: 12, color: Colors.grey[400])),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(item.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
                      if (item.mapel != '-' && item.mapel.isNotEmpty)
                        Text(item.mapel, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.grey),
              ],
            ),
          ),
        ),
      ),
    );
  }
}