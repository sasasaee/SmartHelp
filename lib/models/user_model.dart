// -------------------------------------------------------
// User Model
// -------------------------------------------------------

enum UserRole { senior, volunteer }

class UserModel {
  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? phone;
  final String? address;
  final DateTime createdAt;

  UserModel({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.phone,
    this.address,
    required this.createdAt,
  });

  /// Create from Supabase 'profiles' row or auth metadata
  factory UserModel.fromMap(Map<String, dynamic> map) {
    final roleString = map['role']?.toString().toLowerCase();
    return UserModel(
      id: map['id']?.toString() ?? '',
      email: map['email']?.toString() ?? '',
      fullName: map['full_name']?.toString() ?? '',
      role: roleString == 'volunteer' ? UserRole.volunteer : UserRole.senior,
      phone: map['phone']?.toString(),
      address: map['address']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// Convert to map for Supabase 'profiles' table insert/upsert
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'full_name': fullName,
      'role': role == UserRole.volunteer ? 'volunteer' : 'senior',
      'phone': phone,
      'address': address,
      'created_at': createdAt.toIso8601String(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? fullName,
    UserRole? role,
    String? phone,
    String? address,
    DateTime? createdAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
