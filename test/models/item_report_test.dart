import 'package:flutter_test/flutter_test.dart';
import 'package:sunfound/models/claim_question.dart';
import 'package:sunfound/models/item_report.dart';

void main() {
  ItemReport buildReport({
    String title = 'Blue Kaco water bottle',
    String description = 'Left at Library Level 2 study pod',
    String category = 'Accessories',
    ReportStatus status = ReportStatus.lost,
    String location = 'Library Level 2',
  }) => ItemReport(
    userId: 1,
    title: title,
    description: description,
    category: category,
    status: status,
    itemDate: DateTime(2026, 7, 20),
    location: location,
    createdAt: DateTime(2026, 7, 21, 9, 30),
    updatedAt: DateTime(2026, 7, 21, 9, 30),
  );

  group('ItemReport persistence mapping', () {
    test('survives a toMap/fromMap round trip', () {
      final report = buildReport();
      final copy = ItemReport.fromMap(report.toMap());
      expect(copy.title, report.title);
      expect(copy.description, report.description);
      expect(copy.category, report.category);
      expect(copy.status, ReportStatus.lost);
      expect(copy.itemDate, report.itemDate);
      expect(copy.location, report.location);
      expect(copy.imagePath, isNull);
      expect(copy.isResolved, isFalse);
      expect(copy.createdAt, report.createdAt);
    });

    test('stores status and isResolved in SQLite-compatible types', () {
      final map = buildReport(status: ReportStatus.found).toMap();
      expect(map['status'], 'found');
      expect(map['isResolved'], 0);
      expect(map['itemDate'], isA<String>()); // ISO-8601 TEXT
    });

    test('copyWith(clearImage: true) removes the image path', () {
      final withImage = buildReport().copyWith(
        imagePath: '/data/item_images/photo.jpg',
      );
      expect(withImage.imagePath, isNotNull);
      expect(withImage.copyWith(clearImage: true).imagePath, isNull);
    });
  });

  group('Feed filtering (FR-06, FR-07)', () {
    test('matches by keyword across title, description and location', () {
      final report = buildReport();
      expect(report.matches('kaco', null), isTrue); // title, case-insensitive
      expect(report.matches('study pod', null), isTrue); // description
      expect(report.matches('library', null), isTrue); // location
      expect(report.matches('calculator', null), isFalse);
    });

    test('matches by category filter combined with keyword', () {
      final report = buildReport();
      expect(report.matches('', 'Accessories'), isTrue);
      expect(report.matches('', 'Electronics'), isFalse);
      expect(report.matches('kaco', 'Accessories'), isTrue);
      expect(report.matches('kaco', 'Electronics'), isFalse);
    });
  });

  group('ClaimQuestion mapping (FR-17)', () {
    test('packs and unpacks four options through one TEXT column', () {
      const question = ClaimQuestion(
        reportId: 7,
        question: "What colour is the wallet's strap?",
        options: ['Red', 'Blue', 'Green', 'Black'],
        correctIndex: 2,
      );
      final copy = ClaimQuestion.fromMap(question.toMap());
      expect(copy.options, ['Red', 'Blue', 'Green', 'Black']);
      expect(copy.correctAnswer, 'Green');
    });
  });
}
