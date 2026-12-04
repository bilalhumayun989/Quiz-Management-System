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
  });
  final QuizSessionResult result;
  final Future<void> Function() onSaved;
  @override
  State<QuizResultPage> createState() => _QuizResultPageState();
}

class _QuizResultPageState extends State<QuizResultPage> {
  bool saving = false, saved = false;
  String? error;
  String? displayName;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final name = prefs.getString('userName')?.trim();
      if (!mounted || name == null || name.isEmpty) return;
      setState(() => displayName = name.split(' ').first);
    });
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
      await widget.onSaved();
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
      if (!mounted) return;
      final next = await Navigator.of(context).push<QuizSessionResult>(
        MaterialPageRoute(
          builder: (_) =>
              QuizTakingPage(topic: widget.result.topic, questions: questions),
        ),
      );
      if (next != null && mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) =>
                QuizResultPage(result: next, onSaved: widget.onSaved),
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
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * .78,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 13, 10, 8),
              child: Row(children: [
                const Expanded(child: Text('Review answers', style: TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w900))),
                IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: ink)),
              ]),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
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
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(color: const Color(0xFFFFF8EC), border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(11)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${index + 1}. ${question.question}', style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        if (correct)
          _AnswerLine(label: 'Correct answer', answer: question.correctAnswerText, color: const Color(0xFF247A37))
        else ...[
          _AnswerLine(label: 'Your answer', answer: answer ?? 'Not Attempted', color: const Color(0xFF9B273A)),
          const SizedBox(height: 3),
          _AnswerLine(label: 'Correct answer', answer: question.correctAnswerText, color: const Color(0xFF247A37)),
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
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 10),
          children: [
            Row(children: [
              _ResultIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).popUntil((route) => route.isFirst)),
              const Spacer(),
              OutlinedButton.icon(
                onPressed: saved || saving ? null : _save,
                style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: ink, side: const BorderSide(color: ink, width: 1), padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), visualDensity: VisualDensity.compact),
                icon: Icon(saved ? Icons.check_rounded : Icons.bookmark_add_outlined, size: 12),
                label: Text(saved ? 'Saved' : saving ? 'Saving' : 'Save', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 2),
            Text('Nice work${displayName == null ? '' : ', $displayName'}!', textAlign: TextAlign.center, style: const TextStyle(color: ink, fontSize: 22, height: 1.05, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            Text('You finished the ${result.topic} quiz.', textAlign: TextAlign.center, style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 7),
            Center(
              child: SizedBox(
                width: 94,
                height: 94,
                child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
                  Container(width: 83, height: 83, decoration: BoxDecoration(color: Colors.white, shape: BoxShape.circle, border: Border.all(color: ink, width: 1.5), boxShadow: const [BoxShadow(color: ink, offset: Offset(0, 3), blurRadius: 0)]), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Text('${result.score}/$total', style: const TextStyle(color: ink, fontSize: 22, height: 1, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 3),
                    const Text('correct', style: TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w700)),
                  ])),
                  Positioned(top: 2, right: 2, child: Transform.rotate(angle: .18, child: Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: _resultYellow, border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(6)), child: Text('$percentage%', style: const TextStyle(color: ink, fontSize: 8, fontWeight: FontWeight.w900))))),
                ]),
              ),
            ),
            const SizedBox(height: 6),
            Row(children: [
              Expanded(child: _ResultStat(value: '${result.correctAnswers.length}', label: 'Correct', icon: Icons.check_circle_outline_rounded, color: _resultGreen)),
              const SizedBox(width: 5),
              Expanded(child: _ResultStat(value: '${result.wrongAnswers.length}', label: 'Wrong', icon: Icons.cancel_outlined, color: _resultPink)),
              const SizedBox(width: 5),
              Expanded(child: _ResultStat(value: '$percentage%', label: 'Score', icon: Icons.percent_rounded, color: _resultBlue)),
            ]),
            if (error != null) ...[
              const SizedBox(height: 7),
              Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFF8D1B2C), fontSize: 9, fontWeight: FontWeight.w700)),
            ],
            const SizedBox(height: 8),
            SizedBox(height: 40, width: double.infinity, child: FilledButton.icon(onPressed: saving ? null : _tryMore, style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))), icon: const Icon(Icons.refresh_rounded, size: 16), label: Text(saving ? 'Loading...' : 'Play again', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)))),
            const SizedBox(height: 5),
            SizedBox(height: 40, width: double.infinity, child: OutlinedButton(onPressed: _showReviewAnswers, style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: ink, side: const BorderSide(color: ink, width: 1.2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9))), child: const Text('Review answers', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800)))),
            Center(child: TextButton(onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst), style: TextButton.styleFrom(foregroundColor: ink, visualDensity: VisualDensity.compact), child: const Text('Back to home', style: TextStyle(fontSize: 12, decoration: TextDecoration.underline, fontWeight: FontWeight.w700)))),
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
          child: Container(width: 25, height: 25, decoration: BoxDecoration(border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: ink, size: 15)),
        ),
      );
}

class _ResultStat extends StatelessWidget {
  const _ResultStat({required this.value, required this.label, required this.icon, required this.color});
  final String value;
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(9)),
        child: Row(children: [
          Icon(icon, color: color, size: 13),
          const SizedBox(width: 4),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(value, style: const TextStyle(color: ink, fontSize: 10, height: 1, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w700)),
          ])),
        ]),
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
          style: const TextStyle(fontSize: 12, height: 1.4),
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
