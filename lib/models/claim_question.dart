/// A multiple-choice ownership question attached to a *found* item report
/// (optional Claim Verification feature).
///
/// The four options are persisted in a single TEXT column separated by
/// [optionsSeparator]; [correctIndex] points into [options].
class ClaimQuestion {
  /// Separator used to pack the four options into one TEXT column.
  //static const String optionsSeparator = '\u001f'; // ASCII unit separator

  /// SQLite row id; null until inserted.
  final int? id;

  /// Foreign key to `reports.id`.
  final int reportId;
  final String question;
  final List<String> options;
  final int correctIndex;

  const ClaimQuestion({
    this.id,
    required this.reportId,
    required this.question,
    required this.options,
    required this.correctIndex,
  });

  Map<String, dynamic> toMap({bool includeId = false}) {
    return {
      if (includeId && id != null) 'id': id,
      'reportId': reportId,
      'question': question,
      'options': options,
      'correctIndex': correctIndex,
    };
  }

  factory ClaimQuestion.fromMap(Map<String, dynamic> map) {
    return ClaimQuestion(
      id: map['id'] as int?,
      reportId: map['reportId'] as int,
      question: map['question'] as String,

      // jsonb comes back as List<dynamic>
      options: List<String>.from(map['options']),

      correctIndex: map['correctIndex'] as int,
    );
  }

  /// The correct answer text.
  String get correctAnswer => options[correctIndex];
}
