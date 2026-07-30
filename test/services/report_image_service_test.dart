import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunfound/services/report_image_service.dart';

/// Exercises [ReportImageService] against a faked Postgrest REST API: a
/// [MockClient] stands in for the network, so these tests verify the real
/// query-building and response-parsing logic without touching Supabase.
///
/// Covers the multi-image gallery: extra photos are stored in order, the
/// cover photo leads the gallery, and the five-image cap (one cover plus
/// four extras) is enforced.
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

  ReportImageService serviceWith(
    Future<http.Response> Function(http.Request request) handler,
  ) => ReportImageService(
    client: SupabaseClient(
      'https://example.supabase.co',
      'test-key',
      httpClient: MockClient(handler),
    ),
  );

  group('replaceAll', () {
    test('caps the extras at four (five photos in total with the cover)', () async {
      List<dynamic>? insertedRows;
      final service = serviceWith((request) async {
        if (request.method == 'POST') {
          insertedRows = jsonDecode(request.body) as List<dynamic>;
        }
        return http.Response('', 204, request: request);
      });

      await service.replaceAll(1, [
        'a.png',
        'b.png',
        'c.png',
        'd.png',
        'e.png',
        'f.png',
      ]);

      expect(insertedRows, hasLength(ReportImageService.maxExtraImages));
      expect(
        insertedRows!.map((row) => row['path']),
        ['a.png', 'b.png', 'c.png', 'd.png'],
      );
    });

    test('deletes the existing set before inserting the new one', () async {
      final methods = <String>[];
      final service = serviceWith((request) async {
        methods.add(request.method);
        return http.Response('', 204, request: request);
      });

      await service.replaceAll(1, ['b.png', 'c.png']);

      expect(methods, ['DELETE', 'POST']);
    });

    test('an empty list only deletes, no insert', () async {
      final methods = <String>[];
      final service = serviceWith((request) async {
        methods.add(request.method);
        return http.Response('', 204, request: request);
      });

      await service.replaceAll(1, []);

      expect(methods, ['DELETE']);
    });

    test('stores each path at its list index as the display position', () async {
      List<dynamic>? insertedRows;
      final service = serviceWith((request) async {
        if (request.method == 'POST') {
          insertedRows = jsonDecode(request.body) as List<dynamic>;
        }
        return http.Response('', 204, request: request);
      });

      await service.replaceAll(1, ['b.png', 'c.png']);

      expect(insertedRows!.map((row) => row['position']), [0, 1]);
    });
  });

  test('pathsFor returns extra images in position order', () async {
    final service = serviceWith(
      (request) async => jsonResponse([
        {'path': 'b.png'},
        {'path': 'c.png'},
      ], 200, request),
    );

    expect(await service.pathsFor(1), ['b.png', 'c.png']);
  });

  group('galleryFor', () {
    test('puts the cover photo first, ahead of the extras', () async {
      final service = serviceWith(
        (request) async => jsonResponse([
          {'path': 'b.png'},
          {'path': 'c.png'},
        ], 200, request),
      );

      final gallery = await service.galleryFor(1, 'cover.png');
      expect(gallery, ['cover.png', 'b.png', 'c.png']);
    });

    test('is just the extras when there is no cover photo', () async {
      final service = serviceWith(
        (request) async => jsonResponse([
          {'path': 'b.png'},
        ], 200, request),
      );

      final gallery = await service.galleryFor(1, null);
      expect(gallery, ['b.png']);
    });
  });
}
