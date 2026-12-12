import 'package:flutter/material.dart';

import '../core/quiz_api.dart';
import '../ads/rewarded_token_card.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';
import '../purchases/go_premium_page.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.signedIn,
    this.isPremium = false,
    required this.userId,
    required this.userName,
    required this.profile,
    required this.stats,
    required this.history,
    required this.onProfileUpdated,
    required this.onAuth,
    required this.onSignOut,
    required this.onDeleteAccount,
    required this.onTokenBalanceChanged,
    required this.onTokenBalanceRefresh,
    this.tokenBalance,
  });

  final bool signedIn;
  final bool isPremium;
  final String? userId;
  final String? userName;
  final Map<String, dynamic>? profile;
  final Map<String, dynamic>? stats;
  final List<dynamic> history;
  final Future<void> Function() onProfileUpdated;
  final VoidCallback onAuth;
  final Future<void> Function() onSignOut;
  final Future<void> Function() onDeleteAccount;
  final ValueChanged<int> onTokenBalanceChanged;
  final Future<void> Function() onTokenBalanceRefresh;
  final int? tokenBalance;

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
          AppPageHeader(
            tokenBalance: tokenBalance ??
                int.tryParse(profile?['tokenBalance']?.toString() ?? ''),
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Expanded(child: Text('Profile', style: TextStyle(color: ink, fontSize: 27, fontWeight: FontWeight.w900))),
          ]),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 15),
            decoration: BoxDecoration(
              color: const Color(0xFFC5A3FF),
              border: Border.all(color: ink, width: 1.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Transform.rotate(angle: -.08, child: Container(width: 52, height: 52, alignment: Alignment.center, decoration: BoxDecoration(color: const Color(0xFFFFD43B), border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(12)), child: Text(signedIn ? initial : '?', style: const TextStyle(color: ink, fontSize: 24, fontWeight: FontWeight.w900)))),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        signedIn ? name : 'Your learning profile',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: ink, fontSize: 16, fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 4),
                      Container(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5), decoration: BoxDecoration(color: ink, borderRadius: BorderRadius.circular(10)), child: Text(signedIn ? (isPremium ? 'Premium learner' : 'Quiz explorer') : 'Guest learner', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w700))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          if (signedIn)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: SizedBox(
                width: double.infinity,
                child: isPremium
                    ? Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: const Color(0xFFFFD43B), border: Border.all(color: ink, width: 1.2), borderRadius: BorderRadius.circular(10)),
                        child: const Row(children: [Icon(Icons.workspace_premium_rounded, color: ink), SizedBox(width: 8), Expanded(child: Text('Premium active · 125 daily tokens · no banner ads', style: TextStyle(color: ink, fontWeight: FontWeight.w800)))]),
                      )
                    : OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const GoPremiumPage())),
                        icon: const Icon(Icons.workspace_premium_rounded),
                        label: const Text('Get Premium · 125 daily tokens · no banner ads'),
                        style: OutlinedButton.styleFrom(foregroundColor: ink, backgroundColor: const Color(0xFFFFD43B), side: const BorderSide(color: ink, width: 1.2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
                      ),
              ),
            ),
          Row(children: [
            Expanded(child: _ProfileStat(value: '${stats?['totalQuizzes'] ?? 0}', label: 'Quizzes', color: const Color(0xFF83BFFF))),
            const SizedBox(width: 7),
            Expanded(child: _ProfileStat(value: '${stats?['avgScore'] ?? 0}%', label: 'Average', color: const Color(0xFFFF85A9))),
            const SizedBox(width: 5),
            Expanded(child: _ProfileStat(value: '$streak', label: 'Day streak', color: const Color(0xFFFFA15C))),
          ]),
          const SizedBox(height: 9),
          RewardedTokenCard(
            userId: userId,
            tokenBalance: tokenBalance,
            onBalanceChanged: onTokenBalanceChanged,
            onRefresh: onTokenBalanceRefresh,
          ),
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
            height: 40,
            child: OutlinedButton.icon(
              onPressed: signedIn ? () => _confirmAccountDeletion(context, onDeleteAccount) : null,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB3261E),
                backgroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFFB3261E), width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.delete_outline_rounded, size: 17),
              label: const Text('Delete account', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
          const SizedBox(height: 7),
          SizedBox(
            height: 38,
            child: OutlinedButton.icon(
              onPressed: signedIn ? onSignOut : onAuth,
              style: OutlinedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFFDB3D4B), side: const BorderSide(color: ink, width: 1.2), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)), padding: const EdgeInsets.symmetric(vertical: 3)),
              icon: Icon(signedIn ? Icons.logout_rounded : Icons.login_rounded, size: 11),
              label: Text(signedIn ? 'Log out' : 'Sign in', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _confirmAccountDeletion(
  BuildContext context,
  Future<void> Function() onDeleteAccount,
) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('Delete your account?'),
      content: const Text('Your account and its data will be scheduled for permanent deletion after 14 days. To cancel and recover your account, sign in again with your password within 14 days. After that, the account and linked quiz data cannot be recovered.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep account')),
        TextButton(onPressed: () => Navigator.pop(dialogContext, true), style: TextButton.styleFrom(foregroundColor: const Color(0xFFB3261E)), child: const Text('Schedule deletion')),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  try {
    await onDeleteAccount();
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(QuizApi.userMessage(error))));
    }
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
            height: 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(children: [
                Container(width: 17, height: 17, decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: .8), borderRadius: BorderRadius.circular(5)), child: Icon(icon, color: ink, size: 11)),
                const SizedBox(width: 6),
                Text(title, style: const TextStyle(color: ink, fontSize: 13, fontWeight: FontWeight.w700)),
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
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
        decoration: BoxDecoration(color: color, border: Border.all(color: ink, width: 1.4), borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(color: ink, fontSize: 17, height: 1, fontWeight: FontWeight.w900)),
          const SizedBox(height: 5),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700)),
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
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();

  bool saving = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> save() async {
    final passwordValue = newPassword.text;
    if (passwordValue.isNotEmpty && passwordValue.length < 6) {
      setState(() => error = 'New password must be at least 6 characters.');
      return;
    }
    if (passwordValue != confirmPassword.text) {
      setState(() => error = 'Passwords do not match.');
      return;
    }

    setState(() {
      saving = true;
      error = null;
    });
    try {
      final updates = <String, dynamic>{
        'name': name.text.trim(),
      };
      if (passwordValue.isNotEmpty) updates['password'] = passwordValue;
      await QuizApi.put('/api/auth/profile', updates);
      await widget.onSaved();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() => error = QuizApi.userMessage(e));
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
                controller: newPassword,
                obscureText: true,
                autofillHints: const [AutofillHints.newPassword],
                decoration: _profileInputDecoration('New password'),
              ),
              const SizedBox(height: 9),
              TextField(
                controller: confirmPassword,
                obscureText: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) {
                  if (!saving) save();
                },
                decoration: _profileInputDecoration('Confirm password'),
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
