import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ruangpendidik/models/student_model.dart';

class StudentAvatar extends StatefulWidget {
  final Student student;
  final double radius;
  final Color? backgroundColor;
  final Color? foregroundColor;

  const StudentAvatar({super.key, 
    required this.student,
    this.radius = 30,
    this.backgroundColor,
    this.foregroundColor,
  });

  @override
  State<StudentAvatar> createState() => _StudentAvatarState();
}

class _StudentAvatarState extends State<StudentAvatar> {
  File? _photoFile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  @override
  void didUpdateWidget(covariant StudentAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.student.id != oldWidget.student.id) {
      _loadPhoto();
    }
  }

  Future<void> _loadPhoto() async {
    setState(() => _isLoading = true);
    try {
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/student_photos/${widget.student.id}.webp');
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
        backgroundColor: widget.backgroundColor ?? Colors.grey[200],
        child: const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    ImageProvider? imageProvider = _photoFile != null ? FileImage(_photoFile!) : null;

    return CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor ?? Colors.blue[50],
      backgroundImage: imageProvider,
      // FIX: Only provide onBackgroundImageError when backgroundImage is not null to prevent assertion error.
      onBackgroundImageError: imageProvider != null ? (exception, stackTrace) {
        debugPrint("Error loading background image for ${widget.student.id}: $exception");
      } : null,
      child: imageProvider == null
          ? Text(
              widget.student.name.isNotEmpty ? widget.student.name[0].toUpperCase() : '?',
              style: TextStyle(fontSize: widget.radius * 0.8, color: widget.foregroundColor ?? Colors.blue[600]),
            )
          : null,
    );
  }
}
