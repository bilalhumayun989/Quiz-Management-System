import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/quiz_api.dart';
import '../models/quiz_question.dart';
import '../models/quiz_session_result.dart';
import '../theme/app_theme.dart';
import 'quiz_page.dart';

const _resultGreen = Color(0xFF82D98A);
const _resultPink = Color(0xFFFF85A9);
const _resultYellow = Color(0xFFFFD43B);
const _resultBlue = Color(0xFF83BFFF);

class QuizResultPage extends StatefulWidget {
  const QuizResultPage({
    super.key,
    required this.result,
    required this.onSaved,
    required this.onTokenBalanceChanged,
  });
  final QuizSessionResult result;
  final Future<void> Function() onSaved;
  final ValueChanged<int> onTokenBalanceChanged;
  @override
  State<QuizResultPage> createState() => _QuizResultPageState();
}

class _QuizResultPageState extends State<QuizResultPage> {
  bool saving = false, saved = false;
  bool settlingTokens = false;
  String? error;
  String? tokenError;
  int? tokenBalance;
  int? tokenRefund;
  String? displayName;

  @override
  void initState() {
    super.initState();
    _settleTokens();
    SharedPreferences.getInstance().then((prefs) {
      final name = prefs.getString('userName')?.trim();
      if (!mounted || name == null || name.isEmpty) return;
      setState(() => displayName = name.split(' ').first);
    });
  }

