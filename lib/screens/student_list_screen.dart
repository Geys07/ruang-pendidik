import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/student_model.dart';
import 'package:ruangpendidik/models/kelas_model.dart';
import 'package:ruangpendidik/providers/sort_settings_provider.dart';
import 'package:ruangpendidik/screens/student_detail_screen.dart';
import 'package:ruangpendidik/screens/add_student_form_screen.dart';
import 'package:ruangpendidik/widgets/student_avatar.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  List<Student> _allStudents = [];
  List<Kelas> _allClasses = [];
  String? _selectedClass = 'Semua Kelas';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    setState(() => _isLoading = true);
    try {
      final classRes = await supabase.from('classes').select().order('name');
      final classes = (classRes as List).map((e) => Kelas.fromSupabase(e)).toList();

      final studentRes = await supabase.from('students').select();
      final students = (studentRes as List).map((e) => Student.fromSupabase(e)).toList();

      if (mounted) {
        setState(() {
          _allClasses = classes;
          _allStudents = students;
          _isLoading = false;
        });
      }
    } catch (e) {
      if(mounted) setState(() => _isLoading = false);
    }
  }

  void _showSortDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        return Consumer<SortSettingsProvider>(
            builder: (context, sortProvider, _) {
              return Container(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
                    const SizedBox(height: 20),
                    const Text("Urutkan Siswa", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: PastelTheme.textDark)),
                    const SizedBox(height: 16),
                    _buildSortOption("Nama A-Z", SortType.nameAsc, sortProvider),
                    _buildSortOption("Nama Z-A", SortType.nameDesc, sortProvider),
                    _buildSortOption("NIS A-Z", SortType.nisAsc, sortProvider),
                    _buildSortOption("NIS Z-A", SortType.nisDesc, sortProvider),
                  ],
                ),
              );
            }
        );
      },
    );
  }

  Widget _buildSortOption(String title, SortType type, SortSettingsProvider provider) {
    final isSelected = provider.currentSort == type;
    return ListTile(
      title: Text(title, style: TextStyle(color: isSelected ? PastelTheme.primary : PastelTheme.textDark, fontWeight: isSelected ? FontWeight.bold : FontWeight.w500)),
      onTap: () {
        provider.setSortType(type);
        Navigator.pop(context);
      },
      trailing: isSelected ? const Icon(Icons.check_circle_rounded, color: PastelTheme.primary) : null,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      tileColor: isSelected ? PastelTheme.cardBlue : null,
    );
  }

  void _showAddStudentDialog() {
    if (_selectedClass == 'Semua Kelas' || _selectedClass == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Pilih kelas spesifik terlebih dahulu')));
      return;
    }

    try {
      final selectedKelasObj = _allClasses.firstWhere((c) => c.name == _selectedClass);
      Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => AddStudentFormScreen(kelas: selectedKelasObj))
      ).then((_) => _fetchData());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Data kelas tidak valid')));
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Student> filtered = _selectedClass == 'Semua Kelas'
        ? _allStudents
        : _allStudents.where((s) => s.className == _selectedClass).toList();

    final sortProvider = Provider.of<SortSettingsProvider>(context);
    filtered = sortProvider.sortStudents(filtered);

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Daftar Siswa", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(icon: const Icon(Icons.person_add_alt_1_rounded, color: Colors.black), onPressed: _showAddStudentDialog),
          IconButton(icon: const Icon(Icons.sort_rounded, color: Colors.black), onPressed: _showSortDialog),
        ],
      ),
      body: Column(
        children: [
          // FILTER KELAS (Soft Card)
          Container(
            margin: const EdgeInsets.all(16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: PastelTheme.radius,
              boxShadow: [PastelTheme.shadow],
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: BorderRadius.circular(12)),
                  child: const Icon(Icons.filter_list_rounded, color: PastelTheme.primary),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Filter Kelas", style: TextStyle(color: Colors.grey, fontSize: 12)),
                      DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: _allClasses.any((c) => c.name == _selectedClass) ? _selectedClass : 'Semua Kelas',
                          isExpanded: true,
                          isDense: true,
                          icon: const Icon(Icons.keyboard_arrow_down_rounded, color: PastelTheme.primary),
                          style: const TextStyle(color: PastelTheme.textDark, fontWeight: FontWeight.bold, fontSize: 16),
                          items: ['Semua Kelas', ..._allClasses.map((c) => c.name)].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                          onChanged: (val) => setState(() => _selectedClass = val),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // GRID SISWA
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(Icons.group_off_rounded, size: 80, color: Colors.grey[300]),
              const SizedBox(height: 16),
              const Text("Tidak ada siswa ditemukan", style: TextStyle(color: Colors.grey))
            ]))
                : GridView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 0.85,
              ),
              itemCount: filtered.length,
              itemBuilder: (context, index) => _buildStudentCard(filtered[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStudentCard(Student student) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () {
            Kelas? kelasObj;
            try {
              kelasObj = _allClasses.firstWhere((c) => c.name == student.className);
            } catch (_) {
              kelasObj = Kelas(id: '0', name: student.className);
            }
            Navigator.push(context, MaterialPageRoute(builder: (_) => StudentDetailScreen(student: student, kelas: kelasObj!))).then((_) => _fetchData());
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                StudentAvatar(student: student, radius: 40, backgroundColor: PastelTheme.cardPurple, foregroundColor: Colors.purple),
                const SizedBox(height: 16),
                Text(
                    student.name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: PastelTheme.textDark)
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: PastelTheme.bg, borderRadius: BorderRadius.circular(8)),
                  child: Text("# ${student.id}", style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}