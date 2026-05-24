import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadProfileImage({
    required XFile imageFile,
    required String uid,
  }) async {
    final bytes = await imageFile.readAsBytes();
    if (bytes.isEmpty) {
      throw Exception('Selected image is empty');
    }

    final user = _auth.currentUser;
    if (user == null || user.uid != uid) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'permission-denied',
        message: 'You can only upload your own profile image.',
      );
    }

    final path = 'profile_images/$uid/profile.jpg';
    final ref =
        _storage.ref().child('profile_images').child(uid).child('profile.jpg');

    debugPrint('Uploading profile image to Storage path: $path');
    final snapshot = await ref.putData(
      bytes,
      SettableMetadata(
        contentType: _contentTypeFor(imageFile.name, imageFile.mimeType),
        customMetadata: {
          'uid': uid,
          'type': 'profile_image',
        },
      ),
    );

    debugPrint('Profile image upload completed with state: ${snapshot.state}');
    final url = await ref.getDownloadURL();
    debugPrint('Profile image download URL saved: $url');
    return url;
  }

  String _contentTypeFor(String fileName, String? mimeType) {
    if (mimeType != null && mimeType.trim().isNotEmpty) {
      return mimeType;
    }

    final extension = fileName.split('.').last.toLowerCase();
    if (extension == 'png') return 'image/png';
    if (extension == 'webp') return 'image/webp';
    return 'image/jpeg';
  }
}
