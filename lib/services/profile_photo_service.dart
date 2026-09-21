import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfilePhotoService {
  static const String _keyPrefix = 'profile_photo_';

  // ============================================================
  // GET PHOTO PATH
  // ============================================================

  static Future<String?> getPhotoPath(
    String userId,
  ) async {
    final prefs =
        await SharedPreferences.getInstance();

    final path =
        prefs.getString(
      '$_keyPrefix$userId',
    );

    if (path == null || path.isEmpty) {
      return null;
    }

    final file = File(path);

    if (!await file.exists()) {
      await prefs.remove(
        '$_keyPrefix$userId',
      );

      return null;
    }

    return path;
  }

  // ============================================================
  // SAVE PHOTO
  // ============================================================

  static Future<String> savePhoto(
  String userId,
  File sourceFile,
) async {
  final directory =
      await getApplicationDocumentsDirectory();

  final profileDirectory = Directory(
    '${directory.path}/profile_photos',
  );

  if (!await profileDirectory.exists()) {
    await profileDirectory.create(
      recursive: true,
    );
  }

  // Delete the old photo first
  final prefs =
      await SharedPreferences.getInstance();

  final oldPath = prefs.getString(
    '$_keyPrefix$userId',
  );

  if (oldPath != null && oldPath.isNotEmpty) {
    final oldFile = File(oldPath);

    if (await oldFile.exists()) {
      await oldFile.delete();
    }
  }

  // Create a unique filename for the new photo
  final extension =
      sourceFile.path.contains('.')
          ? sourceFile.path.substring(
              sourceFile.path.lastIndexOf('.'),
            )
          : '.jpg';

  final timestamp =
      DateTime.now().millisecondsSinceEpoch;

  final newPath =
      '${profileDirectory.path}/${userId}_$timestamp$extension';

  final destination = File(newPath);

  await sourceFile.copy(
    destination.path,
  );

  await prefs.setString(
    '$_keyPrefix$userId',
    destination.path,
  );

  return destination.path;
}

  // ============================================================
  // REMOVE PHOTO
  // ============================================================

  static Future<void> removePhoto(
    String userId,
  ) async {
    final prefs =
        await SharedPreferences.getInstance();

    final path =
        prefs.getString(
      '$_keyPrefix$userId',
    );

    if (path != null &&
        path.isNotEmpty) {
      final file = File(path);

      if (await file.exists()) {
        await file.delete();
      }
    }

    await prefs.remove(
      '$_keyPrefix$userId',
    );
  }
}