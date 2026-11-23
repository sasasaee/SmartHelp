// -------------------------------------------------------
// Backend Model: Help Request
// -------------------------------------------------------

class HelpRequestModel {
  final String id;
  final String seniorId;
  final String seniorName;
  final String? seniorPhone;
  final String? address;
  final String category; // Groceries, Medicine, Errands, Other
  final String urgency; // Low, Medium, High, Immediate
  final String description;
  final String status; // pending, accepted, completed, cancelled
  final String? volunteerId;
  final String? volunteerName;
  final DateTime createdAt;
  final DateTime? updatedAt;

  HelpRequestModel({
    required this.id,
    required this.seniorId,
    required this.seniorName,
    this.seniorPhone,
    this.address,
    required this.category,
    required this.urgency,
    required this.description,
    this.status = 'pending',
    this.volunteerId,
    this.volunteerName,
    required this.createdAt,
    this.updatedAt,
  });

  /// Map from Supabase 'help_requests' row or RPC return
  factory HelpRequestModel.fromMap(Map<String, dynamic> map) {
    return HelpRequestModel(
      id: map['id']?.toString() ?? '',
      seniorId: map['senior_id']?.toString() ?? '',
      seniorName: map['senior_name']?.toString() ?? 'Senior Citizen',
      seniorPhone: map['senior_phone']?.toString(),
      address: map['address']?.toString(),
      category: map['category']?.toString() ?? 'Other',
      urgency: map['urgency']?.toString() ?? 'Medium',
      description: map['description']?.toString() ?? '',
      status: map['status']?.toString() ?? 'pending',
      volunteerId: map['volunteer_id']?.toString(),
      volunteerName: map['volunteer_name']?.toString(),
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString())
          : null,
    );
  }

  /// Convert to map for Supabase 'help_requests' operations
  Map<String, dynamic> toMap() {
    return {
      if (id.isNotEmpty) 'id': id,
      'senior_id': seniorId,
      'senior_name': seniorName,
      'senior_phone': seniorPhone,
      'address': address,
      'category': category,
      'urgency': urgency,
      'description': description,
      'status': status,
      'volunteer_id': volunteerId,
      'volunteer_name': volunteerName,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }

  HelpRequestModel copyWith({
    String? id,
    String? seniorId,
    String? seniorName,
    String? seniorPhone,
    String? address,
    String? category,
    String? urgency,
    String? description,
    String? status,
    String? volunteerId,
    String? volunteerName,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return HelpRequestModel(
      id: id ?? this.id,
      seniorId: seniorId ?? this.seniorId,
      seniorName: seniorName ?? this.seniorName,
      seniorPhone: seniorPhone ?? this.seniorPhone,
      address: address ?? this.address,
      category: category ?? this.category,
      urgency: urgency ?? this.urgency,
      description: description ?? this.description,
      status: status ?? this.status,
      volunteerId: volunteerId ?? this.volunteerId,
      volunteerName: volunteerName ?? this.volunteerName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
