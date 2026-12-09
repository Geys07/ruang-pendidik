import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/widgets/student_avatar.dart';
import 'package:share_plus/share_plus.dart';
import 'package:excel/excel.dart' as xls;
import 'package:supabase_flutter/supabase_flutter.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  final Kelas? kelasAwal;
  const AttendanceHistoryScreen({super.key, this.kelasAwal});

  @override
  State<AttendanceHistoryScreen> createState() => _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  // --- STATE VARIABLES ---
  Kelas? _selectedClass;
  DateTime _selectedPeriod = DateTime.now();
  String? _selectedMapel;

  List<Kelas> _classes = [];
  List<String> _mapels = [];
  List<Student> _students = [];

  Map<String, Map<int, String>> _attendanceMatrix = {};
  bool _isLoading = false;

  // Data Sekolah & Guru untuk Laporan
  String _schoolName = 'Nama Sekolah';
  String _teacherName = 'Guru';

  @override
  void initState() {
    super.initState();
    _selectedClass = widget.kelasAwal;
    _fetchSchoolAndUserInfo();
    _fetchDropdowns();
  }

  // --- HELPER UNTUK NAMA GURU ---
  String _getTeacherDisplayName(User? user) {
    if (user == null) return 'Guru';
    final customName = user.userMetadata?['display_name'] as String?;
    final fullName = user.userMetadata?['full_name'] as String?;
    final emailName = user.email?.split('@').first;
    return customName ?? fullName ?? emailName ?? 'Guru';
  }

  // --- 0. FETCH INFO SEKOLAH & GURU ---
  Future<void> _fetchSchoolAndUserInfo() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      _teacherName = _getTeacherDisplayName(user);

      try {
        final res = await supabase.from('school_info').select('school_name').eq('user_id', user.id).maybeSingle();
        if (res != null && res['school_name'] != null) {
          if (mounted) setState(() => _schoolName = res['school_name']);
        }
      } catch (_) {}
    }
  }

  // --- 1. FETCH DATA DASAR ---
  Future<void> _fetchDropdowns() async {
    setState(() => _isLoading = true);
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final classRes = await supabase.from('classes').select().order('name');
      final classes = (classRes as List).map((e) => Kelas.fromSupabase(e)).toList();

      final mapelRes = await supabase.from('subjects').select('name').eq('user_id', userId).order('name');
      final mapels = (mapelRes as List).map((e) => e['name'] as String).toList();

      if (mounted) {
        setState(() {
          _classes = classes;
          _mapels = mapels;
          if (_selectedClass == null && classes.isNotEmpty) {
            _selectedClass = classes.first;
          } else if (_selectedClass != null) {
            try {
              _selectedClass = classes.firstWhere((c) => c.id == _selectedClass!.id);
            } catch (_) {}
          }
        });
        _fetchTableData();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // --- 2. FETCH DATA TABEL ---
  Future<void> _fetchTableData() async {
    if (_selectedClass == null) return;

    setState(() => _isLoading = true);
    try {
      final studentRes = await supabase
          .from('students')
          .select()
          .eq('class_name', _selectedClass!.name)
          .order('name');
      final students = (studentRes as List).map((e) => Student.fromSupabase(e)).toList();

      final startOfMonth = DateTime(_selectedPeriod.year, _selectedPeriod.month, 1);
      final endOfMonth = DateTime(_selectedPeriod.year, _selectedPeriod.month + 1, 0);

      var query = supabase.from('attendances')
          .select('date, students, subject')
          .eq('class_id', _selectedClass!.id)
          .gte('date', startOfMonth.toIso8601String())
          .lte('date', endOfMonth.toIso8601String());

      if (_selectedMapel != null) {
        query = query.eq('subject', _selectedMapel!);
      }

      final attendanceRes = await query;

      Map<String, Map<int, String>> matrix = {};
      for (var s in students) {
        matrix[s.id] = {};
      }

      for (var record in attendanceRes) {
        DateTime date = DateTime.parse(record['date']);
        int day = date.day;
        Map<String, dynamic> studentsLog = record['students'] ?? {};

        studentsLog.forEach((studentId, val) {
          if (val is Map && val.containsKey('status')) {
            if (matrix.containsKey(studentId)) {
              matrix[studentId]![day] = val['status'];
            }
          }
        });
      }

      if (mounted) {
        setState(() {
          _students = students;
          _attendanceMatrix = matrix;
          _isLoading = false;
        });
      }

    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal memuat data: $e')));
        setState(() => _isLoading = false);
      }
    }
  }

  // --- 3. EXPORT EXCEL (.xlsx) ---
  Future<File> _generateExcelFile() async {
    var excel = xls.Excel.createExcel();
    String sheetName = "Absensi";
    xls.Sheet sheet = excel[sheetName];
    excel.setDefaultSheet(sheetName);

    // --- HEX COLORS UNTUK REKAP ---
    const String colorH = "#00BFA5"; // Hadir (Teal/Green)
    const String colorI = "#2196F3"; // Izin (Blue)
    const String colorS = "#FF9100"; // Sakit (Orange)
    const String colorA = "#FF1744"; // Alpha (Pink/Red)

    // --- SETUP STYLES ---

    // 1. Style Header Info (Sekolah, Kelas, dll) - Left & Bold
    xls.CellStyle infoHeaderStyle = xls.CellStyle(
      fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
      bold: true,
      fontSize: 12,
      horizontalAlign: xls.HorizontalAlign.Left,
      verticalAlign: xls.VerticalAlign.Center,
    );

    // 2. Style Header Tabel (Row 6) - Center & ALL Bordered
    xls.CellStyle tableHeaderStyle = xls.CellStyle(
      fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
      bold: true,
      horizontalAlign: xls.HorizontalAlign.Center,
      verticalAlign: xls.VerticalAlign.Center,
      leftBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      rightBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      topBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      bottomBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
    );

    // 3. Style Data (Seluruh Data - ALL Bordered, Center)
    xls.CellStyle dataStyle = xls.CellStyle(
      fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
      horizontalAlign: xls.HorizontalAlign.Center,
      verticalAlign: xls.VerticalAlign.Center,
      leftBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      rightBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      topBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      bottomBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
    );

    // 4. Style Nama Siswa Data (ALL Bordered, Left)
    xls.CellStyle nameDataStyle = xls.CellStyle(
      fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
      horizontalAlign: xls.HorizontalAlign.Left,
      verticalAlign: xls.VerticalAlign.Center,
      leftBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      rightBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      topBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      bottomBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
    );


    // Helper untuk Autofit
    Map<int, double> colWidths = {};
    void updateWidth(int col, String text) {
      // Faktor 1.25 untuk menyesuaikan lebar karakter
      double len = text.length.toDouble() * 1.25;
      if (len < 6) len = 6;
      if ((colWidths[col] ?? 0) < len) colWidths[col] = len;
    }

    // Hitung Hari
    int daysInMonth = DateTime(_selectedPeriod.year, _selectedPeriod.month + 1, 0).day;

    // --- HELPER UNTUK HEADER INFO BARU (Merge A & B) ---
    void addHeaderInfoRow(int row, String label, String value) {
      String fullText = "$label: $value";

      var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row));
      cell.value = xls.TextCellValue(fullText);
      cell.cellStyle = infoHeaderStyle;

      // Merge kolom A dan B untuk memberi ruang lebih pada teks header
      sheet.merge(
          xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: row),
          xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: row)
      );

      // Pastikan lebar kolom B (index 1) cukup untuk menampung teks ini
      // setelah digabungkan dengan lebar kolom A yang kecil (index 0).
      updateWidth(1, fullText);
    }


    // --- 1. HEADER INFO (LEFT ALIGNED, MERGED) ---
    addHeaderInfoRow(0, "Sekolah", _schoolName);
    addHeaderInfoRow(1, "Kelas", _selectedClass?.name ?? "-");
    addHeaderInfoRow(2, "Periode", DateFormat('MMMM yyyy', 'id_ID').format(_selectedPeriod));
    addHeaderInfoRow(3, "Mapel", _selectedMapel ?? "Absensi Harian");


    // --- 2. TABLE HEADER (Row 6 / Index 5) ---
    int headerRow = 5;

    // No (Header Center, Border)
    var cellNo = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: headerRow));
    cellNo.value = xls.TextCellValue("No");
    cellNo.cellStyle = tableHeaderStyle;
    updateWidth(0, "No");

    // Nama Siswa (Header Center, Border)
    var cellNama = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: headerRow));
    cellNama.value = xls.TextCellValue("Nama Siswa");
    cellNama.cellStyle = tableHeaderStyle;
    updateWidth(1, "Nama Siswa Lengkap"); // Lebar awal untuk kolom Nama Siswa

    // Tanggal 1-31 (Border)
    for (int i = 1; i <= daysInMonth; i++) {
      var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1 + i, rowIndex: headerRow));
      cell.value = xls.IntCellValue(i);
      cell.cellStyle = tableHeaderStyle;
      updateWidth(1 + i, "00");
    }

    // Rekap (H, S, I, A) dengan Warna Header
    int colH = 2 + daysInMonth;
    List<Map<String, String>> rekapHeaders = [
      {'label': 'H', 'color': colorH},
      {'label': 'S', 'color': colorS},
      {'label': 'I', 'color': colorI},
      {'label': 'A', 'color': colorA},
    ];

    for (int i = 0; i < rekapHeaders.length; i++) {
      var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colH + i, rowIndex: headerRow));
      cell.value = xls.TextCellValue(rekapHeaders[i]['label']!);

      xls.CellStyle coloredHeaderStyle = xls.CellStyle(
        fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
        bold: true,
        horizontalAlign: xls.HorizontalAlign.Center,
        verticalAlign: xls.VerticalAlign.Center,
        leftBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
        rightBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
        topBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
        bottomBorder: xls.Border(borderStyle: xls.BorderStyle.Thin),
      );
      coloredHeaderStyle.fontColor = xls.ExcelColor.white;
      coloredHeaderStyle.backgroundColor = xls.ExcelColor.fromHexString(rekapHeaders[i]['color']!);

      cell.cellStyle = coloredHeaderStyle;
      updateWidth(colH + i, "00");
    }

    // --- 3. DATA ROWS (SEMUA DIBERI BORDER) ---
    for (int i = 0; i < _students.length; i++) {
      var s = _students[i];
      int rowIndex = headerRow + 1 + i;

      // Kolom 0: No (Border, Center)
      var cellNoData = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: rowIndex));
      cellNoData.value = xls.IntCellValue(i + 1);
      cellNoData.cellStyle = dataStyle;

      // Kolom 1: Nama (Border, Left)
      var cellNamaData = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: rowIndex));
      cellNamaData.value = xls.TextCellValue(s.name);
      cellNamaData.cellStyle = nameDataStyle;
      updateWidth(1, s.name); // Update lebar kolom 1 jika nama siswa lebih panjang

      // Kolom Absensi Harian (Border, Center)
      int h=0, sk=0, iz=0, al=0;
      for (int d = 1; d <= daysInMonth; d++) {
        String status = _attendanceMatrix[s.id]?[d] ?? '-';
        var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1 + d, rowIndex: rowIndex));
        cell.value = xls.TextCellValue(status);
        cell.cellStyle = dataStyle;

        if (status == 'H') h++;
        else if (status == 'S') sk++;
        else if (status == 'I') iz++;
        else if (status == 'A') al++;
      }

      // Kolom Rekap (Border, Center)
      var cellH = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colH, rowIndex: rowIndex));
      cellH.value = xls.IntCellValue(h); cellH.cellStyle = dataStyle;

      var cellS = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colH + 1, rowIndex: rowIndex));
      cellS.value = xls.IntCellValue(sk); cellS.cellStyle = dataStyle;

      var cellI = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colH + 2, rowIndex: rowIndex));
      cellI.value = xls.IntCellValue(iz); cellI.cellStyle = dataStyle;

      var cellA = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: colH + 3, rowIndex: rowIndex));
      cellA.value = xls.IntCellValue(al); cellA.cellStyle = dataStyle;
    }

    // --- 4. FOOTER (TTD) ---
    int footerRow = headerRow + _students.length + 3;

    sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: footerRow)).value =
        xls.TextCellValue("Dicetak: ${DateFormat('d MMMM yyyy', 'id_ID').format(DateTime.now())}");

    int ttdRow = footerRow + 2;
    sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: ttdRow)).value =
        xls.TextCellValue("Wali Kelas / Guru Mapel");

    sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: 1, rowIndex: ttdRow + 4)).value =
        xls.TextCellValue("(  $_teacherName  )");

    // --- 5. TERAPKAN AUTOFIT ---
    colWidths.forEach((col, width) {
      sheet.setColumnWidth(col, width);
    });

    // Simpan File
    final dir = await getApplicationDocumentsDirectory();
    String safeClassName = _selectedClass?.name.replaceAll(RegExp(r'[^\w\s]+'), '') ?? 'Kelas';
    String periodStr = DateFormat('MMMM yyyy', 'id_ID').format(_selectedPeriod);
    String fileName = "Absensi_${safeClassName}_$periodStr.xlsx";

    Directory? saveDir;
    if (Platform.isAndroid) {
      saveDir = Directory('/storage/emulated/0/Download');
      if (!await saveDir.exists()) saveDir = await getExternalStorageDirectory();
    }
    saveDir ??= dir;

    final path = "${saveDir.path}/$fileName";
    final file = File(path);
    await file.writeAsBytes(excel.save()!);
    return file;
  }

  Future<void> _shareReport() async {
    if (_students.isEmpty) return;
    try {
      final file = await _generateExcelFile();
      await Share.shareXFiles([XFile(file.path)], text: "Laporan Absensi ${_selectedClass?.name}");
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal membagikan: $e")));
    }
  }

  Future<void> _downloadReport() async {
    if (_students.isEmpty) return;
    try {
      final file = await _generateExcelFile();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text("File disimpan di: ${file.path}"),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 4),
            )
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal download: $e")));
    }
  }

  // --- UI HELPERS ---
  void _pickMonth() async {
    final DateTime? picked = await showDialog<DateTime>(
      context: context,
      builder: (context) {
        DateTime tempDate = _selectedPeriod;
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => tempDate = DateTime(tempDate.year - 1, tempDate.month)),
                  ),
                  Text("${tempDate.year}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => tempDate = DateTime(tempDate.year + 1, tempDate.month)),
                  ),
                ],
              ),
              content: SizedBox(
                width: double.maxFinite,
                height: 300,
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3, childAspectRatio: 1.5, crossAxisSpacing: 8, mainAxisSpacing: 8,
                  ),
                  itemCount: 12,
                  itemBuilder: (context, index) {
                    final monthDate = DateTime(tempDate.year, index + 1);
                    final isSelected = monthDate.year == _selectedPeriod.year && monthDate.month == _selectedPeriod.month;
                    return GestureDetector(
                      onTap: () => Navigator.pop(context, monthDate),
                      child: Container(
                        decoration: BoxDecoration(
                          color: isSelected ? PastelTheme.primary : Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: isSelected ? PastelTheme.primary : Colors.grey.shade300),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          DateFormat('MMM', 'id_ID').format(monthDate),
                          style: TextStyle(color: isSelected ? Colors.white : Colors.black87, fontWeight: FontWeight.bold),
                        ),
                      ),
                    );
                  },
                ),
              ),
            );
          },
        );
      },
    );

    if (picked != null) {
      setState(() => _selectedPeriod = DateTime(picked.year, picked.month, 1));
      _fetchTableData();
    }
  }

  void _showClassPicker() {
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _classes.length,
      itemBuilder: (_, i) => ListTile(title: Text(_classes[i].name), onTap: () {
        setState(() => _selectedClass = _classes[i]);
        Navigator.pop(context);
        _fetchTableData();
      }),
    ));
  }

  void _showMapelPicker() {
    showModalBottomSheet(context: context, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))), builder: (_) => Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ListTile(title: const Text("Semua / Harian (Tanpa Mapel)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)), onTap: () {
          setState(() => _selectedMapel = null);
          Navigator.pop(context);
          _fetchTableData();
        }),
        const Divider(),
        Expanded(child: ListView.builder(
          itemCount: _mapels.length,
          itemBuilder: (_, i) => ListTile(title: Text(_mapels[i]), onTap: () {
            setState(() => _selectedMapel = _mapels[i]);
            Navigator.pop(context);
            _fetchTableData();
          }),
        )),
      ],
    ));
  }

  @override
  Widget build(BuildContext context) {
    int daysInMonth = DateTime(_selectedPeriod.year, _selectedPeriod.month + 1, 0).day;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Riwayat Absensi", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 18)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.share_outlined, color: Colors.black), tooltip: "Bagikan", onPressed: _shareReport),
          IconButton(icon: const Icon(Icons.cloud_download_outlined, color: Colors.black), tooltip: "Download", onPressed: _downloadReport),
        ],
      ),
      body: Column(
        children: [
          // 1. FILTER CARD
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: Colors.grey.shade200), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 4))]),
            child: Column(
              children: [
                _buildFilterRow(Icons.store_mall_directory_outlined, "Kelas", _selectedClass?.name ?? "Pilih Kelas", _showClassPicker),
                const Divider(height: 1, indent: 50, endIndent: 16),
                _buildFilterRow(Icons.calendar_month_outlined, "Periode", DateFormat("MMMM yyyy", "id_ID").format(_selectedPeriod), _pickMonth),
                const Divider(height: 1, indent: 50, endIndent: 16),
                _buildFilterRow(Icons.book_outlined, "Mapel", _selectedMapel ?? "Pilih mapel (Opsional)", _showMapelPicker),
              ],
            ),
          ),

          // 2. DATA TABLE
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _students.isEmpty
                ? const Center(child: Text("Tidak ada data siswa."))
                : SingleChildScrollView(
              scrollDirection: Axis.vertical,
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  columnSpacing: 10,
                  headingRowColor: WidgetStateProperty.all(Colors.white),
                  dataRowMinHeight: 60, dataRowMaxHeight: 60,
                  border: const TableBorder(verticalInside: BorderSide(color: Color(0xFFEEEEEE))),
                  columns: [
                    const DataColumn(label: SizedBox(width: 100, child: Text("SISWA", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)))),
                    for (int i = 1; i <= daysInMonth; i++)
                      DataColumn(label: Container(
                        width: 45, alignment: Alignment.center,
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Text(DateFormat('E', 'id_ID').format(DateTime(_selectedPeriod.year, _selectedPeriod.month, i)).toUpperCase(), style: const TextStyle(fontSize: 9, color: Colors.grey)),
                          Text(i.toString().padLeft(2, '0'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.black87)),
                        ]),
                      )),
                    DataColumn(label: _buildColoredHeader("H", const Color(0xFF00BFA5))),
                    DataColumn(label: _buildColoredHeader("I", const Color(0xFF2979FF))),
                    DataColumn(label: _buildColoredHeader("S", const Color(0xFFFF9100))),
                    DataColumn(label: _buildColoredHeader("A", const Color(0xFFFF1744))),
                  ],
                  rows: _students.map((student) {
                    int countH = 0, countI = 0, countS = 0, countA = 0;
                    for(int d=1; d<=daysInMonth; d++) {
                      String s = _attendanceMatrix[student.id]?[d] ?? '';
                      if(s == 'H') countH++; else if(s == 'I') countI++; else if(s == 'S') countS++; else if(s == 'A') countA++;
                    }
                    return DataRow(cells: [
                      DataCell(Row(children: [
                        StudentAvatar(student: student, radius: 16),
                        const SizedBox(width: 8),
                        Expanded(child: Text(student.name.split(" ")[0], overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500))),
                      ])),
                      for (int i = 1; i <= daysInMonth; i++) DataCell(Center(child: _buildStatusBubble(_attendanceMatrix[student.id]?[i]))),
                      DataCell(Center(child: Text("$countH", style: const TextStyle(fontWeight: FontWeight.bold)))),
                      DataCell(Center(child: Text("$countI", style: const TextStyle(fontWeight: FontWeight.bold)))),
                      DataCell(Center(child: Text("$countS", style: const TextStyle(fontWeight: FontWeight.bold)))),
                      DataCell(Center(child: Text("$countA", style: const TextStyle(fontWeight: FontWeight.bold)))),
                    ]);
                  }).toList(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(IconData icon, String label, String value, VoidCallback onTap) {
    return ListTile(
      onTap: onTap, dense: true, visualDensity: VisualDensity.compact,
      leading: Icon(icon, color: Colors.blue[300], size: 20),
      title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        Row(children: [Text(value, style: TextStyle(color: Colors.grey[600], fontSize: 13)), const SizedBox(width: 4), const Icon(Icons.chevron_right, size: 18, color: Colors.grey)]),
      ]),
    );
  }

  Widget _buildColoredHeader(String text, Color color) {
    return Container(width: 40, height: 30, alignment: Alignment.center, color: color, child: Text(text, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)));
  }

  Widget _buildStatusBubble(String? status) {
    if (status == null || status == '-') return Container(width: 24, height: 24, decoration: BoxDecoration(color: Colors.grey[100], shape: BoxShape.circle), child: const Center(child: Text("-", style: TextStyle(color: Colors.grey, fontSize: 10))));
    Color color = Colors.grey;
    if (status == 'H') color = Colors.teal; else if (status == 'I') color = Colors.blue; else if (status == 'S') color = Colors.orange; else if (status == 'A') color = Colors.pink;
    return Container(width: 28, height: 28, decoration: BoxDecoration(color: color.withOpacity(0.15), shape: BoxShape.circle), child: Center(child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11))));
  }
}