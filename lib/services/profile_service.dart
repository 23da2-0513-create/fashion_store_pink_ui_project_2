import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class ProfileService {
  ProfileService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseStorage? storage,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _storage = storage ?? FirebaseStorage.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseStorage _storage;

  Future<String> uploadProfileImage(XFile imageFile) async {
    final user = _currentUser();
    final bytes = await imageFile.readAsBytes();
    return uploadProfileImageBytes(
      bytes: bytes,
      uid: user.uid,
      fileName: imageFile.name,
      mimeType: imageFile.mimeType,
    );
  }

  Future<String> uploadProfileImageBytes({
    required Uint8List bytes,
    required String uid,
    required String fileName,
    String? mimeType,
  }) async {
    final user = _currentUser();
    if (user.uid != uid) {
      throw FirebaseException(
        plugin: 'firebase_storage',
        code: 'permission-denied',
        message: 'You can only upload your own profile image.',
      );
    }
    if (bytes.isEmpty) {
      throw Exception('Selected image is empty');
    }

    final ref = _profileImageRef(uid);
    final path = 'profile_images/$uid/profile.jpg';
    final contentType = _contentTypeFor(fileName, mimeType);

    debugPrint('Current uid: $uid');
    debugPrint('Uploading to Storage path: $path');

    final uploadTask = ref.putData(
      bytes,
      SettableMetadata(
        contentType: contentType,
        cacheControl: 'no-cache, max-age=0',
        customMetadata: {
          'uid': uid,
          'type': 'profile_image',
          'sourceName': fileName,
        },
      ),
    );

    final snapshot = await uploadTask;
    debugPrint('Profile image upload completed with state: ${snapshot.state}');

    final downloadUrl = await ref.getDownloadURL();
    debugPrint('Download URL: $downloadUrl');

    final userDocument = _userDocument(uid);
    final userSnapshot = await userDocument.get();
    final data = <String, Object?>{
      'uid': uid,
      'email': user.email ?? '',
      'profileImageUrl': downloadUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    };

    if (!userSnapshot.exists) {
      data.addAll({
        'name': user.displayName ?? '',
        'phone': '',
        'address': '',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    await userDocument.set(data, SetOptions(merge: true));

    debugPrint('Firestore profileImageUrl updated successfully');
    return downloadUrl;
  }

  Future<void> removeProfileImage() async {
    final user = _currentUser();
    try {
      await _profileImageRef(user.uid).delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') rethrow;
    }
    await _userDocument(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'profileImageUrl': '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  User _currentUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('Please login first');
    }
    return user;
  }

  Reference _profileImageRef(String uid) {
    return _storage.ref().child('profile_images').child(uid).child('profile.jpg');
  }

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) {
    return _firestore.collection('users').doc(uid);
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
