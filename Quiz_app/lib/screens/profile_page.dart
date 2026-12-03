import 'package:flutter/material.dart';

import '../core/quiz_api.dart';
import '../theme/app_theme.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.signedIn,
    required this.userName,
    required this.profile,
    required this.stats,
    required this.history,
    required this.onProfileUpdated,
    required this.onAuth,
    required this.onSignOut,
  });

  final bool signedIn;
  final String? userName;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? stats;
  final List<dynamic> history;
  final Future<void> Function() onProfileUpdated;
  final VoidCallback onAuth;
  final Future<void> Function() onSignOut;

  @override
  Widget build(BuildContext context) {
    final profileName = profile?['name']?.toString().trim() ?? '';
    final fallbackName = userName?.trim() ?? '';
    final name = profileName.isNotEmpty
        ? profileName
        : (fallbackName.isNotEmpty ? fallbackName : 'Learner');
    final initial = name[0].toUpperCase();
    final streak = _profileStreak(history);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(6, 8, 6, 22),
        children: [
          Row(children: [
            const Expanded(child: Text('Profile', style: TextStyle(color: ink, fontSize: 21, fontWeight: FontWeight.w900))),
            _ProfileSquareButton(icon: Icons.settings_outlined, onTap: () => _showProfileToast(context, 'Profile settings')),
          ]),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFFC5A3FF),
              border: Border.all(color: ink, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Transform.rotate(angle: -.08, child: Container(width: 43, height: 43, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFFFD43B), border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(11)), child: Text(signedIn ? initial : '?', style: const TextStyle(color: ink, fontSize: 20, fontWeight: FontWeight.w900)))),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        signedIn ? name : 'Your learning profile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(9)), child: Text(signedIn ? 'Quiz explorer' : 'Guest learner', style: const TextStyle(color: Colors.white, fontSize: 6, fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: _ProfileStat(value: '${stats?['totalQuizzes'] ?? 0}', label: 'Quizzes', color: const Color(0xFF83BFFF))),
            const SizedBox(width: 5),
            Expanded(child: _ProfileStat(value: '${stats?['avgScore'] ?? 0}%', label: 'Average', color: const Color(0xFFFF85A9))),
            const SizedBox(width: 5),
            Expanded(child: _ProfileStat(value: '$streak', label: 'Day streak', color: const Color(0xFFFFA15C))),
          ]),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(color: Colors.white, border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(10)),
            child: Column(children: [
              _ProfileAction(icon: Icons.edit_outlined, title: 'Edit profile', color: const Color(0xFFFFD43B), onTap: () => showDialog<void>(context: context, builder: (_) => _EditProfileDialog(profile: profile ?? {}, onSaved: onProfileUpdated))),
              const Divider(height: 1, indent: 34, endIndent: 7),
              _ProfileAction(icon: Icons.notifications_none_rounded, title: 'Notifications', color: const Color(0xFF82D98A), onTap: () => _showProfileToast(context, 'You are all caught up.')),
              const Divider(height: 1, indent: 34, endIndent: 7),
              _ProfileAction(icon: Icons.help_outline_rounded, title: 'Help & support', color: const Color(0xFFFF85A9), onTap: () => _showHelp(context)),
            ]),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 29,
            child: OutlinedButton.icon(
              onPressed: signedIn ? onSignOut : onAuth,
              style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFDB3D4B), side: const BorderSide(color: ink, width: 1.2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 3)),
              icon: Icon(signedIn ? Icons.logout_rounded : Icons.login_rounded, size: 11),
              label: Text(signedIn ? 'Log out' : 'Sign in', style: const TextStyle(fontSize: 8, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileAction extends StatelessWidget {
  const _ProfileAction({
    required this.icon,
    required this.title,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: 30,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                Container(width: 17, height: 17, decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(5)), child: Icon(icon, color: ink, size: 11)),
                const SizedBox(width: 6),
                Text(title, style: const TextStyle(color: ink, fontSize: 8, fontWeight: FontWeight.w700)),
                const Spacer(),
                const Icon(Icons.chevron_right_rounded, color: ink, size: 13),
              ]),
            ),
          ),
        ),
      );
}

class _ProfileSquareButton extends StatelessWidget {
  const _ProfileSquareButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          child: Container(width: 25, height: 25, decoration: BoxDecoration(border: Border.all(color: ink, width: 1), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: ink, size: 14)),
        ),
      );
}

