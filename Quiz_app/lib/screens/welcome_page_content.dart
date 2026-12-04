import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_lockup.dart';
import 'auth_page.dart';

class WelcomePageContent extends StatelessWidget {
  const WelcomePageContent({super.key, required this.onSignedIn});

  final Future<void> Function(Map<String, dynamic>) onSignedIn;

  void _openAuth(BuildContext context, {required bool login}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AuthPage(onSuccess: onSignedIn, initialIsLogin: login),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 22),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const BrandLockup(),
                        const Spacer(),
                        TextButton(onPressed: () => _openAuth(context, login: true), child: const Text('Log in')),
                        const SizedBox(width: 3),
                        FilledButton(
                          onPressed: () => _openAuth(context, login: false),
                          style: FilledButton.styleFrom(
                            backgroundColor: violet,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                          ),
                          child: const Text('Sign up'),
                        ),
                      ]),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(21),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1E3E1),
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: .8), borderRadius: BorderRadius.circular(20)),
                              child: const Text('SHORT QUIZZES. STEADY PROGRESS.', style: TextStyle(color: violet, fontSize: 9, letterSpacing: .6, fontWeight: FontWeight.w800)),
                            ),
                            const SizedBox(height: 18),
                            const Text(
                              'Learn something\nnew, one quiz at\na time.',
                              style: TextStyle(color: ink, fontSize: 32, height: 1.04, fontWeight: FontWeight.w800, letterSpacing: -.7),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'ExamPrep helps you practice topics with quick question sets. Choose a quiz, answer at your own pace, and review your score and past results.',
                              style: TextStyle(color: Color(0xFF75696A), fontSize: 13, height: 1.5),
                            ),
                            const SizedBox(height: 19),
                            const _QuestionPreview(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 23),
                      const Text('Everything you need to practice', style: TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      const Text('A simple loop: pick a subject, take a quiz, check your results.', style: TextStyle(color: muted, fontSize: 12)),
                      const SizedBox(height: 14),
                      const _StepCard(
                        number: '01',
                        title: 'Choose a topic',
                        detail: 'Browse the available subjects and start with what interests you.',
                        tint: Color(0xFFF4E5E3),
                        icon: Icons.explore_rounded,
                      ),
                      const SizedBox(height: 9),
                      const _StepCard(
                        number: '02',
                        title: 'Answer at your pace',
                        detail: 'Work through quiz questions and see how well you know the topic.',
                        tint: Color(0xFFF6EBDD),
                        icon: Icons.edit_note_rounded,
                      ),
                      const SizedBox(height: 9),
                      const _StepCard(
                        number: '03',
                        title: 'Review your progress',
                        detail: 'Check your scores and revisit your quiz history whenever you like.',
                        tint: Color(0xFFEAF1E9),
                        icon: Icons.insights_rounded,
                      ),
                      const SizedBox(height: 16),
                      const Center(
                        child: Text(
                          'Make a little time for what you want to learn.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: muted, fontSize: 12, fontStyle: FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 5),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: FilledButton(
                      onPressed: () => _openAuth(context, login: false),
                      style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Create your free account', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  TextButton(onPressed: () => _openAuth(context, login: true), style: TextButton.styleFrom(foregroundColor: ink, visualDensity: VisualDensity.compact), child: const Text('Already have an account? Log in', style: TextStyle(fontSize: 9))),
                ]),
              ),
            ),
          ),
        ),
      );
}

class _QuestionPreview extends StatelessWidget {
  const _QuestionPreview();

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(11)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.quiz_outlined, color: ink, size: 17),
            const SizedBox(width: 7),
            const Text('QUICK QUESTION', style: TextStyle(color: ink, fontSize: 9, letterSpacing: .7, fontWeight: FontWeight.w800)),
            const Spacer(),
            Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4), decoration: BoxDecoration(color: const Color(0xFF83BFFF), border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(12)), child: const Text('1 / 5', style: TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w800))),
          ]),
          const SizedBox(height: 9),
          const Text('Which planet is known as the Red Planet?', style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 9),
          Row(children: [
            _AnswerChip(label: 'Earth', selected: false),
            const SizedBox(width: 7),
            _AnswerChip(label: 'Mars', selected: true),
            const SizedBox(width: 7),
            _AnswerChip(label: 'Venus', selected: false),
          ]),
        ]),
      );
}

class _AnswerChip extends StatelessWidget {
  const _AnswerChip({required this.label, required this.selected});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Container(
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFFFD43B) : const Color(0xFFFFF8EC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: ink, width: .9),
          ),
          child: Text(label, style: const TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w700)),
        ),
      );
}

