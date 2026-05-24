import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../data/models/user_model.dart';

class UserService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<UserModel> getCurrentUserProfile() async {
    final user = _currentUser();
    final docRef = _userDocument(user.uid);
    final snapshot = await docRef.get();
    if (!snapshot.exists) {
      await _createUserDocument(user);
      final createdSnapshot = await docRef.get();
      return UserModel.fromFirestore(createdSnapshot);
    }
    return UserModel.fromFirestore(snapshot);
  }

  Stream<UserModel> streamCurrentUserProfile() {
    final user = _currentUser();
    return _userDocument(user.uid).snapshots().map((snapshot) {
      if (snapshot.exists) {
        return UserModel.fromFirestore(snapshot);
      }
      return UserModel(
        uid: user.uid,
        name: user.displayName ?? '',
        email: user.email ?? '',
        phone: '',
        address: '',
        profileImageUrl: '',
      );
    });
  }

  Future<void> updateUserProfile({
    required String name,
    required String phone,
    required String address,
  }) async {
    final user = _currentUser();
    await _userDocument(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'name': name.trim(),
      'phone': phone.trim(),
      'address': address.trim(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> updateProfileImageUrl(String imageUrl) async {
    final user = _currentUser();
    debugPrint('Updating users/${user.uid}.profileImageUrl');
    await _userDocument(user.uid).set({
      'uid': user.uid,
      'email': user.email ?? '',
      'profileImageUrl': imageUrl,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _createUserDocument(User user) async {
    await _userDocument(user.uid).set({
      'uid': user.uid,
      'name': user.displayName ?? '',
      'email': user.email ?? '',
      'phone': '',
      'address': '',
      'profileImageUrl': '',
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  User _currentUser() {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('No signed in user.');
    }
    return user;
  }

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) {
    return _firestore.collection('users').doc(uid);
  }
}
