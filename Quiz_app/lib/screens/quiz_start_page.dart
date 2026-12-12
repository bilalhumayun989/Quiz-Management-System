import 'dart:async';

import 'package:flutter/material.dart';

import '../ads/rewarded_token_card.dart';
import '../core/quiz_api.dart';
import '../models/quiz_question.dart';
import '../models/quiz_session_result.dart';
import '../theme/app_theme.dart';
import 'quiz_page.dart';
import 'quiz_result_page.dart';

const _previewYellow = Color(0xFFFFD43B);
const _previewBlue = Color(0xFF83BFFF);
const _previewPink = Color(0xFFFF85A9);

class TopicPreviewPage extends StatefulWidget {
  const TopicPreviewPage({
    super.key,
    required this.topic,
    required this.userId,
    required this.tokenBalance,
    required this.onQuizComplete,
    required this.onTokenBalanceChanged,
    required this.onTokenBalanceRefresh,
  });
  final String topic;
  final String? userId;
  final int? tokenBalance;
  final Future<void> Function() onQuizComplete;
  final ValueChanged<int> onTokenBalanceChanged;
  final Future<void> Function() onTokenBalanceRefresh;
  @override
  State<TopicPreviewPage> createState() => _TopicPreviewPageState();
}

class _TopicPreviewPageState extends State<TopicPreviewPage> {
  bool loading = false;
  String? error;
  String difficulty = 'Intermediate';

  static const _difficultyLevels = ['Beginner', 'Intermediate', 'Advanced'];

  Future<void> _startQuiz() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await QuizApi.post('/api/questions', {
        'topic': widget.topic,
        'difficulty': difficulty,
      });
      final questions = (data['questions'] as List? ?? [])
          .map(
            (item) =>
                QuizQuestion.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      if (questions.isEmpty)
        throw Exception('The question service returned no questions.');
      final sessionId = data['sessionId']?.toString();
      if (sessionId == null || sessionId.isEmpty) {
        throw Exception('The server did not create a paid quiz session. Please try again.');
      }
      final tokenBalance = int.tryParse(data['tokenBalance']?.toString() ?? '');
      if (tokenBalance != null) widget.onTokenBalanceChanged(tokenBalance);
      unawaited(widget.onQuizComplete());
      if (!mounted) return;
      final result = await Navigator.of(context).push<QuizSessionResult>(
        MaterialPageRoute(
          builder: (_) => QuizTakingPage(
              topic: widget.topic,
              questions: questions,
              difficulty: difficulty,
              sessionId: sessionId),
        ),
      );
      if (result != null && mounted) {
        await Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) =>
                QuizResultPage(
                  result: result,
                  onSaved: widget.onQuizComplete,
                  onTokenBalanceChanged: widget.onTokenBalanceChanged,
                ),
          ),
        );
      }
    } catch (e) {
      if (mounted)
        setState(() => error = QuizApi.userMessage(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFFF8EC),
        appBar: AppBar(
          backgroundColor: const Color(0xFFFFF8EC),
          foregroundColor: ink,
          title: const Text('Your quiz',
              style: TextStyle(fontWeight: FontWeight.w900)),
          centerTitle: false,
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: BoxDecoration(
                                color: _previewYellow,
                                border: Border.all(color: ink, width: 1.5),
                                borderRadius: BorderRadius.circular(16)),
                            child: const Icon(Icons.auto_awesome_rounded,
                                color: ink, size: 31),
                          ),
                          const SizedBox(height: 17),
                          Text(widget.topic,
                              style: const TextStyle(
                                  color: ink,
                                  fontSize: 32,
                                  height: 1.08,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -.7)),
                          const SizedBox(height: 9),
                          const Text(
                              'A fresh multiple-choice quiz, generated just for this topic.',
                              style: TextStyle(
                                  color: ink, fontSize: 16, height: 1.45)),
                          const SizedBox(height: 20),
                          Row(children: [
                            Expanded(
                                child: _QuizInfo(
                                    icon: Icons.quiz_outlined,
                                    text: '10 questions',
                                    color: _previewPink)),
                            const SizedBox(width: 8),
                            Expanded(
                                child: _QuizInfo(
                                    icon: Icons.timer_outlined,
                                    text: '2 minutes',
                                    color: _previewBlue)),
                          ]),
                          const SizedBox(height: 22),
                          const Text('Choose difficulty',
                              style: TextStyle(
                                  color: ink,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          const Text('Set the challenge for your quiz.',
                              style: TextStyle(color: ink, fontSize: 13)),
                          const SizedBox(height: 10),
                          Row(children: [
                            for (var index = 0;
                                index < _difficultyLevels.length;
                                index++) ...[
                              if (index > 0) const SizedBox(width: 7),
                              Expanded(
                                  child: _DifficultyOption(
                                label: _difficultyLevels[index],
                                selected:
                                    difficulty == _difficultyLevels[index],
                                onTap: loading
                                    ? null
                                    : () => setState(() =>
                                        difficulty = _difficultyLevels[index]),
                              )),
                            ],
                          ]),
                          const SizedBox(height: 10),
                          const Text(
                            'Each quiz uses 25 tokens. A perfect 10/10 returns 13 tokens (net cost: 12).',
                            style: TextStyle(
                              color: ink,
                              fontSize: 13,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if ((widget.tokenBalance ?? 0) < 25 ||
                              error?.toLowerCase().contains('25 tokens') == true) ...[
                            const SizedBox(height: 12),
                            RewardedTokenCard(
                              userId: widget.userId,
                              tokenBalance: widget.tokenBalance,
                              onBalanceChanged: widget.onTokenBalanceChanged,
                              onRefresh: widget.onTokenBalanceRefresh,
                            ),
                          ],
                          if (error != null)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(top: 14),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                  color: const Color(0xFFFFD8D8),
                                  border: Border.all(color: ink),
                                  borderRadius: BorderRadius.circular(10)),
                              child: Text(error!,
                                  style: const TextStyle(
                                      color: ink,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700)),
                            ),
                        ]),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: FilledButton(
                    onPressed: loading ? null : _startQuiz,
                    style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10))),
                    child: loading
                        ? const SizedBox(
                            width: 19,
                            height: 19,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white))
                        : const Text('Generate quiz →',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
}

class _DifficultyOption extends StatelessWidget {
  const _DifficultyOption(
      {required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: selected ? _previewYellow : Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minHeight: 46),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            decoration: BoxDecoration(
                border: Border.all(color: ink, width: selected ? 1.5 : 1),
                borderRadius: BorderRadius.circular(10)),
            child: Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: ink,
                    fontSize: 12,
                    fontWeight: selected ? FontWeight.w900 : FontWeight.w700)),
          ),
        ),
      );
}

class _QuizInfo extends StatelessWidget {
  const _QuizInfo(
      {required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
        decoration: BoxDecoration(
            color: color,
            border: Border.all(color: ink, width: 1.3),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Icon(icon, color: ink, size: 24),
          const SizedBox(width: 9),
          Expanded(
              child: Text(text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      color: ink, fontSize: 15, fontWeight: FontWeight.w800))),
        ]),
      );
}