class _StepCard extends StatelessWidget {
  const _StepCard({required this.number, required this.title, required this.detail, required this.tint, required this.icon});
  final String number;
  final String title;
  final String detail;
  final Color tint;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(11), border: Border.all(color: ink, width: 1.1)),
        child: Row(children: [
          Container(width: 34, height: 34, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .85), border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: ink, size: 17)),
          const SizedBox(width: 11),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [Text(number, style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w900)), const SizedBox(width: 8), Expanded(child: Text(title, style: const TextStyle(color: ink, fontSize: 14, fontWeight: FontWeight.w900)))]),
            const SizedBox(height: 3),
            Text(detail, style: const TextStyle(color: ink, fontSize: 12, height: 1.3)),
          ])),
        ]),
      );
}

class WelcomePageScreen extends StatelessWidget {
  const WelcomePageScreen({super.key, required this.onSignedIn});
  final Future<void> Function(Map<String, dynamic>) onSignedIn;

  void _openAuth(BuildContext context, {required bool login}) {
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => AuthPage(onSuccess: onSignedIn, initialIsLogin: login),
    ));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: const Color(0xFFFFF8EC),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        const BrandLockup(),
                        const Spacer(),
                        TextButton(
                          onPressed: () => _openAuth(context, login: true),
                          style: TextButton.styleFrom(
                            foregroundColor: ink,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            visualDensity: VisualDensity.compact,
                          ),
                          child: const Text('Log in', style: TextStyle(fontWeight: FontWeight.w700)),
                        ),
                        const SizedBox(width: 3),
                        FilledButton(
                          onPressed: () => _openAuth(context, login: false),
                          style: FilledButton.styleFrom(backgroundColor: const Color(0xFFFFD43B), foregroundColor: ink, side: const BorderSide(color: ink, width: 1), padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                          child: const Text('Sign up'),
                        ),
                      ]),
                      const SizedBox(height: 18),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: const Color(0xFFFFD43B), border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(16)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                            decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(20)),
                            child: const Text('SHORT QUIZZES. STEADY PROGRESS.', style: TextStyle(color: Color(0xFFFFD43B), fontSize: 8, letterSpacing: .5, fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(height: 18),
                          const Text('Learn something\nnew, one quiz at\na time.', style: TextStyle(color: ink, fontSize: 29, height: 1.04, fontWeight: FontWeight.w900, letterSpacing: -.7)),
                          const SizedBox(height: 12),
                          const Text('ExamPrep lets you choose a topic, answer quiz questions, and review your score and previous results.', style: TextStyle(color: ink, fontSize: 11, height: 1.45)),
                          const SizedBox(height: 19),
                          const _QuestionPreview(),
                        ]),
                      ),
                      const SizedBox(height: 23),
                      const Text('How it works', style: TextStyle(color: ink, fontSize: 19, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      const Text('Practice a subject and keep track of what you have learned.', style: TextStyle(color: ink, fontSize: 13)),
                      const SizedBox(height: 14),
                      const _StepCard(number: '01', title: 'Choose a topic', detail: 'Browse the available subjects and pick one to try.', tint: Color(0xFF83BFFF), icon: Icons.explore_rounded),
                      const SizedBox(height: 9),
                      const _StepCard(number: '02', title: 'Answer the questions', detail: 'Work through a quiz at your own pace.', tint: Color(0xFF82D98A), icon: Icons.edit_note_rounded),
                      const SizedBox(height: 9),
                      const _StepCard(number: '03', title: 'Review your score', detail: 'See your results and revisit your quiz history.', tint: Color(0xFFFF85A9), icon: Icons.insights_rounded),
                      const SizedBox(height: 16),
                      const Center(child: Text('Pick a topic. Take a quiz. See your progress.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 12))),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 5),
                decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFEAE4E2)))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(
                    width: double.infinity,
                    height: 42,
                    child: FilledButton(
                      onPressed: () => _openAuth(context, login: false),
                      style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      child: const Text('Create your free account', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 11)),
                    ),
                  ),
                  const SizedBox(height: 2),
                  TextButton(onPressed: () => _openAuth(context, login: true), style: TextButton.styleFrom(foregroundColor: ink, visualDensity: VisualDensity.compact), child: const Text('Already have an account? Log in', style: TextStyle(fontSize: 9))),
                ]),
              ),
            ),
          ),
        ),
      );
}
