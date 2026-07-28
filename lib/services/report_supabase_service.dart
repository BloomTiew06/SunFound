import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/item_report.dart';
import '../models/claim_question.dart';

class ReportSupabaseService {
  final SupabaseClient supabase;

  ReportSupabaseService({
    SupabaseClient? client,
  }) : supabase = client ?? Supabase.instance.client;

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
    await supabase.from('reports').update(report.toSupabase()).eq('id', report.id!);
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
    // Remove existing questions
    await supabase.from('claim_questions').delete().eq('reportId', reportId);

    // Insert new questions
    if (questions.isNotEmpty) {
      await supabase
          .from('claim_questions')
          .insert(questions.map((q) => q.toMap()).toList());
    }
  }
}
