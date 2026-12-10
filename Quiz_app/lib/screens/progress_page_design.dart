import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

const _streakOrange = Color(0xFFFFA15C);
const _statBlue = Color(0xFF83BFFF);
const _statPink = Color(0xFFFF85A9);
const _chartYellow = Color(0xFFFFD43B);

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key, required this.signedIn, required this.stats, required this.history, required this.onRefresh, this.tokenBalance});
  final bool signedIn;
  final Map<String, dynamic>? stats;
  final List<dynamic> history;
  final Future<void> Function() onRefresh;
  final int? tokenBalance;

  @override
  Widget build(BuildContext context) {
    if (!signedIn) {
      return const SafeArea(child: Center(child: Padding(padding: EdgeInsets.all(28), child: Text('Sign in to see your quiz scores and learning progress.', textAlign: TextAlign.center, style: TextStyle(color: muted)))));
    }
    final week = _getWeeklyCounts(history);
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 22),
          children: [
            AppPageHeader(tokenBalance: tokenBalance),
            const SizedBox(height: 12),
            const Text('Your progress', style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 2),
            const Text('Keep the streak going.', style: TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600)),
            const SizedBox(height: 9),
            _StreakCard(days: _getStreak(history)),
            const SizedBox(height: 7),
            Row(children: [
              Expanded(child: _SummaryStat(value: '${stats?['totalQuizzes'] ?? 0}', label: 'quiz completed', color: _statBlue)),
              const SizedBox(width: 6),
              Expanded(child: _SummaryStat(value: '${stats?['avgScore'] ?? 0}%', label: 'average score', color: _statPink)),
            ]),
            const SizedBox(height: 8),
            _WeeklyActivity(counts: week, selectedDay: DateTime.now().weekday - 1),
            const SizedBox(height: 10),
            const Text('Recent', style: TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w900)),
            const SizedBox(height: 5),
            if (history.isEmpty)
              Container(padding: const EdgeInsets.all(12), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.3), borderRadius: BorderRadius.circular(10)), child: const Text('Finish your first quiz and it will show up here.', style: TextStyle(color: muted, fontSize: 13)))
            else
              ...history.take(5).map((item) {
                final row = Map<String, dynamic>.from(item as Map);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: _RecentQuizCard(
                    topic: row['topic']?.toString() ?? 'Quiz',
                    score: row['score']?.toString() ?? '0',
                    total: row['totalQuestions']?.toString() ?? '0',
                    date: _shortDate(row['createdAt']),
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      useSafeArea: true,
                      backgroundColor: const Color(0xFFFFF8EC),
                      builder: (_) => _HistorySheet(result: row),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.days});
  final int days;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        decoration: BoxDecoration(color: _streakOrange, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(11)),
        child: Row(children: [
          Container(width: 42, height: 42, decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink), borderRadius: BorderRadius.circular(10)), child: const Icon(Icons.local_fire_department_rounded, color: ink, size: 27)),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('$days day${days == 1 ? '' : 's'} streak', style: const TextStyle(color: ink, fontSize: 19, height: 1, fontWeight: FontWeight.w900)),
            const SizedBox(height: 3),
            const Text('Play today to keep it going.', style: TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w600)),
          ])),
          const Icon(Icons.local_fire_department_rounded, color: Color(0xFFB44225), size: 31),
        ]),
      );
}

class _SummaryStat extends StatelessWidget {
  const _SummaryStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
        decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(color: ink, fontSize: 18, height: 1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(label, style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _WeeklyActivity extends StatelessWidget {
  const _WeeklyActivity({required this.counts, required this.selectedDay});
  final List<int> counts;
  final int selectedDay;

  @override
  Widget build(BuildContext context) {
    final total = counts.fold<int>(0, (sum, count) => sum + count);
    final maxCount = counts.fold<int>(0, (max, count) => count > max ? count : max);
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
      decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(11)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Expanded(child: Text('This week', style: TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w900))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3), decoration: BoxDecoration(color: const Color(0xFFAEF2B0), border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(8)), child: Text('$total quiz${total == 1 ? '' : 'zes'}', style: const TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 5),
        SizedBox(
          height: 100,
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: List.generate(7, (index) {
            final count = counts[index];
            final isFuture = index > selectedDay;
            final isToday = index == selectedDay;
            final barHeight = count == 0 ? 6.0 : 11.0 + (maxCount == 0 ? 0 : count / maxCount * 25);
            return Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Expanded(
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.symmetric(horizontal: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF8EC),
                    border: isFuture ? null : Border.all(color: const Color(0xFF9F9690), width: .7),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: CustomPaint(
                    foregroundPainter: isFuture ? const _DashedBarBorderPainter() : null,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: Container(
                        height: barHeight,
                        decoration: BoxDecoration(
                          color: count > 0 || isToday ? _chartYellow : Colors.transparent,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 3),
              if (isToday)
                Container(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(6)), child: Text(days[index], style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)))
              else
                Text(days[index], style: const TextStyle(color: ink, fontSize: 9, fontWeight: FontWeight.w700)),
            ])));
          })),
        ),
      ]),
    );
  }
}

class _DashedBarBorderPainter extends CustomPainter {
  const _DashedBarBorderPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(5)));
    final paint = Paint()
      ..color = const Color(0xFF9F9690)
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + 3.0).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += 5.0;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBarBorderPainter oldDelegate) => false;
}

