import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:barcode_widget/barcode_widget.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:provider/provider.dart';
import 'package:path_provider/path_provider.dart'; // Import untuk akses file lokal
import 'package:ruangpendidik/main.dart'; // Import supabase client
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/providers/card_settings_provider.dart';
import 'package:ruangpendidik/screens/card_settings_screen.dart';
import 'package:ruangpendidik/providers/sort_settings_provider.dart';

// Halaman untuk mencetak kartu siswa'

class DownloadBarcodeScreen extends StatefulWidget {
  const DownloadBarcodeScreen({super.key});

  @override
  State<DownloadBarcodeScreen> createState() => _DownloadBarcodeScreenState();
}

class _DownloadBarcodeScreenState extends State<DownloadBarcodeScreen> {
  List<Student> _allStudents = [];
  List<Student> _filteredStudents = [];
  List<String> _classes = ['Semua Kelas'];
  String? _selectedClass = 'Semua Kelas';
  bool _isLoading = true;
  bool _isProcessing = false;

  // Format kartu (ID Card size, landscape)
  static const PdfPageFormat cardFormat = PdfPageFormat(85.6 * (72 / 25.4), 54 * (72 / 25.4));
  static final darkBluePdfColor = PdfColor.fromHex('#5C6BC0');
  static final lightBluePdfColor = PdfColor.fromHex('#7986CB');
  static final textPdfColor = PdfColor.fromHex('#3949AB');
  static const darkBlueColor = Color(0xFF5C6BC0);
  static const lightBlueColor = Color(0xFF7986CB);
  static const textColor = Color(0xFF3949AB);

