import 'dart:async';

import 'package:flutter/material.dart';

import '../models/quiz_question.dart';
import '../models/quiz_session_result.dart';
import '../theme/app_theme.dart';

const _quizPink = Color(0xFFFF85A9);
const _quizYellow = Color(0xFFFFD43B);
const _quizGreen = Color(0xFF82D98A);
const _quizRed = Color(0xFFFF8A8A);

class QuizTakingPage extends StatefulWidget {
  const QuizTakingPage({super.key, required this.topic, required this.questions});
  final String topic;
  final List<QuizQuestion> questions;

  @override
  State<QuizTakingPage> createState() => _QuizTakingPageState();
}

class _QuizTakingPageState extends State<QuizTakingPage> {
  final Map<int, String> answers = {};
  Timer? timer;
  int secondsLeft = 120;
  int questionIndex = 0;
  bool checkedAnswer = false;

  QuizQuestion get currentQuestion => widget.questions[questionIndex];
  String? get selectedAnswer => answers[questionIndex];

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (secondsLeft <= 1) {
        timer?.cancel();
        _submit();
      } else if (mounted) {
        setState(() => secondsLeft--);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _submit() {
    timer?.cancel();
    Navigator.of(context).pop(QuizSessionResult(
      topic: widget.topic,
      questions: widget.questions,
      answers: List.generate(widget.questions.length, (index) => answers[index]),
    ));
  }

  void _advance() {
    if (!checkedAnswer) {
      setState(() => checkedAnswer = true);
      return;
    }
    if (questionIndex == widget.questions.length - 1) {
      _submit();
      return;
    }
    setState(() {
      questionIndex++;
      checkedAnswer = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final question = currentQuestion;
    final total = widget.questions.length;
    final answerIsCorrect = question.isCorrect(selectedAnswer);

    return Scaffold(
      backgroundColor: const Color(0xFFFFF8EC),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 0),
              child: Row(children: [
                _SmallIconButton(icon: Icons.close_rounded, onTap: () => Navigator.of(context).maybePop()),
                const SizedBox(width: 6),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 9,
                      value: (questionIndex + 1) / total,
                      color: _quizYellow,
                      backgroundColor: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text('${questionIndex + 1}/$total', style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w900)),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 7, 10, 8),
              child: Row(children: [
                _InfoPill(icon: Icons.sell_outlined, text: widget.topic),
                const SizedBox(width: 6),
                _InfoPill(icon: Icons.timer_outlined, text: '${secondsLeft ~/ 60}:${(secondsLeft % 60).toString().padLeft(2, '0')}'),
              ]),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                child: Column(children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: _quizPink, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(11)),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('QUESTION ${questionIndex + 1} OF $total', style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: .4)),
                      const SizedBox(height: 4),
                      Text(question.question, style: const TextStyle(color: ink, fontSize: 14, height: 1.12, fontWeight: FontWeight.w900)),
                    ]),
                  ),
                  const SizedBox(height: 9),
                  for (var i = 0; i < question.options.length; i++) ...[
                    _AnswerOption(
                      label: String.fromCharCode(65 + i),
                      text: question.options[i],
                      selected: selectedAnswer == question.options[i],
                      checked: checkedAnswer,
                      correct: question.isCorrect(question.options[i]),
                      onTap: () {
                        if (checkedAnswer) return;
                        setState(() => answers[questionIndex] = question.options[i]);
                      },
                    ),
                    const SizedBox(height: 6),
                  ],
                  if (checkedAnswer)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(answerIsCorrect ? 'Correct!' : 'Not quite. The correct answer is ${question.correctAnswerDisplay}.', style: TextStyle(color: answerIsCorrect ? const Color(0xFF247A37) : const Color(0xFF9B273A), fontSize: 13, fontWeight: FontWeight.w800)),
                    ),
                ]),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 5, 10, 8),
              child: SizedBox(
                width: double.infinity,
                height: 38,
                child: FilledButton(
                  onPressed: selectedAnswer == null ? null : _advance,
                  style: FilledButton.styleFrom(
                    backgroundColor: ink,
                    disabledBackgroundColor: ink.withValues(alpha: .55),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  ),
                  child: Text(
                    checkedAnswer ? (questionIndex == total - 1 ? 'See results →' : 'Next question →') : 'Check answer →',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SmallIconButton extends StatelessWidget {
  const _SmallIconButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(7),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(7),
          child: Container(width: 25, height: 25, decoration: BoxDecoration(border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(7)), child: Icon(icon, color: ink, size: 15)),
        ),
      );
}

class _InfoPill extends StatelessWidget {
  const _InfoPill({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: .9), borderRadius: BorderRadius.circular(12)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 9, color: ink),
          const SizedBox(width: 3),
          Text(text, style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _AnswerOption extends StatelessWidget {
  const _AnswerOption({required this.label, required this.text, required this.selected, required this.checked, required this.correct, required this.onTap});
  final String label;
  final String text;
  final bool selected;
  final bool checked;
  final bool correct;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = checked && correct ? _quizGreen : checked && selected ? _quizRed : selected ? _quizYellow : Colors.white;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 32),
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          decoration: BoxDecoration(border: Border.all(color: ink, width: selected ? 1.5 : 1), borderRadius: BorderRadius.circular(9)),
          child: Row(children: [
            Container(width: 22, height: 22, alignment: Alignment.center, decoration: BoxDecoration(color: selected ? ink : const Color(0xFFFFF8EC), border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(5)), child: Text(label, style: TextStyle(color: selected ? Colors.white : ink, fontSize: 11, fontWeight: FontWeight.w800))),
            const SizedBox(width: 7),
            Expanded(child: Text(text, style: const TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w600))),
            if (checked && correct) const Icon(Icons.check_rounded, color: Color(0xFF247A37), size: 14),
          ]),
        ),
      ),
    );
  }
}
