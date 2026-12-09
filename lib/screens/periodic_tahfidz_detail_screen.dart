import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/assessment_model.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/screens/edit_periodic_tahfidz_screen.dart';
// Gunakan alias 'xls' untuk excel
import 'package:excel/excel.dart' as xls;
import 'package:path_provider/path_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PeriodicTahfidzDetailScreen extends StatefulWidget {
  final String assessmentId;
  const PeriodicTahfidzDetailScreen({super.key, required this.assessmentId});

  @override
  State<PeriodicTahfidzDetailScreen> createState() => _PeriodicTahfidzDetailScreenState();
}

class _PeriodicTahfidzDetailScreenState extends State<PeriodicTahfidzDetailScreen> {
  bool _isLoading = true;
  Assessment? _assessment;
  Kelas? _kelas;
  List<Student> _students = [];

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final assessmentRes = await supabase.from('assessments').select().eq('id', widget.assessmentId).single();
      final assessment = Assessment.fromSupabase(assessmentRes);

      final classRes = await supabase.from('classes').select().eq('id', assessment.classId).single();
      final kelas = Kelas.fromSupabase(classRes);

      final studentRes = await supabase.from('students').select().eq('class_name', kelas.name).order('name');
      final students = (studentRes as List).map((data) => Student.fromSupabase(data)).toList();

