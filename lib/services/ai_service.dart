import 'dart:typed_data';
import 'package:google_generative_ai/google_generative_ai.dart';

class AiService {
  static const String _apiKey = 'REDACTED_GOOGLE_API_KEY';

  final GenerativeModel _model;

  AiService() : _model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);

  String _cleanResponse(String response) {
    final cleaned = response.replaceAll('```json', '').replaceAll('```', '').trim();
    return cleaned;
  }

  // ### FITUR A: GENERATOR BANK SOAL (QUIZ) ###
  Future<String> generateQuiz({
    required String mapel,
    required String jenjang,
    required String topik,
    required String kesulitan,
    required String bloom,
    required int jumlah,
    required String gayaBahasa, // <-- BARU
    Uint8List? imageBytes,
  }) async {
    final prompt = """
    Bertindaklah sebagai pembuat soal ujian profesional. Buatkan soal berdasarkan:
    Mapel: $mapel, Jenjang: $jenjang, Topik: $topik, Kesulitan: $kesulitan, Bloom: $bloom. Jumlah: $jumlah.
    Gunakan gaya bahasa: $gayaBahasa.

    FORMAT OUTPUT WAJIB JSON ARRAY MURNI (tanpa markdown):
    [{'no':1, 'soal':'...','pilihan':['A...','B...'], 'kunci':'A', 'pembahasan':'...'}]
    """;

    final content = [Content.text(prompt)];
    if (imageBytes != null) {
      content.add(Content.data('image/jpeg', imageBytes));
    }

    final response = await _model.generateContent(content);
    return _cleanResponse(response.text ?? '');
  }

  // ### FITUR B: GENERATOR RPP / MODUL AJAR ###
  Future<String> generateLessonPlan({
    required String mapel,
    required String jenjang,
    required String topik,
    required String tujuan,
    required String modelPembelajaran,
    required String gayaBahasa, // <-- BARU
  }) async {
    final prompt = """
    Bertindaklah sebagai Ahli Kurikulum Merdeka. Buatkan Modul Ajar untuk Mapel: $mapel, Kelas: $jenjang, Topik: $topik. Model Pembelajaran: $modelPembelajaran (Wajib ikuti sintaks model ini!).
    Gunakan gaya bahasa: $gayaBahasa.

    FORMAT OUTPUT WAJIB JSON OBJECT MURNI (tanpa markdown):
    {'informasi_umum': {'identitas':'...', 'profil_pelajar_pancasila':['...']}, 'komponen_inti': {'tujuan':'...', 'pemahaman_bermakna':'...', 'pertanyaan_pemantik':['...']}, 'kegiatan_pembelajaran': {'pendahuluan':'...', 'kegiatan_inti':[{'tahap':'nama_tahap_model', 'kegiatan':'...'}], 'penutup':'...'}, 'asesmen': {'jenis':'...', 'instrumen':'...'}}
    """;

    final response = await _model.generateContent([Content.text(prompt)]);
    return _cleanResponse(response.text ?? '');
  }

  // ### FITUR C: GENERATOR RUBRIK PENILAIAN ###
  Future<String> generateRubric({
    required String mapel,
    required String jenjang,
    required String topik,
    required String jenisTugas,
    required String skalaNilai,
    required String gayaBahasa, // <-- BARU
  }) async {
    final prompt = """
    Bertindaklah sebagai Ahli Asesmen. Buatkan Rubrik Penilaian untuk Tugas: $jenisTugas, Topik: $topik.
    Gunakan gaya bahasa: $gayaBahasa.

    FORMAT OUTPUT WAJIB JSON OBJECT MURNI (tanpa markdown):
    {'judul': '...', 'deskripsi_tugas': '...', 'tabel_rubrik': [{'kriteria': '...', 'bobot': '...', 'level_penilaian': [{'skor': 4, 'label': 'Sangat Baik', 'deskripsi': '...'}]}]}
    """;

    final response = await _model.generateContent([Content.text(prompt)]);
    return _cleanResponse(response.text ?? '');
  }
}
