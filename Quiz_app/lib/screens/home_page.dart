import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import '../widgets/brand_lockup.dart';
import '../widgets/common_widgets.dart';

const _homeYellow = Color(0xFFFFD43B);
const _homeBlue = Color(0xFF83BFFF);
const _homeGreen = Color(0xFF82D98A);
const _homePink = Color(0xFFFF7FA3);

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.onExplore,
    required this.onProgress,
    required this.onTopic,
    required this.signedIn,
    required this.userName,
    required this.stats,
  });

  final VoidCallback onExplore;
  final VoidCallback onProgress;
  final ValueChanged<String> onTopic;
  final bool signedIn;
  final String? userName;
  final Map<String, dynamic>? stats;

  @override
  Widget build(BuildContext context) {
    final name = userName?.trim().split(' ').first;
    final greetingName = name == null || name.isEmpty ? 'Learner' : name;
    final initial = greetingName[0].toUpperCase();
    final completed = stats?['totalQuizzes'] ?? 0;
    final average = stats?['avgScore'] ?? 0;
    final featureWidth = MediaQuery.sizeOf(context).width * .78;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Row(
            children: [
              const BrandLockup(),
              const Spacer(),
              _NotificationButton(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('You are all caught up.')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Container(
                width: 35,
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _homeYellow,
                  border: Border.all(color: ink, width: 1.5),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(initial, style: const TextStyle(fontWeight: FontWeight.w900)),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hey, $greetingName!', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                    const Text('Ready for a quick quiz?', style: TextStyle(color: muted, fontSize: 9)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          const Text.rich(
            TextSpan(children: [
              TextSpan(text: 'Find your\nnext '),
              TextSpan(text: 'quiz', style: TextStyle(backgroundColor: _homePink, decoration: TextDecoration.underline, decorationThickness: 2)),
            ]),
            style: TextStyle(color: ink, fontSize: 23, height: 1.02, fontWeight: FontWeight.w900, letterSpacing: -.7),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(child: _HomeStat(value: '$completed', label: 'quizzes completed', color: _homeBlue)),
            const SizedBox(width: 7),
            Expanded(child: _HomeStat(value: '$average%', label: 'average score', color: _homeGreen)),
          ]),
          const SizedBox(height: 10),
          SizedBox(
            height: 143,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _FeatureCard(
                  width: featureWidth,
                  color: _homeYellow,
                  eyebrow: 'DAILY BRAIN BOOST',
                  title: 'A few questions.\nA sharper mind.',
                  detail: 'Build a little knowledge every day.',
                  buttonLabel: 'Start exploring',
                  icon: Icons.psychology_alt_rounded,
                  onTap: onExplore,
                ),
                const SizedBox(width: 12),
                _FeatureCard(
                  width: featureWidth,
                  color: _homePink,
                  eyebrow: 'YOUR QUIZ JOURNEY',
                  title: 'See how far\nyou have come.',
                  detail: 'Review your scores and past quizzes.',
                  buttonLabel: 'View progress',
                  icon: Icons.insights_rounded,
                  onTap: onProgress,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SectionTitle(
            title: 'Explore categories',
            action: 'See all',
            onTap: onExplore,
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
                _HomeCategory(
                  icon: Icons.code_rounded,
                  label: 'Technology',
                  color: _homeBlue,
                  onTap: () => onTopic('Technology'),
                ),
                _HomeCategory(
                  icon: Icons.science_outlined,
                  label: 'Science',
                  color: _homeGreen,
                  onTap: () => onTopic('Science'),
                ),
                _HomeCategory(
                  icon: Icons.public_rounded,
                  label: 'History',
                  color: const Color(0xFFFFA15C),
                  onTap: () => onTopic('History'),
                ),
                _HomeCategory(
                  icon: Icons.calculate_outlined,
                  label: 'Math',
                  color: _homeYellow,
                  onTap: () => onTopic('Mathematics'),
                ),
                _HomeCategory(
                  icon: Icons.menu_book_rounded,
                  label: 'Language',
                  color: const Color(0xFFC5A3FF),
                  onTap: () => onTopic('English'),
                ),
            ],
          ),
          const SizedBox(height: 20),
          SectionTitle(
            title: 'Popular quizzes',
            action: 'See all',
            onTap: onExplore,
          ),
          const SizedBox(height: 10),
          Column(
            children: [
                _PopularQuizCard(
                  title: 'JavaScript',
                  detail: '10 questions  |  Beginner',
                  icon: Icons.code_rounded,
                  color: _homeYellow,
                  onTap: () => onTopic('JavaScript'),
                ),
                const SizedBox(height: 10),
                _PopularQuizCard(
                  title: 'The solar system',
                  detail: '10 questions  |  General',
                  icon: Icons.public_rounded,
                  color: _homeBlue,
                  onTap: () => onTopic('The solar system'),
                ),
                const SizedBox(height: 10),
                _PopularQuizCard(
                  title: 'World history',
                  detail: '10 questions  |  General',
                  icon: Icons.account_balance_outlined,
                  color: const Color(0xFFFFA15C),
                  onTap: () => onTopic('World history'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  const _NotificationButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: ink, width: 1.5),
          borderRadius: BorderRadius.circular(9),
        ),
        child: IconButton(
          padding: EdgeInsets.zero,
          onPressed: onTap,
          icon: const Icon(Icons.notifications_none_rounded, size: 19),
          tooltip: 'Notifications',
        ),
      );
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.width,
    required this.color,
    required this.eyebrow,
    required this.title,
    required this.detail,
    required this.buttonLabel,
    required this.icon,
    required this.onTap,
  });

  final double width;
  final Color color;
  final String eyebrow;
  final String title;
  final String detail;
  final String buttonLabel;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: width,
        child: Material(
          color: color,
          borderRadius: BorderRadius.circular(19),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(19),
            child: Ink(
              decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 2), borderRadius: BorderRadius.circular(15)),
              child: Stack(
                children: [
                  Positioned(
                    right: 14,
                    top: 22,
                    child: Icon(
                      icon,
                      size: 76,
                      color: ink.withValues(alpha: .08),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          eyebrow,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 9,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const Spacer(),
                        Text(
                          title,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 15,
                            height: 1.08,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          detail,
                          style: const TextStyle(color: ink, fontSize: 9),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: ink,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            buttonLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _HomeStat extends StatelessWidget {
  const _HomeStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontSize: 15, height: 1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w700)),
        ]),
      );
}

class _HomeCategory extends StatelessWidget {
  const _HomeCategory({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 39,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Column(children: [
            Container(width: 33, height: 33, decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(9)), child: Icon(icon, size: 17, color: ink)),
            const SizedBox(height: 3),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 6, color: ink, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

class _PopularQuizCard extends StatelessWidget {
  const _PopularQuizCard({
    required this.title,
    required this.detail,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String detail;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(16),
          child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ink, width: 1.5),
              ),
              child: Row(
                children: [
                  Container(
                    width: 29,
                    height: 29,
                  decoration: BoxDecoration(
                      color: color,
                      border: Border.all(color: ink),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, color: ink, size: 17),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 9,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          detail,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: ink, fontSize: 7, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    width: 23,
                    height: 23,
                    decoration: const BoxDecoration(color: ink, shape: BoxShape.circle),
                    child: const Icon(Icons.play_arrow_rounded, size: 17, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
