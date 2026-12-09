import 'package:flutter/material.dart';

class PastelTheme {
  static const Color primary = Color(0xFF5C6BC0); // Indigo 300
  static const Color bg = Color(0xFFF8F9FD);
  static const Color textDark = Color(0xFF424242);
  static const Color textGrey = Color(0xFFAAAAAA);

  static const Color cardBlue = Color(0xFFE3F2FD);
  static const Color cardGreen = Color(0xFFE8F5E9);
  static const Color cardOrange = Color(0xFFFFF3E0);
  static const Color cardPink = Color(0xFFFCE4EC);
  static const Color cardPurple = Color(0xFFF3E5F5);
  static const Color cardYellow = Color(0xFFFFFDE7); // <-- BARU: Menambahkan cardYellow

  static final BorderRadius radius = BorderRadius.circular(16);
  static final BoxShadow shadow = BoxShadow(
    color: Colors.black.withOpacity(0.04),
    blurRadius: 15,
    offset: const Offset(0, 5),
  );

  // --- PERBAIKAN: Memastikan hintText diterima dengan benar ---
  static InputDecoration inputDecoration(String label, {IconData? icon, String? hintText}) {
    return InputDecoration(
      labelText: label,
      hintText: hintText, // Menggunakan parameter hintText
      hintStyle: const TextStyle(color: Colors.grey),
      prefixIcon: icon != null ? Icon(icon, color: primary) : null,
      border: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: Colors.grey.shade200),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: primary, width: 2),
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}