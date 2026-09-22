
import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';

class ProfilePhotoService {
  static final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  static const String _photoField = 'profilePhoto';

  // ============================================================
  // GET PHOTO DATA
  // ============================================================

  static Future<String?> getPhotoPath(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return null;
    }

    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .get();

      if (!doc.exists) {
        return null;
      }

      final data = doc.data();

      if (data == null) {
        return null;
      }

      final photoData = data[_photoField];

      if (photoData == null ||
          photoData.toString().isEmpty) {
        return null;
      }

      return photoData.toString();
    } catch (e) {
      throw Exception(
        'Unable to load profile photo: $e',
      );
    }
  }

  // ============================================================
  // SAVE PHOTO
  // ============================================================

  static Future<String> savePhoto(
    String userId,
    XFile sourceFile,
  ) async {
    if (userId.isEmpty) {
      throw Exception('User ID is empty.');
    }

    // Read image bytes.
    final Uint8List bytes =
        await sourceFile.readAsBytes();

    if (bytes.isEmpty) {
      throw Exception('Photo is empty.');
    }

    // Determine image type.
    String extension =
        sourceFile.name.contains('.')
            ? sourceFile.name
                .substring(
                  sourceFile.name.lastIndexOf('.') + 1,
                )
                .toLowerCase()
            : 'jpg';

    String mimeType;

    switch (extension) {
      case 'png':
        mimeType = 'image/png';
        break;

      case 'webp':
        mimeType = 'image/webp';
        break;

      case 'gif':
        mimeType = 'image/gif';
        break;

      case 'jpg':
      case 'jpeg':
      default:
        mimeType = 'image/jpeg';
        extension = 'jpg';
        break;
    }

    // Convert image to Base64.
    final String base64Image =
        base64Encode(bytes);

    final String photoData =
        'data:$mimeType;base64,$base64Image';

    // Keep enough space in the Firestore user document.
    if (photoData.length > 700000) {
      throw Exception(
        'Photo is too large. Please choose a smaller photo.',
      );
    }

    // Save photo directly to Firestore.
    await _firestore
        .collection('users')
        .doc(userId)
        .set(
      {
        _photoField: photoData,
      },
      SetOptions(merge: true),
    );

    return photoData;
  }

  // ============================================================
  // REMOVE PHOTO
  // ============================================================

  static Future<void> removePhoto(
    String userId,
  ) async {
    if (userId.isEmpty) {
      return;
    }

    await _firestore
        .collection('users')
        .doc(userId)
        .update({
      _photoField: FieldValue.delete(),
    });
  }
}

