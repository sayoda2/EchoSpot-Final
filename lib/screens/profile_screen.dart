import '../services/push_service.dart';
import 'package:flutter/material.dart';
import '../services/firebase_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/live_query.dart';
import '../widgets/tiles.dart';
import 'favorites_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});
  void _open(BuildContext context, String title, Widget child) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: Text(title)), body: SafeArea(child: child))));
  Future<void> _logout(BuildContext context) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Log out?'), content: const Text('You can log back in any time.'), actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Log out')),
      ]));
    if (ok == true && context.mounted) { await PushService.beforeLogout(); await FirebaseService.auth.signOut(); }
  }
  @override
  Widget build(BuildContext context) => StreamBuilder(stream: FirebaseService.auth.userChanges(), builder: (context, snap) {
    final u = FirebaseService.auth.currentUser;
    if (u == null) return const SizedBox.shrink();
    final name = FirebaseService.username;
    final theme = Theme.of(context);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('My profile', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
        CircleAvatar(radius: 34, backgroundColor: theme.colorScheme.primaryContainer,
          child: const Icon(Icons.person_outline, size: 36)),
        const SizedBox(height: 12), Text(name, style: theme.textTheme.titleLarge),
        Text(u.email ?? '', textAlign: TextAlign.center),
        const SizedBox(height: 10), const Text('EchoSpot explorer', style: TextStyle(color: Colors.amber)),
      ]))),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(child: LiveQuery(query: () => FirebaseService.storiesWhere('userId', u.uid), builder: (docs) => _stat(context, Icons.auto_stories_outlined, '${docs.length}', 'My echoes'))),
        Expanded(child: LiveQuery(query: FirebaseService.favorites, builder: (docs) => _stat(context, Icons.favorite_border, '${docs.length}', 'Saved places'))),
      ]),
      const SizedBox(height: 18), Text('Your activity', style: theme.textTheme.titleMedium),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.auto_stories_outlined), title: const Text('My stories'), subtitle: const Text('View and manage your echoes'), trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, 'My stories', const _MyStories())),
        const Divider(height: 1), ListTile(leading: const Icon(Icons.favorite_border), title: const Text('Favorites & trip planner'), subtitle: const Text('Saved places and visit plans'), trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, 'Saved places', const FavoritesScreen())),
      ])),
      const SizedBox(height: 18), Text('Account & settings', style: theme.textTheme.titleMedium),
      Card(child: Column(children: [
        ListTile(leading: const Icon(Icons.manage_accounts_outlined), title: const Text('Account information'), subtitle: const Text('Username and email'), trailing: const Icon(Icons.chevron_right),
          onTap: () => _open(context, 'Account information', ListView(children: [ListTile(title: const Text('Username'), subtitle: Text(name)), ListTile(title: const Text('Email'), subtitle: Text(u.email ?? '')), ListTile(title: const Text('Email verification'), subtitle: Text(u.emailVerified ? 'Verified' : 'Not verified'))]))),
        const Divider(height: 1), ListTile(leading: const Icon(Icons.lock_reset), title: const Text('Reset password'), onTap: () async {
          final email = u.email; if (email == null) return;
          final messenger = ScaffoldMessenger.of(context);
          try { await FirebaseService.auth.sendPasswordResetEmail(email: email); messenger.showSnackBar(const SnackBar(content: Text('Check your email for a password reset link.'))); }
          catch (_) { messenger.showSnackBar(const SnackBar(content: Text('Could not send reset email.'))); }
        }),
        const Divider(height: 1), ListTile(leading: const Icon(Icons.info_outline), title: const Text('About & privacy'), trailing: const Icon(Icons.chevron_right), onTap: () => _open(context, 'About EchoSpot', const Padding(padding: EdgeInsets.all(20), child: Text('EchoSpot · Discover the stories behind places.\n\nNearby search sends approximate coordinates to Geoapify. Stories and group chat are visible to signed-in users. Favorites are private to your account. Previously loaded Firestore data may be cached on this device.\n\nMap data © OpenStreetMap contributors. Powered by Geoapify.')))),
        const Divider(height: 1), ListTile(leading: const Icon(Icons.logout), title: const Text('Log out'), onTap: () => _logout(context)),
      ])),
    ]);
  });
  Widget _stat(BuildContext context, IconData icon, String n, String label) => Card(child: Padding(padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8), child: Column(children: [
    Icon(icon, color: Colors.amber), const SizedBox(height: 5), Text(n, style: Theme.of(context).textTheme.headlineSmall), Text(label, textAlign: TextAlign.center),
  ])));
}
class _MyStories extends StatelessWidget {
  const _MyStories();
  @override
  Widget build(BuildContext context) => LiveQuery(query: () => FirebaseService.storiesWhere('userId', FirebaseService.user.uid), builder: (docs) => docs.isEmpty
    ? const EmptyState('No stories yet. Create an Echo from a place.')
    : ListView(padding: const EdgeInsets.all(12), children: [for (final d in docs) Column(children: [
      StoryCard(d.data()), Align(alignment: Alignment.centerRight, child: TextButton.icon(icon: const Icon(Icons.delete_outline), label: const Text('Delete story'), onPressed: () async {
        final yes = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Delete this story?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')), TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete'))]));
        if (yes != true || !context.mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        try { await d.reference.delete(); } catch (_) { messenger.showSnackBar(const SnackBar(content: Text('Could not delete story.'))); }
      })),
    ])]));
}
