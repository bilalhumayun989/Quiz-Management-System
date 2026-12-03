import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

const _topicBlue = Color(0xFF83BFFF);
const _topicGreen = Color(0xFF82D98A);
const _topicOrange = Color(0xFFFFA15C);
const _topicYellow = Color(0xFFFFD43B);
const _topicPurple = Color(0xFFC5A3FF);

class TopicListPage extends StatefulWidget {
  const TopicListPage({super.key, required this.onTopic});
  final ValueChanged<String> onTopic;

  @override
  State<TopicListPage> createState() => _TopicListPageState();
}

class _TopicListPageState extends State<TopicListPage> {
  final search = TextEditingController();
  final customTopic = TextEditingController();
  String query = '';
  String selectedFilter = 'All';

  static const topics = [
    (title: 'Technology', description: 'Code, apps & the web', icon: Icons.code_rounded, color: _topicBlue, tags: ['Popular', 'Beginner']),
    (title: 'Science', description: 'Atoms to galaxies', icon: Icons.science_outlined, color: _topicGreen, tags: ['Popular', 'New']),
    (title: 'History', description: 'People, places & events', icon: Icons.public_rounded, color: _topicOrange, tags: ['Popular']),
    (title: 'Math', description: 'Numbers & logic', icon: Icons.calculate_outlined, color: _topicYellow, tags: ['Beginner', 'New']),
    (title: 'Language', description: 'Words & grammar', icon: Icons.menu_book_rounded, color: _topicPurple, tags: ['New']),
  ];

  static const filters = ['All', 'Popular', 'New', 'Beginner'];

  @override
  void dispose() {
    search.dispose();
    customTopic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = topics.where((item) {
      final matchesQuery = '${item.title} ${item.description}'.toLowerCase().contains(query.toLowerCase());
      final matchesFilter = selectedFilter == 'All' || item.tags.contains(selectedFilter);
      return matchesQuery && matchesFilter;
    }).toList();
    final width = MediaQuery.sizeOf(context).width;
    final sidePadding = width < 360 ? 9.0 : 14.0;
    const gap = 8.0;
    final cardWidth = (width - sidePadding * 2 - gap) / 2;

    return SafeArea(
      child: ListView(
        padding: EdgeInsets.fromLTRB(sidePadding, 10, sidePadding, 22),
        children: [
          const Text('Explore', style: TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          const Text('Pick a topic. Play a quiz.', style: TextStyle(color: ink, fontSize: 8, fontWeight: FontWeight.w600)),
          const SizedBox(height: 9),
          Container(
            height: 33,
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(11)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(width: 8),
                const Icon(Icons.search_rounded, color: ink, size: 14),
                const SizedBox(width: 5),
                Expanded(
                  child: TextField(
                    controller: search,
                    onChanged: (value) => setState(() => query = value),
                    textAlignVertical: TextAlignVertical.center,
                    style: const TextStyle(fontSize: 9, height: 1, color: ink),
                    decoration: const InputDecoration.collapsed(
                      hintText: 'Search quizzes',
                      hintStyle: TextStyle(fontSize: 9, height: 1, color: ink),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
          const SizedBox(height: 7),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final filter in filters) ...[
                _ExploreFilterChip(label: filter, selected: selectedFilter == filter, onTap: () => setState(() => selectedFilter = filter)),
                const SizedBox(width: 5),
              ],
            ]),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: gap,
            runSpacing: 7,
            children: [
              for (final item in shown)
                _ExploreTopicCard(
                  width: item.title == 'Language' ? width - sidePadding * 2 : cardWidth,
                  title: item.title,
                  description: item.description,
                  icon: item.icon,
                  color: item.color,
                  onTap: () => widget.onTopic(item.title),
                ),
            ],
          ),
          if (shown.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 26), child: Center(child: Text('No topics found. Try another search or filter.', textAlign: TextAlign.center, style: TextStyle(color: muted, fontSize: 11)))),
          const SizedBox(height: 13),
          Row(children: [
            Expanded(
              child: SizedBox(
                height: 34,
                child: TextField(
                  controller: customTopic,
                  textInputAction: TextInputAction.done,
                  onSubmitted: _openCustomTopic,
                  style: const TextStyle(fontSize: 9),
                  decoration: InputDecoration(
                    hintText: 'Or enter any topic',
                    hintStyle: const TextStyle(fontSize: 9),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 9),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: ink)),
                    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: ink)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            SizedBox(
              height: 34,
              child: FilledButton(
                onPressed: () => _openCustomTopic(customTopic.text),
                style: FilledButton.styleFrom(backgroundColor: ink, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 11)),
                child: const Text('Go', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800)),
              ),
            ),
          ]),
        ],
      ),
    );
  }

  void _openCustomTopic(String value) {
    final topic = value.trim();
    if (topic.isNotEmpty) widget.onTopic(topic);
  }
}

class _ExploreFilterChip extends StatelessWidget {
  const _ExploreFilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: selected ? ink : Colors.white, border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(14)),
          child: Text(label, style: TextStyle(color: selected ? Colors.white : ink, fontSize: 8, fontWeight: FontWeight.w700)),
        ),
      );
}

class _ExploreTopicCard extends StatelessWidget {
  const _ExploreTopicCard({required this.width, required this.title, required this.description, required this.icon, required this.color, required this.onTap});
  final double width;
  final String title;
  final String description;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: width,
            height: 70,
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(border: Border.all(color: ink, width: 1.5), borderRadius: BorderRadius.circular(12)),
            child: Stack(children: [
              Align(alignment: Alignment.topLeft, child: Container(width: 22, height: 22, decoration: BoxDecoration(color: Colors.white.withValues(alpha: .9), border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(6)), child: Icon(icon, size: 14, color: ink))),
              Align(alignment: Alignment.topRight, child: Container(width: 15, height: 15, decoration: const BoxDecoration(color: ink, shape: BoxShape.circle), child: const Icon(Icons.arrow_outward_rounded, size: 9, color: Colors.white))),
              Align(alignment: Alignment.bottomLeft, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(color: ink, fontSize: 10, fontWeight: FontWeight.w900)),
                Text(description, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 6, fontWeight: FontWeight.w600)),
              ])),
            ]),
          ),
        ),
      );
}
