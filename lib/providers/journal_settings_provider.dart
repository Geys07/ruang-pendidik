import 'package:flutter/material.dart';

class JournalSettingsProvider with ChangeNotifier {
  bool _showMapel = false;
  bool _showAttendanceSummary = false;

  bool get showMapel => _showMapel;
  bool get showAttendanceSummary => _showAttendanceSummary;

  void toggleMapel(bool value) {
    _showMapel = value;
    notifyListeners();
  }

  void toggleAttendanceSummary(bool value) {
    _showAttendanceSummary = value;
    notifyListeners();
  }
}
