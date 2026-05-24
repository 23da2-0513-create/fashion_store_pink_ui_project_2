import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  const UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.profileImageUrl,
    this.createdAt,
    this.updatedAt,
  });

  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String profileImageUrl;
  final Timestamp? createdAt;
  final Timestamp? updatedAt;

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data() ?? const <String, dynamic>{};
    return UserModel(
      uid: _stringValue(data['uid'], fallback: document.id),
      name: _stringValue(data['name']),
      email: _stringValue(data['email']),
      phone: _stringValue(data['phone']),
      address: _stringValue(data['address']),
      profileImageUrl: _stringValue(
        data['profileImageUrl'],
        fallback: _stringValue(data['profileUrl']),
      ),
      createdAt: _timestampValue(data['createdAt']),
      updatedAt: _timestampValue(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'profileImageUrl': profileImageUrl,
      'createdAt': createdAt,
      'updatedAt': updatedAt,
    };
  }

  static String _stringValue(Object? value, {String fallback = ''}) {
    if (value == null) return fallback;
    final parsed = value.toString();
    return parsed.isEmpty ? fallback : parsed;
  }

  static Timestamp? _timestampValue(Object? value) {
    if (value is Timestamp) return value;
    return null;
  }
}
