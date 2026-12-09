import 'dart:convert';
import 'dart:typed_data';
import 'package:docx_template/docx_template.dart';
import 'package:file_saver/file_saver.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:ruangpendidik/models/ai_models.dart';

class ExportService {

  static Future<String?> export(GeneratedContent content) async {
    final name = "${content.type.toLowerCase()}_${content.topic.replaceAll(' ', '_').toLowerCase()}";
    
    Uint8List docxBytes;
    try {
      switch (content.type) {
        case 'QUIZ':
          docxBytes = await _createQuizDocx(content);
          break;
        case 'RPP':
          docxBytes = await _createRppDocx(content);
          break;
        case 'RUBRIC':
          docxBytes = await _createRubricDocx(content);
          break;
        default:
          throw Exception('Tipe konten tidak didukung.');
      }
    } catch (e) {
      throw Exception('Gagal saat membuat dokumen .docx: $e');
    }

    try {
      return await FileSaver.instance.saveFile(name: name, bytes: docxBytes, fileExtension: 'docx');
    } catch (e) {
      throw Exception('Gagal saat menyimpan file ke perangkat: $e');
    }
  }

  static Future<DocxTemplate> _getTemplate(String templateName) async {
    try {
      final byteData = await rootBundle.load('assets/templates/$templateName.docx');
      final assetBytes = byteData.buffer.asUint8List(byteData.offsetInBytes, byteData.lengthInBytes);
      final mutableBytes = List<int>.from(assetBytes, growable: true);
      return DocxTemplate.fromBytes(mutableBytes);
    } catch (e) {
      throw Exception('Gagal memuat atau memproses template $templateName.docx: $e');
    }
  }

  static Future<Uint8List> _createQuizDocx(GeneratedContent content) async {
    final List<dynamic> questions = json.decode(content.jsonContent);
    final docx = await _getTemplate("quiz_template");

    final List<RowContent> questionRows = [];
    for (var q in questions) {
      questionRows.add(RowContent()
        ..add(TextContent("no", (q['no'] ?? '').toString()))
        ..add(TextContent("soal", (q['soal'] ?? '').toString()))
        ..add(TextContent("pilihan", (q['pilihan'] as List?)?.map((p) => p.toString()).join('\n') ?? ''))
        ..add(TextContent("kunci", (q['kunci'] ?? '').toString()))
        ..add(TextContent("pembahasan", (q['pembahasan'] ?? '').toString())));
    }

    Content c = Content()..add(TableContent("soals", questionRows));
    final d = await docx.generate(c);
    if (d == null) throw Exception('Metode generate() menghasilkan null.');
    return Uint8List.fromList(d);
  }

  static Future<Uint8List> _createRppDocx(GeneratedContent content) async {
    final Map<String, dynamic> data = json.decode(content.jsonContent);
    final docx = await _getTemplate("rpp_template");

    final infoUmum = data['informasi_umum'] ?? {};
    final komponenInti = data['komponen_inti'] ?? {};
    final kegiatan = data['kegiatan_pembelajaran'] ?? {};
    final asesmen = data['asesmen'] ?? {};

    final kegiatanIntiText = (kegiatan['kegiatan_inti'] as List? ?? []).map((t) {
      final tahap = (t['tahap'] ?? '').toString();
      final kegiatanDetail = (t['kegiatan'] ?? '').toString();
      return "- $tahap: $kegiatanDetail";
    }).join('\n');

    Content c = Content()
      // --- FIX: Menghapus penanganan null yang tidak perlu sesuai model data ---
      ..add(TextContent("mapel", content.subject))
      ..add(TextContent("topik", content.topic))
      ..add(TextContent("identitas", (infoUmum['identitas'] ?? '').toString()))
      ..add(TextContent("profil_pancasila", (infoUmum['profil_pelajar_pancasila'] as List?)?.map((e) => e.toString()).join(', ') ?? ''))
      ..add(TextContent("tujuan", (komponenInti['tujuan'] ?? '').toString()))
      ..add(TextContent("pemahaman_bermakna", (komponenInti['pemahaman_bermakna'] ?? '').toString()))
      ..add(TextContent("pertanyaan_pemantik", (komponenInti['pertanyaan_pemantik'] as List?)?.map((e) => e.toString()).join('\n') ?? ''))
      ..add(TextContent("pendahuluan", (kegiatan['pendahuluan'] ?? '').toString()))
      ..add(TextContent("kegiatan_inti", kegiatanIntiText))
      ..add(TextContent("penutup", (kegiatan['penutup'] ?? '').toString()))
      ..add(TextContent("asesmen_jenis", (asesmen['jenis'] ?? '').toString()))
      ..add(TextContent("asesmen_instrumen", (asesmen['instrumen'] ?? '').toString()));

    final d = await docx.generate(c);
    if (d == null) throw Exception('Metode generate() menghasilkan null.');
    return Uint8List.fromList(d);
  }

  static Future<Uint8List> _createRubricDocx(GeneratedContent content) async {
    final Map<String, dynamic> data = json.decode(content.jsonContent);
    final docx = await _getTemplate("rubric_template");

    final List<dynamic> rubricTable = data['tabel_rubrik'] ?? [];
    final List<RowContent> tableRows = [];

    for (var kriteria in rubricTable) {
      final List<dynamic> levels = kriteria['level_penilaian'] ?? [];
      String levelText = levels.map((l) {
        final skor = (l['skor'] ?? '').toString();
        final label = (l['label'] ?? '').toString();
        final deskripsi = (l['deskripsi'] ?? '').toString();
        return "$skor ($label): $deskripsi";
      }).join('\n\n');
      
      tableRows.add(RowContent()
        ..add(TextContent('kriteria', (kriteria['kriteria'] ?? '').toString()))
        ..add(TextContent('bobot', (kriteria['bobot'] ?? '').toString()))
        ..add(TextContent('deskripsi', levelText)));
    }

    Content c = Content()
      ..add(TextContent("judul", (data['judul'] ?? 'Rubrik Penilaian').toString()))
      ..add(TextContent("deskripsi_tugas", (data['deskripsi_tugas'] ?? '').toString()))
      ..add(TableContent("rubriks", tableRows));

    final d = await docx.generate(c);
    if (d == null) throw Exception('Metode generate() menghasilkan null.');
    return Uint8List.fromList(d);
  }
}