  @override
  void initState() {
    super.initState();
    // Pastikan settings sekolah termuat
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<CardSettingsProvider>(context, listen: false).loadSettings();
    });
    _fetchStudents();
  }

  Future<void> _fetchStudents() async {
    setState(() => _isLoading = true);
    try {
      final response = await supabase.from('students').select();
      final students = response.map((data) => Student.fromSupabase(data)).toList();
      final uniqueClasses = students.map((s) => s.className).toSet().toList();
      uniqueClasses.sort();

      setState(() {
        _allStudents = students;
        _classes = ['Semua Kelas', ...uniqueClasses];
        if (!_classes.contains(_selectedClass)) {
          _selectedClass = 'Semua Kelas';
        }
        _filterStudents();
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal mengambil data: $e'), backgroundColor: Colors.red));
        setState(() => _isLoading = false);
      }
    }
  }

  void _filterStudents() {
    List<Student> temp;
    if (_selectedClass == null || _selectedClass == 'Semua Kelas') {
      temp = List.from(_allStudents);
    } else {
      temp = _allStudents.where((s) => s.className == _selectedClass).toList();
    }

    // --- TERAPKAN SORTING GLOBAL ---
    final sortProvider = Provider.of<SortSettingsProvider>(context, listen: false);
    _filteredStudents = sortProvider.sortStudents(temp);
  }
  // --- HELPER: AMBIL FILE FOTO LOKAL ---
  Future<File?> _getLocalStudentPhoto(String studentId) async {
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/student_photos/$studentId.webp');
      if (await file.exists()) {
        return file;
      }
    } catch (e) {
      debugPrint("Error loading local photo: $e");
    }
    return null;
  }

  // --- HELPER: LOAD IMAGE UNTUK PDF ---
  Future<pw.MemoryImage?> _loadPdfImage(String studentId) async {
    final file = await _getLocalStudentPhoto(studentId);
    if (file != null) {
      final bytes = await file.readAsBytes();
      return pw.MemoryImage(bytes);
    }
    return null;
  }

  Future<pw.ImageProvider> _getSchoolLogo(CardSettingsProvider settings) async {
    if (settings.schoolLogoFile != null && await settings.schoolLogoFile!.exists()) {
      final bytes = await settings.schoolLogoFile!.readAsBytes();
      return pw.MemoryImage(bytes);
    }
    final logoData = await rootBundle.load('assets/images/logo.png');
    return pw.MemoryImage(logoData.buffer.asUint8List());
  }

  Future<void> _processAction(Future<void> Function() action) async {
    setState(() => _isProcessing = true);
    try {
      await action();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  // --- GENERATE SINGLE PDF ---
  Future<void> _generateAndSavePdf(Student student, CardSettingsProvider settings) async {
    // Load foto siswa dulu
    final studentImage = await _loadPdfImage(student.id);

    final pdf = await _createCardPdf(student, settings, studentImage);
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  Future<void> _sharePdf(Student student, CardSettingsProvider settings) async {
    final studentImage = await _loadPdfImage(student.id);

    final pdf = await _createCardPdf(student, settings, studentImage);
    final sanitizedName = student.name.replaceAll(' ', '_').toLowerCase();
    await Printing.sharePdf(bytes: await pdf.save(), filename: 'kartu-$sanitizedName.pdf');
  }

  // --- GENERATE BULK PDF ---
  Future<void> _generateAndSaveAllPdfs(CardSettingsProvider settings) async {
    if (_filteredStudents.isEmpty) return;

    final doc = pw.Document();
    final schoolLogo = await _getSchoolLogo(settings);

    // PRE-LOAD SEMUA FOTO SISWA AGAR PDF TIDAK ERROR ASYNC
    final Map<String, pw.MemoryImage?> studentImages = {};
    for (var s in _filteredStudents) {
      studentImages[s.id] = await _loadPdfImage(s.id);
    }

    final List<List<Student>> studentPages = [];
    for (var i = 0; i < _filteredStudents.length; i += 6) {
      studentPages.add(_filteredStudents.skip(i).take(6).toList());
    }

    final double cardAspectRatio = cardFormat.width / cardFormat.height;

    for (final pageOfStudents in studentPages) {
      doc.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(1.0 * PdfPageFormat.cm),
        build: (pw.Context context) {
          return pw.GridView(
            crossAxisCount: 2,
            childAspectRatio: cardAspectRatio,
            crossAxisSpacing: 0.5 * PdfPageFormat.cm,
            mainAxisSpacing: 0.5 * PdfPageFormat.cm,
            children: pageOfStudents.map((student) {
              // Ambil foto yang sudah di-load
              final photo = studentImages[student.id];

              return pw.FittedBox(
                fit: pw.BoxFit.contain,
                child: _buildPdfCard(student, settings, schoolLogo, photo),
              );
            }).toList(),
          );
        },
      ));
    }

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => doc.save());
  }

  // --- PDF CREATOR HELPERS ---

  Future<pw.Document> _createCardPdf(Student student, CardSettingsProvider settings, pw.MemoryImage? studentPhoto) async {
    final doc = pw.Document();
    final schoolLogo = await _getSchoolLogo(settings);

    doc.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Center(child: _buildPdfCard(student, settings, schoolLogo, studentPhoto));
      },
    ));
    return doc;
  }

  pw.Widget _buildPdfCard(Student student, CardSettingsProvider settings, pw.ImageProvider schoolLogo, pw.MemoryImage? studentPhoto) {
    final photoSize = 45.0;

    // Widget Foto Siswa di PDF
    final photoWidget = studentPhoto != null
        ? pw.Image(studentPhoto, width: photoSize, height: photoSize, fit: pw.BoxFit.cover)
        : pw.Container(width: photoSize, height: photoSize, color: PdfColors.grey200);

    final qrCode = pw.BarcodeWidget(barcode: pw.Barcode.qrCode(), data: student.id, width: 35, height: 35);
    final baseFontSize = 7.0;

    return pw.SizedBox(
      width: cardFormat.width,
      height: cardFormat.height,
      child: pw.Container(
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: PdfColors.grey, width: 0.5),
          color: PdfColors.white,
        ),
        child: pw.Stack(children: [
          pw.Positioned(
            top: 0, left: 0, right: 0,
            child: pw.Container(
              height: cardFormat.height * 0.30,
              color: darkBluePdfColor,
              padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: pw.Row(children: [
                pw.Image(schoolLogo, width: 28, height: 28),
                pw.SizedBox(width: 5),
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      pw.Text(settings.schoolName, maxLines: 1, overflow: pw.TextOverflow.clip, style: pw.TextStyle(color: PdfColors.white, fontWeight: pw.FontWeight.bold, fontSize: 8)),
                      pw.Text(settings.schoolAddress, maxLines: 2, style: const pw.TextStyle(color: PdfColors.white, fontSize: 5)),
                    ],
                  ),
                ),
              ]),
            ),
          ),
          pw.Positioned(
            bottom: 0, left: 0, right: 0,
            child: pw.SizedBox(
              height: 12,
              width: cardFormat.width,
              child: pw.CustomPaint(
                painter: (canvas, size) {
                  canvas..setFillColor(darkBluePdfColor)..drawRect(0, size.y - 8, size.x, 8)..fillPath();
                  canvas..setFillColor(lightBluePdfColor)
                    ..moveTo(0, size.y - 4)
                    ..lineTo(size.x, 0)
                    ..lineTo(size.x, size.y)
                    ..lineTo(0, size.y)
                    ..closePath()
                    ..fillPath();
                },
              ),
            ),
          ),
          pw.Positioned(
            top: cardFormat.height * 0.30,
            left: 0, right: 0,
            bottom: 15,
            child: pw.Padding(
              padding: const pw.EdgeInsets.all(5),
              child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                // TAMPILKAN FOTO SISWA
                pw.ClipRRect(
                    horizontalRadius: 2, verticalRadius: 2,
                    child: photoWidget
                ),
                pw.SizedBox(width: 5),
                pw.Expanded(child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
                  pw.SizedBox(height: 1),
                  pw.Text(student.name, maxLines: 2, overflow: pw.TextOverflow.clip, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: baseFontSize + 1, color: textPdfColor)),
                  pw.SizedBox(height: 2),
                  pw.Table(
                    columnWidths: {0: const pw.FixedColumnWidth(20), 1: const pw.FixedColumnWidth(5), 2: const pw.FlexColumnWidth()},
                    children: [
                      pw.TableRow(children: [pw.Text('NIS', style: pw.TextStyle(color: textPdfColor, fontSize: baseFontSize)), pw.Text(':', style: pw.TextStyle(color: textPdfColor, fontSize: baseFontSize)), pw.Text(student.id, style: pw.TextStyle(color: textPdfColor, fontWeight: pw.FontWeight.bold, fontSize: baseFontSize))]),
                      pw.TableRow(children: [pw.Text('Kelas', style: pw.TextStyle(color: textPdfColor, fontSize: baseFontSize)), pw.Text(':', style: pw.TextStyle(color: textPdfColor, fontSize: baseFontSize)), pw.Text(student.className, style: pw.TextStyle(color: textPdfColor, fontWeight: pw.FontWeight.bold, fontSize: baseFontSize))]),
                    ],
                  ),
                  pw.Spacer(),
                  pw.Align(alignment: pw.Alignment.bottomRight, child: qrCode),
                ])),
              ]),
            ),
          ),
        ]),
      ),
    );
  }

  // --- UI WIDGETS ---

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<CardSettingsProvider>(context);
    return Scaffold(
      backgroundColor: Colors.indigo[50],
      appBar: AppBar(
        title: const Text('Cetak Kartu Pelajar', style: TextStyle(color: Colors.black)),
        backgroundColor: Colors.indigo[50], elevation: 0,
        leading: IconButton(icon: const Icon(Icons.arrow_back, color: Colors.black), onPressed: () => Navigator.of(context).pop()),
        actions: [
          IconButton(icon: const Icon(Icons.settings_outlined, color: Colors.black), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CardSettingsScreen()))),
          IconButton(icon: const Icon(Icons.print_outlined, color: Colors.black), onPressed: _isProcessing ? null : () => _processAction(() => _generateAndSaveAllPdfs(settings))),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: DropdownButtonFormField<String>(
                value: _selectedClass,
                decoration: const InputDecoration(labelText: 'Pilih Kelas', border: OutlineInputBorder(), fillColor: Colors.white, filled: true),
                items: _classes.map((String className) => DropdownMenuItem<String>(value: className, child: Text(className))).toList(),
                onChanged: (String? newValue) => setState(() { _selectedClass = newValue; _filterStudents(); }),
              ),
            ),
            Expanded(
              child: _isProcessing
                  ? const Center(child: CircularProgressIndicator())
                  : ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: _filteredStudents.length,
                itemBuilder: (context, index) => _buildStudentCardPreview(_filteredStudents[index], settings),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentCardPreview(Student student, CardSettingsProvider settings) {
    // PREVIEW GAMBAR: Gunakan FutureBuilder untuk load file lokal
    final studentPhotoWidget = FutureBuilder<File?>(
      future: _getLocalStudentPhoto(student.id),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return Image.file(snapshot.data!, width: 80, height: 80, fit: BoxFit.cover);
        }
        // Jika tidak ada foto, pakai icon default
        return Container(width: 80, height: 80, color: Colors.grey[200], child: const Icon(Icons.person, size: 50, color: Colors.grey));
      },
    );

    final qrCode = BarcodeWidget(barcode: Barcode.qrCode(), data: student.id, width: 35, height: 35);

    return Column(
      children: [
        Card(
          elevation: 4, margin: const EdgeInsets.only(bottom: 8),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          clipBehavior: Clip.antiAlias,
          child: AspectRatio(aspectRatio: cardFormat.width / cardFormat.height, child: Stack(children: [
            Container(color: Colors.white),
            Positioned(top: 0, left: 0, right: 0, height: cardFormat.height * 0.3, child: Container(
              color: darkBlueColor,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(children: [
                if (settings.schoolLogoFile != null) Image.file(settings.schoolLogoFile!, width: 35, height: 35) else Image.asset('assets/images/logo.png', width: 35, height: 35),
                const SizedBox(width: 10),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                  Text(settings.schoolName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                  Text(settings.schoolAddress, style: const TextStyle(color: Colors.white, fontSize: 7)),
                ]),
                ),
              ]),
            )),
            Positioned(bottom: 0, left: 0, right: 0, height: 12, child: CustomPaint(painter: _CardBottomPainter(lightBlueColor, darkBlueColor))),
            Positioned(top: cardFormat.height * 0.3, left: 12, right: 12, bottom: 18, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [

              // TAMPILKAN WIDGET FOTO
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: studentPhotoWidget,
              ),

              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 4),
                Text(student.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: textColor)),
                const SizedBox(height: 6),
                Table(
                  columnWidths: const {0: FixedColumnWidth(30), 1: FixedColumnWidth(5), 2: FlexColumnWidth()},
                  children: [
                    TableRow(children: [const Text('NIS', style: TextStyle(color: textColor, fontSize: 9)), const Text(':', style: TextStyle(color: textColor, fontSize: 9)), Text(student.id, style: const TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 9))]),
                    TableRow(children: [const Text('Kelas', style: TextStyle(color: textColor, fontSize: 9)), const Text(':', style: TextStyle(color: textColor, fontSize: 9)), Text(student.className, style: const TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 9))]),
                  ],
                ),
                const Spacer(),
                Align(alignment: Alignment.bottomRight, child: qrCode),
              ])),
            ])),
          ])),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            TextButton.icon(icon: const Icon(Icons.picture_as_pdf, color: Colors.red), label: const Text('Simpan'), onPressed: _isProcessing ? null : () => _processAction(() => _generateAndSavePdf(student, settings))),
            TextButton.icon(icon: const Icon(Icons.share, color: Colors.blue), label: const Text('Bagikan'), onPressed: _isProcessing ? null : () => _processAction(() => _sharePdf(student, settings))),
          ],
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

class _CardBottomPainter extends CustomPainter {
  final Color lightColor;
  final Color darkColor;
  _CardBottomPainter(this.lightColor, this.darkColor);
  @override
  void paint(Canvas canvas, Size size) {
    final darkPaint = Paint()..color = darkColor;
    final lightPaint = Paint()..color = lightColor;
    canvas.drawRect(Rect.fromLTWH(0, size.height - 8, size.width, 8), darkPaint);
    final lightPath = Path()..moveTo(0, size.height - 4)..lineTo(size.width, 0)..lineTo(size.width, size.height)..lineTo(0, size.height)..close();
    canvas.drawPath(lightPath, lightPaint);
  }
  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}