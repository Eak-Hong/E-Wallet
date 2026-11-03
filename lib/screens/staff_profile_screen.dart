import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';

import '../services/boss_request_service.dart';
import '../services/profile_photo_service.dart';
import '../services/user_service.dart';

class StaffProfileScreen extends StatefulWidget {
  final Map<String, dynamic> staff;

  const StaffProfileScreen({super.key, required this.staff});

  @override
  State<StaffProfileScreen> createState() => _StaffProfileScreenState();
}

class _StaffProfileScreenState extends State<StaffProfileScreen> {
  late Map<String, dynamic> staff;

  final ImagePicker _imagePicker = ImagePicker();

  bool isUpdatingPhoto = false;
  bool isUpdatingName = false;

  TextStyle get appFont => GoogleFonts.notoSans();

  @override
  void initState() {
    super.initState();
    staff = Map<String, dynamic>.from(widget.staff);
  }

  Future<void> _pickStaffPhoto() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid ?? '';

      if (uid.isEmpty) {
        throw Exception('Please sign in again.');
      }

      final pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 900,
      );

      if (pickedFile == null || !mounted) return;

      setState(() => isUpdatingPhoto = true);

      final photoData = await ProfilePhotoService.savePhoto(uid, pickedFile);

      if (!mounted) return;

      setState(() {
        staff['profilePhoto'] = photoData;
        isUpdatingPhoto = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Profile photo updated successfully.', style: appFont),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => isUpdatingPhoto = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString(), style: appFont)));
    }
  }

  Future<void> _editStaffName() async {
    final controller = TextEditingController(
      text: staff['name']?.toString() ?? '',
    );

    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Edit Staff Name', style: appFont),
          content: TextField(
            controller: controller,
            maxLength: 80,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Staff Name',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text('Cancel', style: appFont),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, controller.text.trim());
              },
              child: Text('Save', style: appFont),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (newName == null || !mounted) return;

    if (newName.length < 2 || newName.length > 80) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Name must be 2 to 80 characters.', style: appFont),
        ),
      );
      return;
    }

    try {
      setState(() => isUpdatingName = true);

      await BossRequestService.updateStaffProfile(name: newName);

      if (!mounted) return;

      setState(() {
        staff['name'] = newName;
        isUpdatingName = false;
      });

      UserService.currentUserName = newName;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Staff name updated successfully.', style: appFont),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() => isUpdatingName = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(e.toString(), style: appFont)));
    }
  }

  Widget _buildAvatar() {
    final photoData = staff['profilePhoto']?.toString() ?? '';

    if (photoData.startsWith('data:image/') && photoData.contains(',')) {
      try {
        final imageBytes = base64Decode(photoData.split(',').last);

        return CircleAvatar(
          radius: 55,
          child: ClipOval(
            child: Image.memory(
              imageBytes,
              width: 110,
              height: 110,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return const Icon(Icons.person, size: 55);
              },
            ),
          ),
        );
      } catch (_) {
        // Use the default avatar.
      }
    }

    return const CircleAvatar(radius: 55, child: Icon(Icons.person, size: 55));
  }

  Widget _profileInfo({
    required IconData icon,
    required String title,
    required String value,
  }) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icon, color: theme.colorScheme.primary),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: appFont.copyWith(fontSize: 12, color: theme.hintColor),
                ),
                const SizedBox(height: 5),
                Text(value, style: appFont.copyWith(fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          'My Profile',
          style: appFont.copyWith(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const SizedBox(height: 20),

          Center(
            child: Column(
              children: [
                Stack(
                  children: [
                    _buildAvatar(),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Material(
                        color: theme.colorScheme.primary,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: isUpdatingPhoto ? null : _pickStaffPhoto,
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: isUpdatingPhoto
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(
                                    Icons.camera_alt,
                                    size: 20,
                                    color: Colors.white,
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  staff['name']?.toString() ?? 'Staff',
                  style: appFont.copyWith(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Staff Member',
                  style: appFont.copyWith(color: theme.hintColor),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: isUpdatingName ? null : _editStaffName,
                  icon: isUpdatingName
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.edit_outlined),
                  label: Text('Edit Name', style: appFont),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),

          Text(
            'Personal Information',
            style: appFont.copyWith(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 14),

          _profileInfo(
            icon: Icons.email_outlined,
            title: 'Email',
            value: staff['email']?.toString() ?? '',
          ),

          const SizedBox(height: 12),

          _profileInfo(
            icon: Icons.badge_outlined,
            title: 'Role',
            value: staff['role']?.toString() ?? 'Staff',
          ),
        ],
      ),
    );
  }
}