      setState(() {
        _assessment = assessment;
        _kelas = kelas;
        _students = students;
        _isLoading = false;
      });
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAssessment() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus Data?'),
        content: const Text('Data penilaian ini akan dihapus permanen.'),
        actions: [
          TextButton(child: const Text('Batal'), onPressed: () => Navigator.pop(ctx, false)),
          TextButton(child: const Text('Hapus', style: TextStyle(color: Colors.red)), onPressed: () => Navigator.pop(ctx, true)),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await supabase.from('assessments').delete().eq('id', widget.assessmentId);
        if(mounted) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data dihapus')));
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
      }
    }
  }

  // --- HELPER UNTUK NAMA GURU ---
  String _getTeacherDisplayName(User? user) {
    if (user == null) return 'Guru';
    final customName = user.userMetadata?['display_name'] as String?;
    final fullName = user.userMetadata?['full_name'] as String?;
    final emailName = user.email?.split('@').first;
    return customName ?? fullName ?? emailName ?? 'Guru';
  }

  // --- HELPER STYLE (SAFE MODE & BORDER) ---
  xls.CellStyle createStyle({
    bool bold = false,
    bool border = true, // Default pakai border
    String? hexColor,   // Warna Background (Opsional)
    xls.HorizontalAlign align = xls.HorizontalAlign.Center,
  }) {
    var style = xls.CellStyle(
      fontFamily: xls.getFontFamily(xls.FontFamily.Arial),
      verticalAlign: xls.VerticalAlign.Center,
      horizontalAlign: align,
    );

    style.isBold = bold; // Gunakan isBold

    if (hexColor != null) {
      style.backgroundColor = xls.ExcelColor.fromHexString(hexColor);
      style.fontColor = xls.ExcelColor.white; // Jika ada background, font putih
    }

    if (border) {
      // Border Hitam Tipis (Default)
      var borderObj = xls.Border(borderStyle: xls.BorderStyle.Thin);
      style.leftBorder = borderObj;
      style.rightBorder = borderObj;
      style.topBorder = borderObj;
      style.bottomBorder = borderObj;
    }

    return style;
  }

  String _calculateGrade(double score) {
    if (score >= 92) return 'A';
    if (score >= 83) return 'B';
    if (score >= 75) return 'C';
    return 'D';
  }

  // --- FUNGSI DOWNLOAD EXCEL (AUTOFIT TAHFIDZ) ---
  Future<void> _downloadExcel() async {
    setState(() => _isLoading = true);
    try {
      var excel = xls.Excel.createExcel();
      String sheetName = "Nilai Tahfidz";
      xls.Sheet sheet = excel[sheetName];
      excel.setDefaultSheet(sheetName);

      // 1. Logic Autofit
      Map<int, double> colWidths = {};

      void updateWidth(int col, String text) {
        double length = text.length.toDouble();
        double estimatedWidth = length * 1.2;
        if (estimatedWidth < 8) estimatedWidth = 8;
        if (estimatedWidth > 60) estimatedWidth = 60;

        if ((colWidths[col] ?? 0) < estimatedWidth) {
          colWidths[col] = estimatedWidth;
        }
      }

      // 2. Styles
      var headerStyle = createStyle(bold: true, hexColor: "#2196F3"); // Biru
      var dataStyle = createStyle(border: true);
      var nameStyle = createStyle(border: true, align: xls.HorizontalAlign.Left);

      // 3. Header Row
      List<String> headers = [
        "No.", "Nama", "NIS", "Nama Kelas", "Nama Guru",
        "Makhraj", "Tajwid", "Hafalan", "Rata-rata", "Grade",
        "Surah", "Ayat"
      ];

      for (int i = 0; i < headers.length; i++) {
        var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: i, rowIndex: 0));
        cell.value = xls.TextCellValue(headers[i]);
        cell.cellStyle = headerStyle;
        updateWidth(i, headers[i]);
      }

      // PERBAIKAN: Menggunakan nama guru yang di-cache
      String teacherName = _getTeacherDisplayName(supabase.auth.currentUser);

      // 4. Data Rows
      for (int i = 0; i < _students.length; i++) {
        var student = _students[i];
        int rowIndex = i + 1;

        final res = _assessment!.results[student.id] as Map<String, dynamic>? ?? {};

        double makhraj = (res['makhraj'] ?? 0).toDouble();
        double tajwid = (res['tajwid'] ?? 0).toDouble();
        double hafalan = (res['hafalan'] ?? 0).toDouble();
        double rata = (res['rata_rata'] ?? 0).toDouble();

        String grade = _calculateGrade(rata);
        String surah = res['surah_name']?.toString() ?? '-';
        String ayat = res['ayat']?.toString() ?? '-';

        List<dynamic> rowValues = [
          i + 1,
          student.name,
          student.id,
          _kelas!.name,
          teacherName,
          makhraj,
          tajwid,
          hafalan,
          rata,
          grade,
          surah,
          ayat,
        ];

        for (int col = 0; col < rowValues.length; col++) {
          var cell = sheet.cell(xls.CellIndex.indexByColumnRow(columnIndex: col, rowIndex: rowIndex));
          var value = rowValues[col];

          if (value is int) {
            cell.value = xls.IntCellValue(value);
            updateWidth(col, value.toString());
          } else if (value is double) {
            cell.value = xls.DoubleCellValue(value);
            updateWidth(col, value.toString());
          } else {
            cell.value = xls.TextCellValue(value.toString());
            updateWidth(col, value.toString());
          }

          cell.cellStyle = (col == 1) ? nameStyle : dataStyle;
        }
      }

      // 5. Terapkan Lebar Kolom
      colWidths.forEach((colIndex, width) {
        sheet.setColumnWidth(colIndex, width + 2);
      });

      // 6. Simpan File
      String fileName = "Tahfidz_${_kelas!.name}_${DateFormat('dd-MM-yyyy').format(DateTime.now())}.xlsx";
      Directory? directory;

      if (Platform.isAndroid) {
        directory = Directory('/storage/emulated/0/Download');
        if (!await directory.exists()) directory = await getExternalStorageDirectory();
      } else {
        directory = await getApplicationDocumentsDirectory();
      }
      directory ??= await getApplicationDocumentsDirectory();

      File file = File("${directory.path}/$fileName");
      await file.create(recursive: true);
      await file.writeAsBytes(excel.save()!);

      if(mounted) {
        ScaffoldMessenger.of(context).clearSnackBars();
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('File tersimpan di:\n${file.path}'),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 3),
              action: SnackBarAction(label: 'OK', textColor: Colors.white, onPressed: () => ScaffoldMessenger.of(context).hideCurrentSnackBar()),
            )
        );
      }

    } catch (e) {
      if(mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal download: $e'), backgroundColor: Colors.red));
      }
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: const Text('Detail Periodik Tahfidz', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFF0F4F8), elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          // TOMBOL EDIT (Sudah Diaktifkan)
          IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.black),
              onPressed: () async {
                if (_assessment == null || _kelas == null) return;

                final result = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => EditPeriodicTahfidzScreen(
                        assessmentData: {
                          'id': _assessment!.id,
                          'title': _assessment!.title,
                          'date': _assessment!.date.toIso8601String(),
                          'results': _assessment!.results,
                          'mapel': 'Tahfidz'
                        },
                        kelas: _kelas!
                    ))
                );

                if (result == true) {
                  _fetchData();
                }
              }
          ),
        ],
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator()) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // INFO CARD
          Card(
            color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("Judul", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                Text(_assessment!.title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                const Divider(),
                _infoRow("Kelas", _kelas!.name),
                _infoRow("Tanggal", DateFormat('dd MMM yyyy', 'id_ID').format(_assessment!.date)),
              ]),
            ),
          ),
          const SizedBox(height: 16),

          // LIST NILAI SISWA
          ..._students.map((student) {
            final res = _assessment!.results[student.id] as Map<String, dynamic>? ?? {};
            final makhraj = res['makhraj'] ?? 0;
            final tajwid = res['tajwid'] ?? 0;
            final hafalan = res['hafalan'] ?? 0;
            final rata = res['rata_rata'] ?? 0;
            final surah = res['surah_name'] ?? '-';
            final ayat = res['ayat'] ?? '-';

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      CircleAvatar(child: Text(student.name[0])),
                      const SizedBox(width: 12),
                      Expanded(child: Text(student.name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(8)),
                        child: Text("Rata-rata: $rata", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800])),
                      )
                    ]),
                    const Divider(),
                    // Grid Nilai
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _scoreItem("Makhraj", makhraj),
                        _scoreItem("Tajwid", tajwid),
                        _scoreItem("Hafalan", hafalan),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(color: Colors.grey[100], borderRadius: BorderRadius.circular(8)),
                      child: Text("Capaian: $surah (Ayat $ayat)", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[700]), textAlign: TextAlign.center),
                    )
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 24),

          // TOMBOL DOWNLOAD
          ElevatedButton.icon(
            onPressed: _downloadExcel,
            icon: const Icon(Icons.download, color: Colors.white),
            label: const Text("Download Laporan (Excel)"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green[700], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
          ),
          const SizedBox(height: 12),

          // Tombol Hapus
          ElevatedButton.icon(
            onPressed: _deleteAssessment,
            icon: const Icon(Icons.delete_outline, color: Colors.white),
            label: const Text("Hapus Penilaian"),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
          )
        ],
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        SizedBox(width: 80, child: Text(label, style: const TextStyle(color: Colors.grey))),
        Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
      ]),
    );
  }

  Widget _scoreItem(String label, dynamic score) {
    return Column(
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: Colors.grey[600])),
        Text("$score", style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
      ],
    );
  }
}