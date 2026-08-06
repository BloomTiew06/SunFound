import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/app_user.dart';

/// Result of a registration attempt.
enum RegisterResult { success, emailTaken, failure }

/// SHA-256 hash of a password. Shared with the database seeder so seeded
/// demo accounts are stored the same way as registered ones (NFR-04).
String hashPassword(String password) =>
    sha256.convert(utf8.encode(password)).toString();

/// Handles credential verification and account creation.
///
/// Passwords are hashed with SHA-256 before touching the database;
/// plain text is never stored (NFR-04).
class AuthService {
  final SupabaseClient supabase;

  AuthService({SupabaseClient? client})
    : supabase = client ?? Supabase.instance.client;

  String _hash(String password) => hashPassword(password);

  /// Verifies [email] + [password]; returns the user on success, else null.
  Future<AppUser?> login(String email, String password) async {
    final row = await supabase
        .from('users')
        .select()
        .eq('email', email.trim().toLowerCase())
        .eq('passwordHash', _hash(password))
        .maybeSingle();
    if (row == null) return null;

    return AppUser.fromMap(row);
  }

  /// Creates a new account. E-mail addresses are unique; a duplicate
  /// registration is reported as [RegisterResult.emailTaken].
  Future<RegisterResult> register({
    required String fullName,
    required String studentId,
    required String email,
    required String passwordHash,
  }) async {
    final user = AppUser(
      fullName: fullName.trim(),
      studentId: studentId.trim(),
      email: email.trim().toLowerCase(),
      passwordHash: passwordHash,
      createdAt: DateTime.now(),
    );

    try {
      await supabase
          .from('users')
          .insert(user.toMap())
          .select()
          .timeout(const Duration(seconds: 10));

      return RegisterResult.success;
    } on TimeoutException {
      return RegisterResult.failure;
    } on PostgrestException catch (e) {
      if (e.code == '23505') {
        return RegisterResult.emailTaken;
      }
      return RegisterResult.failure;
    } catch (_) {
      return RegisterResult.failure;
    }
  }

  /// Loads a user row by id, or null when it does not exist.
  Future<AppUser?> getUserById(int id) async {
    final row = await supabase
        .from('users')
        .select()
        .eq('id', id)
        .maybeSingle();

    if (row == null) return null;

    return AppUser.fromMap(row);
  }
}
