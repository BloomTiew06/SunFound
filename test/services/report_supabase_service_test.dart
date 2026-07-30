import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunfound/models/claim_question.dart';
import 'package:sunfound/models/item_report.dart';
import 'package:sunfound/services/report_supabase_service.dart';

/// Exercises [ReportSupabaseService] against a faked Postgrest REST API: a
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

  ReportSupabaseService serviceWith(
    Future<http.Response> Function(http.Request request) handler,
  ) => ReportSupabaseService(
    client: SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient(handler),
    ),
  );

  Map<String, dynamic> reportRow({
    int id = 1,
    String title = 'AirPods Pro',
    Map<String, dynamic>? users,
  }) => {
    'id': id,
    'userId': 2,
    'title': title,
    'description': 'White AirPods in a charging case',
    'category': 'Electronics',
    'status': 'found',
    'lifecycle': 'active',
    'itemDate': DateTime(2026, 1, 1).toIso8601String(),
    'location': 'Library',
    'colour': 'White',
    'building': 'Library',
    'imagePath': null,
    'isResolved': false,
    'createdAt': DateTime(2026, 1, 1).toIso8601String(),
    'updatedAt': DateTime(2026, 1, 1).toIso8601String(),
    if (users != null) 'users': users,
  };

  group('fetchAll', () {
    test('orders by newest first and flattens the joined reporter', () async {
      late Uri capturedUrl;
      final service = serviceWith((request) async {
        capturedUrl = request.url;
        return jsonResponse([
          reportRow(
            users: {'fullName': 'Taylor Lim', 'email': 'taylor@sunway.edu.my'},
          ),
        ], 200, request);
      });

      final reports = await service.fetchAll();

      expect(capturedUrl.path, '/rest/v1/reports');
      expect(capturedUrl.queryParameters['order'], contains('createdAt.desc'));
      expect(reports, hasLength(1));
      expect(reports.single.reporterName, 'Taylor Lim');
      expect(reports.single.reporterEmail, 'taylor@sunway.edu.my');
    });

    test('leaves the reporter fields null when no user is joined', () async {
      final service = serviceWith(
        (request) async => jsonResponse([reportRow()], 200, request),
      );

      final reports = await service.fetchAll();
      expect(reports.single.reporterName, isNull);
      expect(reports.single.reporterEmail, isNull);
    });
  });

  test('insert sends the report payload and returns the created row', () async {
    late Map<String, dynamic> sentBody;
    final service = serviceWith((request) async {
      sentBody = jsonDecode(request.body) as Map<String, dynamic>;
      return jsonResponse(reportRow(id: 9, title: sentBody['title'] as String), 201, request);
    });

    final draft = ItemReport(
      userId: 2,
      title: 'Blue Water Bottle',
      description: 'Left at a study pod',
      category: 'Water Bottle',
      status: ReportStatus.found,
      itemDate: DateTime(2026, 1, 2),
      location: 'Library',
      createdAt: DateTime(2026, 1, 2),
      updatedAt: DateTime(2026, 1, 2),
    );

    final saved = await service.insert(draft);

    expect(sentBody['title'], 'Blue Water Bottle');
    expect(saved.id, 9);
    expect(saved.title, 'Blue Water Bottle');
  });

  test('update sends the report id as a filter', () async {
    late Uri capturedUrl;
    late String capturedMethod;
    final service = serviceWith((request) async {
      capturedUrl = request.url;
      capturedMethod = request.method;
      return http.Response('', 204, request: request);
    });

    final report = ItemReport.fromMap(reportRow(id: 4));
    await service.update(report);

    expect(capturedMethod, 'PATCH');
    expect(capturedUrl.queryParameters['id'], 'eq.4');
  });

  group('delete', () {
    test('scopes deletion to both the report id and the owning user', () async {
      late Uri capturedUrl;
      final service = serviceWith((request) async {
        capturedUrl = request.url;
        return http.Response('', 204, request: request);
      });

      await service.delete(4, 2);

      expect(capturedUrl.queryParameters['id'], 'eq.4');
      expect(capturedUrl.queryParameters['userId'], 'eq.2');
    });

    test('adminDelete removes a report regardless of owner', () async {
      late Uri capturedUrl;
      final service = serviceWith((request) async {
        capturedUrl = request.url;
        return http.Response('', 204, request: request);
      });

      await service.adminDelete(7);

      expect(capturedUrl.queryParameters['id'], 'eq.7');
      expect(capturedUrl.queryParameters.containsKey('userId'), isFalse);
    });
  });

  group('claim questions', () {
    test('fetchQuestions maps the jsonb options array back to strings', () async {
      final service = serviceWith(
        (request) async => jsonResponse([
          {
            'id': 1,
            'reportId': 3,
            'question': "What colour is the bottle's cap?",
            'options': ['Red', 'Blue', 'Green', 'Black'],
            'correctIndex': 1,
          },
        ], 200, request),
      );

      final questions = await service.fetchQuestions(3);
      expect(questions.single.correctAnswer, 'Blue');
    });

    test('saveQuestions replaces the existing set for the report', () async {
      final methods = <String>[];
      final service = serviceWith((request) async {
        methods.add(request.method);
        return http.Response('', 204, request: request);
      });

      await service.saveQuestions(3, [
        const ClaimQuestion(
          reportId: 3,
          question: 'Colour?',
          options: ['Red', 'Blue', 'Green', 'Black'],
          correctIndex: 0,
        ),
      ]);

      expect(methods, ['DELETE', 'POST']);
    });

    test('saveQuestions with an empty list only deletes, no insert', () async {
      final methods = <String>[];
      final service = serviceWith((request) async {
        methods.add(request.method);
        return http.Response('', 204, request: request);
      });

      await service.saveQuestions(3, []);

      expect(methods, ['DELETE']);
    });
  });
}
