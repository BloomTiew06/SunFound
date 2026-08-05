import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/claim.dart';
import '../models/claim_question.dart';
import '../models/item_report.dart';
import '../providers/auth_provider.dart';
import '../providers/report_provider.dart';
import '../theme/app_colors.dart';
import '../widgets/avatar_button.dart';

/// Optional Claim Verification MCQ (FR-17), matching the Figma frames:
/// one question per page with a blue progress bar, tappable option
/// cards, Next / soft-red Previous buttons, and full-screen
/// success / failure results.
///
/// Option order is shuffled per attempt, and a failed attempt never
/// reveals which answer was wrong — a deliberate design choice to
/// resist guessing.
class ClaimQuizScreen extends StatefulWidget {
  final ItemReport report;

  const ClaimQuizScreen({super.key, required this.report});

  @override
  State<ClaimQuizScreen> createState() => _ClaimQuizScreenState();
}

enum _QuizStage { answering, passed, failed }

class _ClaimQuizScreenState extends State<ClaimQuizScreen> {
  List<ClaimQuestion>? _questions;
  late List<List<String>> _shuffledOptions;
  late List<String?> _answers;
  int _page = 0;
  _QuizStage _stage = _QuizStage.answering;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final questions = await context.read<ReportProvider>().questionsFor(
      widget.report.id!,
    );
    if (!mounted) return;
    setState(() {
      _questions = questions;
      _newAttempt();
    });
  }

  void _newAttempt() {
    final random = Random();
    _shuffledOptions = [
      for (final question in _questions!)
        (List.of(question.options)..shuffle(random)),
    ];
    _answers = List.filled(_questions!.length, null);
    _page = 0;
    _stage = _QuizStage.answering;
  }

  void _next() {
    if (_answers[_page] == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select an answer')));
      return;
    }
    final questions = _questions!;
    if (_page < questions.length - 1) {
      setState(() => _page++);
      return;
    }
    final allCorrect = [
      for (var i = 0; i < questions.length; i++)
        _answers[i] == questions[i].correctAnswer,
    ].every((correct) => correct);

    // Persist the attempt to the `claims` table.
    final currentUser = context.read<AuthProvider>().user;
    if (currentUser != null) {
      final claim = Claim(
        reportId: widget.report.id!,
        claimantId: currentUser.id!,
        answers: List<String>.from(
          _answers.map((a) => a ?? ''),
        ),
        status: allCorrect ? 'passed' : 'failed',
        createdAt: DateTime.now(),
      );
      // Fire-and-forget; don't block the UI.
      context.read<ReportProvider>().submitClaim(claim);
    }

    setState(() => _stage = allCorrect ? _QuizStage.passed : _QuizStage.failed);
  }

  @override
  Widget build(BuildContext context) {
    final questions = _questions;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Claim Verification - MCQ'),
        actions: const [AvatarButton()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 5,
                value: questions == null || questions.isEmpty
                    ? 0
                    : _stage == _QuizStage.answering
                    ? (_page + 1) / questions.length
                    : 1,
              ),
            ),
          ),
        ),
      ),
      body: questions == null
          ? const Center(child: CircularProgressIndicator())
          : switch (_stage) {
              _QuizStage.answering => _QuestionView(
                question: questions[_page],
                options: _shuffledOptions[_page],
                selected: _answers[_page],
                page: _page,
                total: questions.length,
                onSelect: (option) => setState(() => _answers[_page] = option),
                onNext: _next,
                onPrevious: _page == 0 ? null : () => setState(() => _page--),
              ),
              _QuizStage.passed => _ResultView(
                success: true,
                title: 'Verification Successful!',
                message:
                    'You have answered correctly.\nContact the finder, '
                    '${widget.report.reporterName ?? "the reporter"}, at:'
                    '\n${widget.report.reporterEmail ?? "(e-mail unavailable)"}',
                buttonLabel: 'Done',
                onPressed: () => Navigator.pop(context),
              ),
              _QuizStage.failed => _ResultView(
                success: false,
                title: 'Verification Failed',
                message:
                    'One or more answers were incorrect.\nPlease try '
                    'again — the option order has been reshuffled.',
                buttonLabel: 'Try again',
                onPressed: () => setState(_newAttempt),
              ),
            },
    );
  }
}

/// One question page: bold question, "Questions N of M", option cards.
class _QuestionView extends StatelessWidget {
  final ClaimQuestion question;
  final List<String> options;
  final String? selected;
  final int page;
  final int total;
  final ValueChanged<String> onSelect;
  final VoidCallback onNext;
  final VoidCallback? onPrevious;

  const _QuestionView({
    required this.question,
    required this.options,
    required this.selected,
    required this.page,
    required this.total,
    required this.onSelect,
    required this.onNext,
    required this.onPrevious,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
      children: [
        Text(
          question.question,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 6),
        Text(
          'Questions ${page + 1} of $total',
          style: const TextStyle(color: AppColors.textGrey, fontSize: 13),
        ),
        const SizedBox(height: 24),
        for (final option in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _OptionCard(
              label: option,
              selected: option == selected,
              onTap: () => onSelect(option),
            ),
          ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: onNext,
          child: Text(page == total - 1 ? 'Submit' : 'Next'),
        ),
        if (onPrevious != null) ...[
          const SizedBox(height: 10),
          _SoftRedButton(label: 'Previous', onPressed: onPrevious!),
        ],
      ],
    );
  }
}

/// Rounded option card: white with hairline border, or light blue with
/// a blue check when selected.
class _OptionCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _OptionCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
        decoration: BoxDecoration(
          color: selected ? AppColors.imageSurface : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(label, style: const TextStyle(fontSize: 14.5)),
            ),
            if (selected)
              const Icon(Icons.check, color: AppColors.primary, size: 20),
          ],
        ),
      ),
    );
  }
}

/// Soft red secondary button ("Previous", per the design).
class _SoftRedButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _SoftRedButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      child: Material(
        color: AppColors.dangerSoft,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.danger.withValues(alpha: 0.5),
              ),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: AppColors.danger,
                fontWeight: FontWeight.w600,
                fontSize: 14,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Full-screen verification result with a big green/red circle,
/// matching the Figma success and failure frames.
class _ResultView extends StatelessWidget {
  final bool success;
  final String title;
  final String message;
  final String buttonLabel;
  final VoidCallback onPressed;

  const _ResultView({
    required this.success,
    required this.title,
    required this.message,
    required this.buttonLabel,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final color = success ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: AppColors.cardSoft,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 150,
                    height: 150,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        success ? Icons.check_rounded : Icons.close_rounded,
                        color: Colors.white,
                        size: 64,
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppColors.textGrey,
                        height: 1.5,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(onPressed: onPressed, child: Text(buttonLabel)),
          ),
        ],
      ),
    );
  }
}
