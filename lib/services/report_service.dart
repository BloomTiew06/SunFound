import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim_question.dart';
import '../models/item_report.dart';

/// Supabase-backed data access for reports and claim questions.
class ReportService {
  const ReportService();

  SupabaseClient get _db => Supabase.instance.client;

  /// Fetches every report joined with the author's name and e-mail.
  Future<List<ItemReport>> fetchAll() async {
    final rows = await _db
        .from('reports')
        .select(
          'id, userId, title, description, category, status, lifecycle, '
          'itemDate, location, colour, building, imagePath, isResolved, '
          'createdAt, updatedAt, '
          'users!reports_userId_fkey(fullName, email)',
        )
        .order('createdAt', ascending: false);

    return rows.map((row) {
      final user = row['users'] as Map<String, dynamic>?;
      return ItemReport.fromSupabase({
        ...row,
        'reporterName': user?['fullName'] as String?,
        'reporterEmail': user?['email'] as String?,
      });
    }).toList();
  }

  /// Inserts a new report and returns it with its generated id.
  Future<ItemReport> insert(ItemReport draft) async {
    final data = {
      'userId': draft.userId,
      'title': draft.title,
      'description': draft.description,
      'category': draft.category,
      'status': draft.status.dbValue,
      'lifecycle': draft.lifecycle.dbValue,
      'itemDate': draft.itemDate.toIso8601String(),
      'location': draft.location,
      'colour': draft.colour,
      'building': draft.building,
      'imagePath': draft.imagePath,
      'isResolved': draft.isResolved,
      'createdAt': draft.createdAt.toIso8601String(),
      'updatedAt': draft.updatedAt.toIso8601String(),
    };
    final row =
        await _db.from('reports').insert(data).select().single();
    return ItemReport.fromSupabase(row);
  }

  /// Updates an existing report row.
  Future<void> update(ItemReport report) async {
    final data = {
      'title': report.title,
      'description': report.description,
      'category': report.category,
      'status': report.status.dbValue,
      'lifecycle': report.lifecycle.dbValue,
      'itemDate': report.itemDate.toIso8601String(),
      'location': report.location,
      'colour': report.colour,
      'building': report.building,
      'imagePath': report.imagePath,
      'isResolved': report.isResolved,
      'updatedAt': report.updatedAt.toIso8601String(),
    };
    await _db
        .from('reports')
        .update(data)
        .eq('id', report.id!)
        .eq('userId', report.userId);
  }

  /// Deletes a report owned by [userId].
  Future<void> delete(int reportId, int userId) async {
    await _db
        .from('reports')
        .delete()
        .eq('id', reportId)
        .eq('userId', userId);
  }

  /// Deletes any report (admin action, no ownership check).
  Future<void> adminDelete(int reportId) async {
    await _db.from('reports').delete().eq('id', reportId);
  }

  /// Replaces all claim questions for [reportId].
  Future<void> saveQuestions(
    int reportId,
    List<ClaimQuestion> questions,
  ) async {
    await _db
        .from('claim_questions')
        .delete()
        .eq('reportId', reportId);
    if (questions.isEmpty) return;
    final rows = [
      for (final q in questions)
        {
          'reportId': reportId,
          'question': q.question,
          'options': q.options.join(ClaimQuestion.optionsSeparator),
          'correctIndex': q.correctIndex,
        },
    ];
    await _db.from('claim_questions').insert(rows);
  }

  /// Fetches the claim questions for [reportId].
  Future<List<ClaimQuestion>> fetchQuestions(int reportId) async {
    final rows = await _db
        .from('claim_questions')
        .select()
        .eq('reportId', reportId);
    return rows.map((row) {
      return ClaimQuestion(
        id: row['id'] as int?,
        reportId: row['reportId'] as int,
        question: row['question'] as String,
        options: (row['options'] as String).split(ClaimQuestion.optionsSeparator),
        correctIndex: row['correctIndex'] as int,
      );
    }).toList();
  }
}