  Future<void> _settleTokens() async {
    final sessionId = widget.result.sessionId;
    if (sessionId == null || sessionId.isEmpty || settlingTokens) return;
    setState(() {
      settlingTokens = true;
      tokenError = null;
    });
    try {
      final settlement = await QuizApi.post('/api/result/complete', {
        'sessionId': sessionId,
        'answers': widget.result.answers,
      });
      if (!mounted) return;
      setState(() {
        tokenBalance = int.tryParse(settlement['tokenBalance'].toString());
        tokenRefund = int.tryParse(settlement['tokenRefund'].toString()) ?? 0;
      });
      final balance = tokenBalance;
      if (balance != null) widget.onTokenBalanceChanged(balance);
      unawaited(widget.onSaved());
    } catch (e) {
      if (mounted) setState(() => tokenError = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => settlingTokens = false);
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getString('userId');
    setState(() {
      saving = true;
      error = null;
    });
    try {
      if (id == null)
        throw Exception('Please sign in again to save your result.');
      await QuizApi.post('/api/result/submit', {
        'userId': id,
        'topic': widget.result.topic,
        'score': widget.result.score,
        'totalQuestions': widget.result.questions.length,
        'correctAnswers': widget.result.correctAnswers,
        'wrongAnswers': widget.result.wrongAnswers,
      });
      unawaited(widget.onSaved());
      if (mounted) setState(() => saved = true);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Quiz result saved.')));
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<void> _tryMore() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final data = await QuizApi.post('/api/questions/more', {
        'topic': widget.result.topic,
        'difficulty': widget.result.difficulty,
        'exclude': widget.result.questions
            .map((question) => question.question)
            .toList(),
      });
      final questions = (data['questions'] as List? ?? [])
          .map(
            (item) =>
                QuizQuestion.fromJson(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
      if (questions.isEmpty)
        throw Exception('No more questions are available for this topic.');
      final sessionId = data['sessionId']?.toString();
      if (sessionId == null || sessionId.isEmpty) {
        throw Exception('The server did not create a paid quiz session. Please try again.');
      }
      final balance = int.tryParse(data['tokenBalance']?.toString() ?? '');
      if (balance != null) widget.onTokenBalanceChanged(balance);
      unawaited(widget.onSaved());
      if (!mounted) return;
      final next = await Navigator.of(context).push<QuizSessionResult>(
        MaterialPageRoute(
          builder: (_) => QuizTakingPage(
              topic: widget.result.topic,
              questions: questions,
              difficulty: widget.result.difficulty,
              sessionId: sessionId),
        ),
      );
      if (next != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => QuizResultPage(
              result: next,
              onSaved: widget.onSaved,
              onTokenBalanceChanged: widget.onTokenBalanceChanged,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted)
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  void _showReviewAnswers() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: _resultGreen,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .78,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 10, 8),
              child: Row(children: [
                const Expanded(
                    child: Text('Review answers',
                        style: TextStyle(
                            color: ink,
                            fontSize: 20,
                            fontWeight: FontWeight.w900))),
                IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: ink)),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 2, 14, 18),
                itemCount: widget.result.questions.length,
                itemBuilder: (context, index) => _reviewCard(index),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _reviewCard(int index) {
    final question = widget.result.questions[index];
    final answer = widget.result.answers[index];
    final correct = question.isCorrect(answer);
    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: const Color(0xFFFFF8EC),
          border: Border.all(color: ink, width: 1.2),
          borderRadius: BorderRadius.circular(13)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${index + 1}. ${question.question}',
            style: const TextStyle(
                color: ink,
                fontSize: 16,
                height: 1.3,
                fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        if (correct)
          _AnswerLine(
              label: 'Correct answer',
              answer: question.correctAnswerText,
              color: const Color(0xFF247A37))
        else ...[
          _AnswerLine(
              label: 'Your answer',
              answer: answer ?? 'Not Attempted',
              color: const Color(0xFF9B273A)),
          const SizedBox(height: 7),
          _AnswerLine(
              label: 'Correct answer',
              answer: question.correctAnswerText,
              color: const Color(0xFF247A37)),
        ],
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final total = result.questions.length;
    final percentage = total == 0 ? 0 : (result.score * 100 / total).round();
    return Scaffold(
      backgroundColor: _resultGreen,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
          children: [
            Row(children: [
              _ResultIconButton(
                  icon: Icons.close_rounded,
                  onTap: () =>
                      Navigator.of(context).popUntil((route) => route.isFirst)),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: saved || saving ? null : _save,
                style: OutlinedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: ink,
                    side: const BorderSide(color: ink, width: 1),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9))),
                icon: Icon(
                    saved ? Icons.check_rounded : Icons.bookmark_add_outlined,
                    size: 18),
                label: Text(
                    saved
                        ? 'Saved'
                        : saving
                            ? 'Saving'
                            : 'Save',
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 14),
            Text('Nice work${displayName == null ? '' : ', $displayName'}!',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: ink,
                    fontSize: 28,
                    height: 1.08,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 7),
            Text(
                'You finished the ${result.topic} quiz at ${result.difficulty.toLowerCase()} difficulty.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: ink, fontSize: 15, fontWeight: FontWeight.w600)),
            if (result.sessionId != null) ...[
              const SizedBox(height: 13),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: ink, width: 1.1),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(children: [
                  const Icon(Icons.bolt_rounded, color: ink, size: 21),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      tokenError != null
                          ? 'Could not update token balance.'
                          : settlingTokens
                              ? 'Updating token balance…'
                              : tokenRefund != null && tokenRefund! > 0
                                  ? 'Perfect score! Net cost: 12 tokens.'
                                  : 'Quiz cost: 25 tokens.',
                      style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w800),
                    ),
                  ),
                  if (tokenError != null)
                    TextButton(onPressed: settlingTokens ? null : _settleTokens, child: const Text('Retry'))
                  else
                    Text(tokenBalance == null ? '…' : '${tokenBalance!} left', style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w900)),
                ]),
              ),
            ],
            const SizedBox(height: 18),
            Center(
              child: SizedBox(
                width: 116,
                height: 116,
                child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                          width: 100,
                          height: 100,
                          decoration: BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(color: ink, width: 1.7),
                              boxShadow: const [
                                BoxShadow(
                                    color: ink,
                                    offset: Offset(0, 3),
                                    blurRadius: 0)
                              ]),
                          child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('${result.score}/$total',
                                    style: const TextStyle(
                                        color: ink,
                                        fontSize: 27,
                                        height: 1,
                                        fontWeight: FontWeight.w900)),
                                const SizedBox(height: 5),
                                const Text('correct',
                                    style: TextStyle(
                                        color: ink,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                              ])),
                      Positioned(
                          top: 1,
                          right: 1,
                          child: Transform.rotate(
                              angle: .18,
                              child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                      color: _resultYellow,
                                      border: Border.all(color: ink, width: 1),
                                      borderRadius: BorderRadius.circular(7)),
                                  child: Text('$percentage%',
                                      style: const TextStyle(
                                          color: ink,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900))))),
                    ]),
              ),
            ),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: _ResultStat(
                      value: '${result.correctAnswers.length}',
                      label: 'Correct',
                      icon: Icons.check_circle_outline_rounded,
                      color: _resultGreen)),
              const SizedBox(width: 9),
              Expanded(
                  child: _ResultStat(
                      value: '${result.wrongAnswers.length}',
                      label: 'Wrong',
                      icon: Icons.cancel_outlined,
                      color: _resultPink)),
              const SizedBox(width: 9),
              Expanded(
                  child: _ResultStat(
                      value: '$percentage%',
                      label: 'Score',
                      icon: Icons.percent_rounded,
                      color: _resultBlue)),
            ]),
            if (error != null) ...[
              const SizedBox(height: 14),
              Text(error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Color(0xFF8D1B2C),
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 18),
            SizedBox(
                height: 52,
                width: double.infinity,
                child: FilledButton.icon(
                    onPressed: saving ? null : _tryMore,
                    style: FilledButton.styleFrom(
                        backgroundColor: ink,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11))),
                    icon: const Icon(Icons.refresh_rounded, size: 20),
                    label: Text(saving ? 'Loading...' : 'Play again',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)))),
            const SizedBox(height: 10),
            SizedBox(
                height: 52,
                width: double.infinity,
                child: OutlinedButton(
                    onPressed: _showReviewAnswers,
                    style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: ink,
                        side: const BorderSide(color: ink, width: 1.3),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11))),
                    child: const Text('Review answers',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w800)))),
            Center(
                child: TextButton(
                    onPressed: () => Navigator.of(context)
                        .popUntil((route) => route.isFirst),
                    style: TextButton.styleFrom(foregroundColor: ink),
                    child: const Text('Back to home',
                        style: TextStyle(
                            fontSize: 14,
                            decoration: TextDecoration.underline,
                            fontWeight: FontWeight.w700)))),
          ],
        ),
      ),
    );
  }
}

class _ResultIconButton extends StatelessWidget {
  const _ResultIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                  border: Border.all(color: ink, width: 1.2),
                  borderRadius: BorderRadius.circular(10)),
              child: Icon(icon, color: ink, size: 22)),
        ),
      );
}

class _ResultStat extends StatelessWidget {
  const _ResultStat(
      {required this.value,
      required this.label,
      required this.icon,
      required this.color});
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minHeight: 94),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 11),
        decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: ink, width: 1.2),
            borderRadius: BorderRadius.circular(11)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 5),
            Text(value,
                style: const TextStyle(
                    color: ink,
                    fontSize: 18,
                    height: 1,
                    fontWeight: FontWeight.w900)),
            const SizedBox(height: 4),
            Text(label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );
}

class _AnswerLine extends StatelessWidget {
  const _AnswerLine({
    required this.label,
    required this.answer,
    required this.color,
  });

  final String label;
  final String answer;
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(
        TextSpan(
          style: const TextStyle(fontSize: 15, height: 1.45),
          children: [
            TextSpan(
              text: '$label: ',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
            TextSpan(text: answer, style: const TextStyle(color: ink)),
          ],
        ),
      );
}
