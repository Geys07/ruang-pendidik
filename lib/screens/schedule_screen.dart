import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/models/schedule_model.dart';
import 'package:ruangpendidik/screens/schedule_form_screen.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart'; // Import Theme

class ScheduleScreen extends StatefulWidget {
  const ScheduleScreen({super.key});

  @override
  State<ScheduleScreen> createState() => _ScheduleScreenState();
}

class _ScheduleScreenState extends State<ScheduleScreen> {
  String _selectedDay = 'Senin';
  final List<String> _daysShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
  final List<String> _daysFull = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

  List<ScheduleModel> _schedules = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _setToday();
    _fetchSchedules();
  }

  void _setToday() {
    int weekday = DateTime.now().weekday;
    int index = (weekday % 7);
    _selectedDay = _daysFull[index];
  }

  Future<void> _fetchSchedules() async {
    setState(() => _isLoading = true);
    try {
      final userId = supabase.auth.currentUser?.id;
      if (userId == null) return;

      final res = await supabase.from('schedules')
          .select()
          .eq('user_id', userId)
          .eq('day', _selectedDay)
          .order('start_time', ascending: true);

      if (mounted) {
        setState(() {
          _schedules = (res as List).map((e) => ScheduleModel.fromSupabase(e)).toList();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteSchedule(int id) async {
    try {
      await supabase.from('schedules').delete().eq('id', id);
      if(mounted) {
        Navigator.pop(context);
        _fetchSchedules();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Jadwal dihapus")));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Gagal hapus: $e")));
    }
  }

  void _showActionDialog(ScheduleModel item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 20),
            ListTile(
              leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.edit_rounded, color: Colors.blue)),
              title: const Text("Edit Jadwal", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () async {
                Navigator.pop(context);
                final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => ScheduleFormScreen(schedule: item)));
                if (res == true) _fetchSchedules();
              },
            ),
            ListTile(
              leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: PastelTheme.cardPink, borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.delete_rounded, color: Colors.red)),
              title: const Text("Hapus Jadwal", style: TextStyle(fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _deleteSchedule(item.id);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Jadwal Pelajaran", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
        actions: [
          IconButton(
            icon: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(color: PastelTheme.cardBlue, shape: BoxShape.circle),
              child: const Icon(Icons.add_rounded, color: Colors.blue),
            ),
            onPressed: () async {
              final res = await Navigator.push(context, MaterialPageRoute(builder: (_) => const ScheduleFormScreen()));
              if(res == true) _fetchSchedules();
            },
          )
        ],
      ),
      body: Column(
        children: [
          // 1. DAY SELECTOR
          Container(
            height: 80,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _daysFull.length,
              separatorBuilder: (_,__) => const SizedBox(width: 12),
              itemBuilder: (context, index) {
                final dayName = _daysFull[index];
                final dayShort = _daysShort[index];
                final isSelected = dayName == _selectedDay;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedDay = dayName);
                    _fetchSchedules();
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected ? PastelTheme.primary : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: isSelected ? [BoxShadow(color: PastelTheme.primary.withOpacity(0.4), blurRadius: 8, offset: const Offset(0, 4))] : [],
                      border: isSelected ? null : Border.all(color: Colors.grey.shade200),
                    ),
                    child: Center(
                      child: Text(
                          dayShort,
                          style: TextStyle(color: isSelected ? Colors.white : Colors.grey, fontWeight: FontWeight.bold)
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // 2. CONTENT
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _schedules.isEmpty
                ? _buildEmptyState()
                : ListView.builder(
              padding: const EdgeInsets.all(20),
              itemCount: _schedules.length,
              itemBuilder: (context, index) => _buildScheduleCard(_schedules[index]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleCard(ScheduleModel item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: PastelTheme.radius,
        boxShadow: [PastelTheme.shadow],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _showActionDialog(item),
          borderRadius: PastelTheme.radius,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                // Time Pillar
                Column(
                  children: [
                    Text(item.startTime, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    Container(width: 2, height: 10, color: Colors.grey[300], margin: const EdgeInsets.symmetric(vertical: 2)),
                    Text(item.endTime, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
                  ],
                ),
                const SizedBox(width: 20),
                // Content
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: PastelTheme.cardBlue, borderRadius: BorderRadius.circular(16)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.subjectName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: PastelTheme.textDark)),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.location_on_rounded, size: 14, color: Colors.blue[300]),
                            const SizedBox(width: 4),
                            Text(item.className, style: TextStyle(color: Colors.blue[300], fontWeight: FontWeight.w600)),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/images/guru_santai.png', height: 180, width: 250, fit: BoxFit.contain, errorBuilder: (c,e,s) => Icon(Icons.weekend_rounded, size: 80, color: Colors.grey[300])),
          const SizedBox(height: 24),
          Text('Libur / Kosong', style: TextStyle(color: Colors.grey[600], fontSize: 18, fontWeight: FontWeight.w600)),
          Text('Tidak ada jadwal di hari $_selectedDay', style: TextStyle(color: Colors.grey[400])),
        ],
      ),
    );
  }
}