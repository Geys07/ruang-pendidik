import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

// Nama file foto profil yang disimpan secara lokal
const String USER_PHOTO_FILENAME = 'user_profile_photo.webp';

class UserAvatar extends StatefulWidget {
  final double radius;
  final String? initials;
  final String? fallbackEmail;
  final bool canEdit;
  final VoidCallback? onEditTap;

  const UserAvatar({
    super.key,
    this.radius = 30,
    this.initials,
    this.fallbackEmail,
    this.canEdit = false,
    this.onEditTap,
  });

  @override
  State<UserAvatar> createState() => _UserAvatarState();
}

class _UserAvatarState extends State<UserAvatar> {
  File? _photoFile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  // Method ini dipanggil saat widget di-rebuild (misalnya setelah kembali dari EditProfileScreen)
  @override
  void didUpdateWidget(covariant UserAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Kita memuat ulang foto untuk memastikan tampilan diperbarui
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    setState(() => _isLoading = true);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final filePath = '${directory.path}/$USER_PHOTO_FILENAME';
      final file = File(filePath);

      if (await file.exists()) {
        if (mounted) setState(() => _photoFile = file);
      } else {
        if (mounted) setState(() => _photoFile = null);
      }
    } catch (e) {
      if (mounted) setState(() => _photoFile = null);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return CircleAvatar(
        radius: widget.radius,
        backgroundColor: Colors.grey[200],
        child: const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    final avatarWidget = CircleAvatar(
      radius: widget.radius,
      backgroundColor: Colors.indigo[50],
      backgroundImage: _photoFile != null ? FileImage(_photoFile!) : null,
      onBackgroundImageError: _photoFile != null ? (exception, stackTrace) {
        debugPrint("Error loading user profile image: $exception");
      } : null,
      child: _photoFile == null
          ? Text(
        widget.initials ?? widget.fallbackEmail?.substring(0, 1).toUpperCase() ?? '?',
        style: TextStyle(fontSize: widget.radius * 0.8, color: Colors.indigo[600]),
      )
          : null,
    );

    if (!widget.canEdit) {
      return avatarWidget;
    }

    // Jika canEdit = true (hanya di EditProfileScreen)
    return GestureDetector(
      onTap: widget.onEditTap,
      child: Stack(
        alignment: Alignment.bottomRight,
        children: [
          avatarWidget,
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: Colors.grey.shade200)),
            child: const Icon(Icons.camera_alt_rounded, color: Colors.blue, size: 18),
          )
        ],
      ),
    );
  }
}