import 'package:flutter/material.dart';
import 'package:ruangpendidik/main.dart';
import 'package:ruangpendidik/theme/pastel_theme.dart';
import 'package:ruangpendidik/widgets/user_avatar.dart';
import 'package:ruangpendidik/screens/edit_profile_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final user = supabase.auth.currentUser;

  String _displayName = 'Guru';
  String _email = 'email@example.com';

  @override
  void initState() {
    super.initState();
    _loadUserInfo();
  }

  // Refetch user data after editing
  void _loadUserInfo() {
    if (user == null) return;

    // Prioritas 1: 'display_name' (Nama custom dari edit profil)
    final customName = user!.userMetadata?['display_name'] as String?;
    // Prioritas 2: 'full_name' (Nama dari Google/Provider)
    final fullName = user!.userMetadata?['full_name'] as String?;
    final email = user!.email ?? 'email@example.com';

    setState(() {
      _displayName = customName ?? fullName ?? email.split('@').first;
      _email = email;
    });
  }

  Future<void> _navigateToEditProfile() async {
    // Navigasi ke laman edit dan tunggu hasilnya
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfileScreen()),
    );
    // Refresh data jika EditProfileScreen mengirim sinyal sukses
    if (result == true && mounted) {
      _loadUserInfo();
    }
  }

  @override
  Widget build(BuildContext context) {
    // Mengambil inisial nama depan
    final initials = _displayName.isNotEmpty ? _displayName.split(' ').first[0] : '?';

    return Scaffold(
      backgroundColor: PastelTheme.bg,
      appBar: AppBar(
        title: const Text("Profil Saya", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
        backgroundColor: PastelTheme.bg, elevation: 0, centerTitle: true,
        leading: IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.black), onPressed: () => Navigator.pop(context)),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // HEADER PROFILE (FOTO, NAMA, EMAIL)
          Center(
            child: Column(
              children: [
                UserAvatar(
                  radius: 48,
                  initials: initials,
                  fallbackEmail: _email,
                ),
                const SizedBox(height: 16),
                Text(_displayName, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: PastelTheme.textDark)),
                const SizedBox(height: 4),
                Text(_email, style: const TextStyle(fontSize: 14, color: PastelTheme.textGrey)),
              ],
            ),
          ),
          const SizedBox(height: 30),

          // MENU EDIT PROFIL
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
            child: _buildMenuItem(
              Icons.edit_rounded,
              "Edit Profil",
              Colors.blue,
              _navigateToEditProfile,
            ),
          ),
          const SizedBox(height: 16),

          // MENU LOGOUT (Pilihan untuk keluar)
          Container(
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24), boxShadow: [PastelTheme.shadow]),
            child: _buildMenuItem(
                Icons.logout_rounded,
                "Keluar Akun",
                Colors.red,
                    () => Navigator.pop(context) // Kembali ke Home agar SettingsScreen/LogOut dialog bisa diakses
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, Color color, VoidCallback onTap) {
    return ListTile(
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      leading: Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12)), child: Icon(icon, color: color)),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
      trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
    );
  }
}