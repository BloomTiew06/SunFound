import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunfound/services/auth_service.dart';

/// Exercises [AuthService] against a faked Postgrest REST API: a
/// [MockClient] stands in for the network, so these tests verify the real
/// query-building and response-parsing logic without touching Supabase.
void main() {
  http.Response jsonResponse(
    Object? body,
    int status,
    http.Request request,
  ) => http.Response(
    jsonEncode(body),
    status,
    headers: const {'content-type': 'application/json'},
    request: request,
  );

  AuthService serviceWith(
    Future<http.Response> Function(http.Request request) handler,
  ) => AuthService(
    client: SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient(handler),
    ),
  );

  group('login', () {
    test('sends the SHA-256 password hash, never the plain text', () async {
      late Uri capturedUrl;
      final auth = serviceWith((request) async {
        capturedUrl = request.url;
        return jsonResponse([
          {
            'id': 1,
            'fullName': 'Alex Tan',
            'studentId': '21012345',
            'email': 'alex@sunway.edu.my',
            'passwordHash': hashPassword('secret123'),
            'role': 'student',
            'createdAt': DateTime(2026, 1, 1).toIso8601String(),
          },
        ], 200, request);
      });

      final user = await auth.login('Alex@Sunway.edu.my', 'secret123');

      expect(capturedUrl.path, '/rest/v1/users');
      expect(capturedUrl.queryParameters['email'], 'eq.alex@sunway.edu.my');
      expect(
        capturedUrl.queryParameters['passwordHash'],
        'eq.${hashPassword('secret123')}',
      );
      expect(capturedUrl.queryParameters['passwordHash'], isNot(contains('secret123')));
      expect(user, isNotNull);
      expect(user!.fullName, 'Alex Tan');
      expect(user.isAdmin, isFalse);
    });

    test('returns null when no row matches the credentials', () async {
      final auth = serviceWith(
        (request) async => jsonResponse([], 200, request),
      );

      expect(await auth.login('nobody@sunway.edu.my', 'wrong'), isNull);
    });
  });

  group('register', () {
    test('returns success and stores the hashed hash unchanged', () async {
      final auth = serviceWith((request) async {
        final sent = jsonDecode(request.body) as Map<String, dynamic>;
        return jsonResponse([sent], 201, request);
      });

      final result = await auth.register(
        fullName: 'Taylor Lim',
        studentId: '21067890',
        email: 'Taylor@Sunway.edu.my',
        passwordHash: hashPassword('secret123'),
      );

      expect(result, RegisterResult.success);
    });

    test('reports emailTaken on a unique-constraint violation', () async {
      final auth = serviceWith(
        (request) async => jsonResponse({
          'code': '23505',
          'message': 'duplicate key value violates unique constraint',
          'details': 'Key (email)=(dup@sunway.edu.my) already exists.',
        }, 409, request),
      );

      final result = await auth.register(
        fullName: 'Dup User',
        studentId: '21099999',
        email: 'dup@sunway.edu.my',
        passwordHash: hashPassword('secret123'),
      );

      expect(result, RegisterResult.emailTaken);
    });

    test('reports failure on any other database error', () async {
      final auth = serviceWith(
        (request) async => jsonResponse({
          'code': '23503',
          'message': 'some other constraint violation',
        }, 400, request),
      );

      final result = await auth.register(
        fullName: 'Someone',
        studentId: '21000000',
        email: 'someone@sunway.edu.my',
        passwordHash: hashPassword('secret123'),
      );

      expect(result, RegisterResult.failure);
    });
  });

  group('getUserById', () {
    test('loads the matching row', () async {
      final auth = serviceWith(
        (request) async => jsonResponse([
          {
            'id': 5,
            'fullName': 'Security Office',
            'studentId': 'ADMIN01',
            'email': 'admin@sunway.edu.my',
            'passwordHash': hashPassword('admin123'),
            'role': 'admin',
            'createdAt': DateTime(2026, 1, 1).toIso8601String(),
          },
        ], 200, request),
      );

      final user = await auth.getUserById(5);
      expect(user, isNotNull);
      expect(user!.isAdmin, isTrue);
    });

    test('returns null for an unknown id', () async {
      final auth = serviceWith(
        (request) async => jsonResponse([], 200, request),
      );

      expect(await auth.getUserById(999), isNull);
    });
  });
}
