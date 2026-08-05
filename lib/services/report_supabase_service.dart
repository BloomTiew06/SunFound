import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/claim.dart';
import '../models/item_report.dart';
import '../models/claim_question.dart';

class ReportSupabaseService {
  final SupabaseClient supabase;

  ReportSupabaseService({SupabaseClient? client})
    : supabase = client ?? Supabase.instance.client;

  Future<List<ItemReport>> fetchAll() async {
    final data = await supabase
        .from('reports')
        .select('''
        *,
        users!userId(
          fullName,
          email
        )
      ''')
        .order('createdAt', ascending: false);

    return (data as List).map((e) {
      final user = e['users'];

      final map = Map<String, dynamic>.from(e);

      if (user != null) {
        map['reporterName'] = user['fullName'];
        map['reporterEmail'] = user['email'];
      }

      return ItemReport.fromMap(map);
    }).toList();
  }

  Future<ItemReport> insert(ItemReport report) async {
    final data = await supabase
        .from('reports')
        .insert(report.toSupabase())
        .select()
        .single();

    return ItemReport.fromMap(data);
  }

  Future<void> update(ItemReport report) async {
    await supabase
        .from('reports')
        .update(report.toSupabase())
        .eq('id', report.id!);
  }

  Future<void> delete(int reportId, int userId) async {
    await supabase
        .from('reports')
        .delete()
        .eq('id', reportId)
        .eq('userId', userId);
  }

  Future<void> adminDelete(int reportId) async {
    await supabase.from('reports').delete().eq('id', reportId);
  }

  Future<List<ClaimQuestion>> fetchQuestions(int reportId) async {
    final data = await supabase
        .from('claim_questions')
        .select()
        .eq('reportId', reportId);

    return (data as List).map((e) => ClaimQuestion.fromMap(e)).toList();
  }

  Future<void> saveQuestions(
    int reportId,
    List<ClaimQuestion> questions,
  ) async {
    await supabase.from('claim_questions').delete().eq('reportId', reportId);

    if (questions.isEmpty) return;

    final rows = [
      for (final q in questions)
        {
          'reportId': reportId,
          'question': q.question,
          'options': q.options,
          'correctIndex': q.correctIndex,
        },
    ];

    await supabase.from('claim_questions').insert(rows);
  }

  /// Inserts a new claim attempt into the `claims` table.
  Future<void> submitClaim(Claim claim) async {
    await supabase.from('claims').insert(claim.toInsertMap());
  }

  /// Fetches all claims for [reportId], joining the claimant's name.
  Future<List<Claim>> fetchClaims(int reportId) async {
    final data = await supabase
        .from('claims')
        .select('''
          *,
          users!claimantId(
            fullName
          )
        ''')
        .eq('reportId', reportId)
        .order('createdAt', ascending: false);

    return (data as List).map((e) => Claim.fromMap(e)).toList();
  }
}
