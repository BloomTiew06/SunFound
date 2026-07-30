import 'package:flutter_test/flutter_test.dart';
import 'package:sunfound/models/app_user.dart';

void main() {
  AppUser buildUser({UserRole role = UserRole.student}) => AppUser(
    fullName: 'Alex Tan',
    studentId: '21012345',
    email: 'alex@sunway.edu.my',
    passwordHash: 'deadbeef',
    role: role,
    createdAt: DateTime(2026, 1, 10, 8),
  );

  group('AppUser persistence mapping', () {
    test('survives a toMap/fromMap round trip', () {
      final user = buildUser(role: UserRole.admin);
      final copy = AppUser.fromMap(user.toMap());
      expect(copy.fullName, user.fullName);
      expect(copy.studentId, user.studentId);
      expect(copy.email, user.email);
      expect(copy.passwordHash, user.passwordHash);
      expect(copy.role, UserRole.admin);
      expect(copy.createdAt, user.createdAt);
    });

    test('stores the role as its lowercase dbValue string', () {
      expect(buildUser(role: UserRole.admin).toMap()['role'], 'admin');
      expect(buildUser(role: UserRole.student).toMap()['role'], 'student');
    });
  });

  group('UserRole.fromDb', () {
    test('recognises the admin value', () {
      expect(UserRole.fromDb('admin'), UserRole.admin);
    });

    test('defaults to student for null or unrecognised values', () {
      expect(UserRole.fromDb(null), UserRole.student);
      expect(UserRole.fromDb('superadmin'), UserRole.student);
    });
  });

  test('isAdmin is derived from the role', () {
    expect(buildUser(role: UserRole.admin).isAdmin, isTrue);
    expect(buildUser(role: UserRole.student).isAdmin, isFalse);
  });
}
