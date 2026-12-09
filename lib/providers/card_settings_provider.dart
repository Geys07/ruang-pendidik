import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ruangpendidik/main.dart'; // Import supabase client

class CardSettingsProvider with ChangeNotifier {
  // Default values
  String _schoolName = 'Nama Sekolah';
  String _schoolAddress = 'Alamat Sekolah';
  File? _schoolLogoFile;

  // Getters
  String get schoolName => _schoolName;
  String get schoolAddress => _schoolAddress;
  File? get schoolLogoFile => _schoolLogoFile;

  // --- 1. LOAD DATA (Dipanggil saat init) ---
  Future<void> loadSettings() async {
    final user = supabase.auth.currentUser;

    // A. Load Text dari Supabase
    if (user != null) {
      try {
        final data = await supabase
            .from('school_info')
            .select()
            .eq('user_id', user.id)
            .maybeSingle();

        if (data != null) {
          _schoolName = data['school_name'] ?? 'Nama Sekolah';
          _schoolAddress = data['school_address'] ?? 'Alamat Sekolah';
        }
      } catch (e) {
        debugPrint("Gagal load data sekolah dari DB: $e");
      }
    }

    // B. Load Logo dari Local Storage
    try {
      final prefs = await SharedPreferences.getInstance();
      final logoPath = prefs.getString('school_logo_path');
      if (logoPath != null) {
        final file = File(logoPath);
        if (await file.exists()) {
          _schoolLogoFile = file;
        }
      }
    } catch (e) {
      debugPrint("Gagal load logo: $e");
    }

    notifyListeners();
  }

  // --- 2. UPDATE SCHOOL NAME (Sesuai UI Anda) ---
  void updateSchoolName(String name) {
    _schoolName = name;
    notifyListeners();
    _saveToSupabase(); // Simpan otomatis ke database
  }

  // --- 3. UPDATE SCHOOL ADDRESS (Sesuai UI Anda) ---
  void updateSchoolAddress(String address) {
    _schoolAddress = address;
    notifyListeners();
    _saveToSupabase(); // Simpan otomatis ke database
  }

  // Helper untuk menyimpan ke Supabase
  Future<void> _saveToSupabase() async {
    final user = supabase.auth.currentUser;
    if (user != null) {
      try {
        await supabase.from('school_info').upsert({
          'user_id': user.id,
          'school_name': _schoolName,
          'school_address': _schoolAddress,
        }, onConflict: 'user_id');
      } catch (e) {
        debugPrint("Gagal simpan ke DB: $e");
      }
    }
  }

  // --- 4. PICK LOGO ---
  Future<void> pickSchoolLogo() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);

      if (pickedFile != null) {
        // Simpan file ke direktori aplikasi agar permanen
        final directory = await getApplicationDocumentsDirectory();
        final fileName = 'school_logo_${DateTime.now().millisecondsSinceEpoch}.jpg';
        final savedImage = await File(pickedFile.path).copy('${directory.path}/$fileName');

        _schoolLogoFile = savedImage;
        notifyListeners();

        // Simpan path-nya ke SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('school_logo_path', savedImage.path);
      }
    } catch (e) {
      debugPrint("Gagal pick image: $e");
    }
  }
}