class _RecentQuizCard extends StatelessWidget {
  const _RecentQuizCard({required this.topic, required this.score, required this.total, required this.date, required this.onTap});
  final String topic;
  final String score;
  final String total;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(border: Border.all(color: ink, width: 1.3), borderRadius: BorderRadius.circular(10)),
            child: Row(children: [
              Container(width: 36, height: 36, decoration: BoxDecoration(color: _chartYellow, border: Border.all(color: ink), borderRadius: BorderRadius.circular(8)), child: const Icon(Icons.chevron_right_rounded, color: ink, size: 22)),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(topic, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(date, style: const TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600)),
              ])),
              Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6), decoration: BoxDecoration(color: const Color(0xFFAEF2B0), border: Border.all(color: ink, width: .9), borderRadius: BorderRadius.circular(7)), child: Text('$score/$total', style: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w900))),
            ]),
          ),
        ),
      );
}

class _HistorySheet extends StatelessWidget {
  const _HistorySheet({required this.result});
  final Map<String, dynamic> result;

  @override
  Widget build(BuildContext context) {
    final correct = result['correctAnswers'] as List? ?? const [];
    final wrong = result['wrongAnswers'] as List? ?? const [];
    final total = result['totalQuestions'] ?? 0;
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .94,
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 12, 12),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(result['topic']?.toString() ?? 'Quiz', style: const TextStyle(color: ink, fontSize: 23, height: 1.15, fontWeight: FontWeight.w900)),
              const SizedBox(height: 5),
              Text('Score ${result['score'] ?? 0} of $total', style: const TextStyle(color: ink, fontSize: 15, fontWeight: FontWeight.w700)),
            ])),
            IconButton(
              tooltip: 'Close review',
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close_rounded, color: ink, size: 25),
              style: IconButton.styleFrom(backgroundColor: Colors.white, side: const BorderSide(color: ink, width: 1.2), fixedSize: const Size(42, 42)),
            ),
          ]),
        ),
        const Divider(height: 1, color: ink),
        Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 26), children: [
          _HistorySectionTitle(title: 'Correct answers', count: correct.length, color: _statBlue),
          ..._answerRows(correct, true),
          const SizedBox(height: 20),
          _HistorySectionTitle(title: 'Answers to practice', count: wrong.length, color: _statPink),
          ..._answerRows(wrong, false),
        ])),
      ]),
    );
  }
}

class _HistorySectionTitle extends StatelessWidget {
  const _HistorySectionTitle({required this.title, required this.count, required this.color});
  final String title;
  final int count;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 3),
        child: Row(children: [
          Expanded(child: Text(title, style: const TextStyle(color: ink, fontSize: 17, fontWeight: FontWeight.w900))),
          Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4), decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: .9), borderRadius: BorderRadius.circular(20)), child: Text('$count', style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w900))),
        ]),
      );
}

List<Widget> _answerRows(List<dynamic> answers, bool correct) => answers.map((raw) {
      final row = Map<String, dynamic>.from(raw as Map);
      final userAnswer = row['userAnswerText']?.toString() ?? row['userAnswer']?.toString() ?? 'Not attempted';
      final correctAnswer = row['correctAnswerText']?.toString() ?? row['correctAnswer']?.toString() ?? '';
      return Container(margin: const EdgeInsets.only(top: 11), padding: const EdgeInsets.all(16), decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.1), borderRadius: BorderRadius.circular(13)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(row['question']?.toString() ?? 'Question', style: const TextStyle(color: ink, fontSize: 17, height: 1.3, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        _HistoryAnswerLine(label: correct ? 'Your answer is correct' : 'Your answer', value: userAnswer, color: correct ? const Color(0xFF247A37) : const Color(0xFF9B273A)),
        if (!correct) ...[
          const SizedBox(height: 8),
          _HistoryAnswerLine(label: 'Correct answer', value: correctAnswer, color: const Color(0xFF247A37)),
        ],
      ]));
    }).toList();

class _HistoryAnswerLine extends StatelessWidget {
  const _HistoryAnswerLine({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) => Text.rich(TextSpan(
        style: const TextStyle(color: ink, fontSize: 15, height: 1.4),
        children: [
          TextSpan(text: '$label: ', style: TextStyle(color: color, fontWeight: FontWeight.w800)),
          TextSpan(text: value),
        ],
      ));
}

DateTime? _quizDate(dynamic item) {
  final row = Map<String, dynamic>.from(item as Map);
  final parsed = DateTime.tryParse(row['createdAt']?.toString() ?? '');
  return parsed?.toLocal();
}

int _getStreak(List<dynamic> history) {
  final dates = history.map(_quizDate).whereType<DateTime>().map((date) => DateTime(date.year, date.month, date.day)).toSet();
  final today = DateTime.now();
  var day = DateTime(today.year, today.month, today.day);
  if (!dates.contains(day)) day = day.subtract(const Duration(days: 1));
  if (!dates.contains(day)) return 0;
  var streak = 0;
  while (dates.contains(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

List<int> _getWeeklyCounts(List<dynamic> history) {
  final today = DateTime.now();
  final monday = DateTime(today.year, today.month, today.day).subtract(Duration(days: today.weekday - 1));
  final counts = List<int>.filled(7, 0);
  for (final item in history) {
    final date = _quizDate(item);
    if (date == null) continue;
    final quizDay = DateTime(date.year, date.month, date.day);
    final index = quizDay.difference(monday).inDays;
    if (index >= 0 && index < 7) counts[index]++;
  }
  return counts;
}

String _shortDate(dynamic raw) {
  final date = DateTime.tryParse(raw?.toString() ?? '')?.toLocal();
  if (date == null) return '';
  final now = DateTime.now();
  if (date.year == now.year && date.month == now.month && date.day == now.day) return 'Today';
  return '${date.month}/${date.day}';
}

