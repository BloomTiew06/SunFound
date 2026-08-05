import 'dart:convert';

/// A single claim attempt submitted by a claimant for a found-item report.
///
/// Mirrors the `claims` table:
///   id, reportId, claimantId, answers (JSON text), status, note, createdAt.
class Claim {
  final int? id;
  final int reportId;
  final int claimantId;

  /// Submitted answers stored as a JSON-encoded list of strings, e.g.
  /// `["Blue","Cafeteria","Large"]`.
  final List<String> answers;

  /// `'passed'` or `'failed'` (set by the client; the server stores whatever
  /// string we write).
  final String status;

  final String? note;
  final DateTime createdAt;

  /// Display name of the claimant — populated by a JOIN when fetching for the
  /// report owner.  Not a database column; null when not available.
  final String? claimantName;

  const Claim({
    this.id,
    required this.reportId,
    required this.claimantId,
    required this.answers,
    required this.status,
    this.note,
    required this.createdAt,
    this.claimantName,
  });

  bool get passed => status == 'passed';

  Map<String, dynamic> toInsertMap() => {
    'reportId': reportId,
    'claimantId': claimantId,
    'answers': jsonEncode(answers),
    'status': status,
    if (note != null) 'note': note,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Claim.fromMap(Map<String, dynamic> map) {
    // answers is stored as a JSON string in the DB.
    final rawAnswers = map['answers'];
    final List<String> answers;
    if (rawAnswers is String) {
      final decoded = jsonDecode(rawAnswers);
      answers = List<String>.from(decoded as List);
    } else {
      answers = List<String>.from(rawAnswers as List);
    }

    // Optional joined user data.
    String? claimantName;
    final userMap = map['users'];
    if (userMap is Map) {
      claimantName = userMap['fullName'] as String?;
    }

    return Claim(
      id: map['id'] as int?,
      reportId: map['reportId'] as int,
      claimantId: map['claimantId'] as int,
      answers: answers,
      status: map['status'] as String,
      note: map['note'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
      claimantName: claimantName,
    );
  }
}
