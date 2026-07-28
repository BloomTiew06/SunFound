/// The account type of a SunFound user.
enum UserRole {
  student('student'),
  admin('admin');

  const UserRole(this.dbValue);

  /// Value stored in the `users.role` column.
  final String dbValue;

  static UserRole fromDb(String? value) =>
      value == admin.dbValue ? admin : student;
}

/// A registered SunFound user (a Sunway University student or admin).
///
/// Instances are immutable; database interchange is done through
/// [toMap] / [AppUser.fromMap], mirroring the `users` table schema.
class AppUser {
  /// SQLite row id; null until the row has been inserted.
  final int? id;
  final String fullName;
  final String studentId;
  final String email;

  /// SHA-256 hash of the password. Plain text is never stored.
  final String passwordHash;
  final UserRole role;
  final DateTime createdAt;

  const AppUser({
    this.id,
    required this.fullName,
    required this.studentId,
    required this.email,
    required this.passwordHash,
    this.role = UserRole.student,
    required this.createdAt,
  });

  bool get isAdmin => role == UserRole.admin;

Map<String, dynamic> toMap({bool includeId = false}) => {
  if (includeId) 'id': id,
  'fullName': fullName,
  'studentId': studentId,
  'email': email,
  'passwordHash': passwordHash,
  'role': role.dbValue,
  'createdAt': createdAt.toIso8601String(),
};

  factory AppUser.fromMap(Map<String, dynamic> map) => AppUser(
    id: map['id'] as int?,
    fullName: map['fullName'] as String,
    studentId: map['studentId'] as String,
    email: map['email'] as String,
    passwordHash: map['passwordHash'] as String,
    role: UserRole.fromDb(map['role'] as String?),
    createdAt: DateTime.parse(map['createdAt'] as String),
  );
}
