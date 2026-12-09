import 'package:flutter/material.dart';
import 'package:ruangpendidik/models/student_model.dart';

enum SortType { nameAsc, nameDesc, nisAsc, nisDesc }

class SortSettingsProvider with ChangeNotifier {
  SortType _currentSort = SortType.nameAsc; // Default: Nama A-Z

  SortType get currentSort => _currentSort;

  void setSortType(SortType type) {
    _currentSort = type;
    notifyListeners(); // Beritahu semua layar untuk refresh
  }

  // Helper untuk mengurutkan List Siswa
  List<Student> sortStudents(List<Student> students) {
    List<Student> sortedList = List.from(students);
    switch (_currentSort) {
      case SortType.nameAsc:
        sortedList.sort((a, b) => a.name.compareTo(b.name));
        break;
      case SortType.nameDesc:
        sortedList.sort((a, b) => b.name.compareTo(a.name));
        break;
      case SortType.nisAsc:
        sortedList.sort((a, b) => a.id.compareTo(b.id)); // Asumsi ID adalah NIS
        break;
      case SortType.nisDesc:
        sortedList.sort((a, b) => b.id.compareTo(a.id));
        break;
    }
    return sortedList;
  }
}