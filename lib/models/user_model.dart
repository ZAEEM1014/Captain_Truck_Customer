import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String phone;
  final String address;
  final String cnic;
  final String role; // 'customer' or 'user'
  final String status; // 'active', 'inactive', 'suspended'
  final DateTime createdAt;
  final DateTime? updatedAt;
  final String? profileImageBase64;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
    required this.cnic,
    this.role = 'customer',
    this.status = 'active',
    required this.createdAt,
    this.updatedAt,
    this.profileImageBase64,
  });

  // Convert from Firestore document
  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return UserModel(
      uid: doc.id,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      address: data['address'] ?? '',
      cnic: data['cnic'] ?? '',
      role: data['role'] ?? 'customer',
      status: data['status'] ?? 'active',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      profileImageBase64: data['profileImage'],
    );
  }

  // Convert from Map (for real-time updates)
  factory UserModel.fromMap(Map<String, dynamic> data, String uid) {
    return UserModel(
      uid: uid,
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      phone: data['phone'] ?? '',
      address: data['address'] ?? '',
      cnic: data['cnic'] ?? '',
      role: data['role'] ?? 'customer',
      status: data['status'] ?? 'active',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate(),
      profileImageBase64: data['profileImage'],
    );
  }

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'address': address,
      'cnic': cnic,
      'role': role,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
      'profileImage': profileImageBase64,
    };
  }

  // Create copy with updated fields
  UserModel copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
    String? cnic,
    String? role,
    String? status,
    DateTime? updatedAt,
    String? profileImageBase64,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      cnic: cnic ?? this.cnic,
      role: role ?? this.role,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      profileImageBase64: profileImageBase64 ?? this.profileImageBase64,
    );
  }

  @override
  String toString() {
    return 'UserModel(uid: $uid, name: $name, email: $email, role: $role, status: $status)';
  }
}