class _ProfileStat extends StatelessWidget {
  const _ProfileStat({required this.value, required this.label, required this.color});
  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
        decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(9)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(color: ink, fontSize: 12, height: 1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 3),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 6, fontWeight: FontWeight.w700)),
        ]),
      );
}

int _profileStreak(List<dynamic> history) {
  final days = history.map((item) {
    final row = Map<String, dynamic>.from(item as Map);
    final date = DateTime.tryParse(row['createdAt']?.toString() ?? '')?.toLocal();
    return date == null ? null : DateTime(date.year, date.month, date.day);
  }).whereType<DateTime>().toSet();
  final now = DateTime.now();
  var day = DateTime(now.year, now.month, now.day);
  if (!days.contains(day)) day = day.subtract(const Duration(days: 1));
  if (!days.contains(day)) return 0;
  var streak = 0;
  while (days.contains(day)) {
    streak++;
    day = day.subtract(const Duration(days: 1));
  }
  return streak;
}

void _showProfileToast(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(message, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700)),
    backgroundColor: ink,
    behavior: SnackBarBehavior.floating,
    margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10), side: const BorderSide(color: Color(0xFFFFD43B), width: 1)),
  ));
}

void _showHelp(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: const Color(0xFFFFF8EC),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: ink, width: 1.4)),
      title: const Row(children: [
        Icon(Icons.help_outline_rounded, color: Color(0xFFFF85A9), size: 20),
        SizedBox(width: 7),
        Text('Help & support', style: TextStyle(color: ink, fontWeight: FontWeight.w900)),
      ]),
      content: const Text('Choose a topic to generate a quiz. You can review saved results from the Progress page.', style: TextStyle(color: ink, height: 1.4)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(backgroundColor: const Color(0xFFFFD43B), foregroundColor: ink, side: const BorderSide(color: ink), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
          child: const Text('Got it', style: TextStyle(fontWeight: FontWeight.w800)),
        ),
      ],
    ),
  );
}

class _EditProfileDialog extends StatefulWidget {
  const _EditProfileDialog({required this.profile, required this.onSaved});

  final Map<String, dynamic> profile;
  final Future<void> Function() onSaved;

  @override
  State<_EditProfileDialog> createState() => _EditProfileDialogState();
}

class _EditProfileDialogState extends State<_EditProfileDialog> {
  late final name = TextEditingController(
    text: widget.profile['name']?.toString() ?? '',
  );
  late final phone = TextEditingController(
    text: widget.profile['phone']?.toString() ?? '',
  );
  late final location = TextEditingController(
    text: widget.profile['location']?.toString() ?? '',
  );

  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    location.dispose();
    super.dispose();
  }

  Future<void> save() async {
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await QuizApi.put('/api/auth/profile', {
        'name': name.text.trim(),
        'phone': phone.text.trim(),
        'location': location.text.trim(),
      });
      await widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFFFFF8EC),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: ink, width: 1.4),
        ),
        title: const Row(children: [
          Icon(Icons.edit_outlined, color: Color(0xFFB48AFF), size: 20),
          SizedBox(width: 7),
          Text('Edit profile', style: TextStyle(color: ink, fontWeight: FontWeight.w900)),
        ]),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: name,
                decoration: _profileInputDecoration('Name'),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: phone,
                keyboardType: TextInputType.phone,
                decoration: _profileInputDecoration('Phone'),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: location,
                decoration: _profileInputDecoration('Location'),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    error!,
                    style: const TextStyle(color: Color(0xFFB42318)),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: saving ? null : () => Navigator.pop(context),
            style: TextButton.styleFrom(
              foregroundColor: ink,
              side: const BorderSide(color: ink, width: 1),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          FilledButton(
            onPressed: saving ? null : save,
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFFFD43B),
              foregroundColor: ink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text(saving ? 'Saving...' : 'Save', style: const TextStyle(fontWeight: FontWeight.w900)),
          ),
        ],
      );
}

InputDecoration _profileInputDecoration(String label) => InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w600),
      floatingLabelStyle: const TextStyle(color: ink, fontSize: 12, fontWeight: FontWeight.w800),
      isDense: true,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: ink, width: .9),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(9),
        borderSide: const BorderSide(color: Color(0xFFB48AFF), width: 1.5),
      ),
    );
