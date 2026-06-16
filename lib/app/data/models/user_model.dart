class UserModel {
  final String id;
  final String tenantId;
  final String email;
  final String name;
  final String? mobile;
  final String? place;
  final String role;
  final String? orgRole;
  final double? defaultHourlyRate;
  final bool isActive;
  final String createdAt;
  final String updatedAt;

  UserModel({
    required this.id,
    required this.tenantId,
    required this.email,
    required this.name,
    this.mobile,
    this.place,
    required this.role,
    this.orgRole,
    this.defaultHourlyRate,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? '',
      tenantId: json['tenantId'] ?? '',
      email: json['email'] ?? '',
      name: json['name'] ?? '',
      mobile: json['mobile'],
      place: json['place'],
      role: json['role'] ?? '',
      orgRole: json['orgRole'],
      defaultHourlyRate: json['defaultHourlyRate'] != null
          ? double.tryParse(json['defaultHourlyRate'].toString())
          : null,
      isActive: json['isActive'] ?? true,
      createdAt: json['createdAt'] ?? '',
      updatedAt: json['updatedAt'] ?? '',
    );
  }

  String get initials {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.isNotEmpty ? name[0].toUpperCase() : '?';
  }
}
