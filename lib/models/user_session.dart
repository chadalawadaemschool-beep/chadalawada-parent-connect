enum UserRole { parent, teacher, admin }

extension UserRoleX on UserRole {
  String get wireValue => name;

  String get displayLabel {
    switch (this) {
      case UserRole.parent:
        return 'Parent';
      case UserRole.teacher:
        return 'Teacher';
      case UserRole.admin:
        return 'Admin';
    }
  }

  bool get canAccessAdmissions => this == UserRole.teacher || this == UserRole.admin;
  bool get canEditAdmissions => this == UserRole.teacher || this == UserRole.admin;
  bool get isAdmin => this == UserRole.admin;

  static UserRole fromString(String? value) {
    switch ((value ?? '').toLowerCase()) {
      case 'teacher':
        return UserRole.teacher;
      case 'admin':
        return UserRole.admin;
      default:
        return UserRole.parent;
    }
  }
}

/// Authenticated user session stored securely on device.
class UserSession {
  const UserSession({
    required this.uid,
    required this.phoneNumber,
    required this.role,
    required this.isDemoMode,
    this.displayName,
    this.teacherId,
    required this.signedInAt,
  });

  final String uid;
  final String phoneNumber;
  final UserRole role;
  final bool isDemoMode;
  final String? displayName;
  final String? teacherId;
  final DateTime signedInAt;

  String get formattedPhone => phoneNumber;

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'phoneNumber': phoneNumber,
        'role': role.wireValue,
        'isDemoMode': isDemoMode,
        'displayName': displayName,
        'teacherId': teacherId,
        'signedInAt': signedInAt.toIso8601String(),
      };

  factory UserSession.fromJson(Map<String, dynamic> json) => UserSession(
        uid: json['uid'] as String? ?? '',
        phoneNumber: json['phoneNumber'] as String? ?? '',
        role: UserRoleX.fromString(json['role'] as String?),
        isDemoMode: json['isDemoMode'] as bool? ?? false,
        displayName: json['displayName'] as String?,
        teacherId: json['teacherId'] as String?,
        signedInAt: DateTime.tryParse(json['signedInAt'] as String? ?? '') ??
            DateTime.now(),
      );
}
