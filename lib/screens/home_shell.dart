import '../widgets/push_setup_button.dart';
import 'package:flutter/material.dart';
import 'discover_screen.dart';
import 'favorites_screen.dart';
import 'private_hub.dart';
import '../services/private_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'profile_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}
class _HomeShellState extends State<HomeShell> {
  int _index = 0;
  final _visited = <int>{0};
  static const _screens = [DiscoverScreen(), FavoritesScreen(), PrivateHub(), ProfileScreen()];
  late final _inbox = PrivateService.inbox();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('EchoSpot'), actions: [const PushSetupButton(), StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: _inbox, builder: (context, s) { final count = s.data?.docs.where((d) => PrivateService.unread(d.data())).length ?? 0; return IconButton(tooltip: 'Notifications', icon: Badge(isLabelVisible: count > 0, label: Text('$count'), child: const Icon(Icons.notifications_outlined)), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const Scaffold(body: SafeArea(child: PrivateHub(notificationsOnly: true)))))); })]),
    body: SafeArea(child: IndexedStack(index: _index, children: [for (var i = 0; i < _screens.length; i++) _visited.contains(i) ? _screens[i] : const SizedBox.shrink()])),
    bottomNavigationBar: NavigationBar(selectedIndex: _index, onDestinationSelected: (i) => setState(() { _index = i; _visited.add(i); }), destinations: const [
      NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore), label: 'Discover'),
      NavigationDestination(icon: Icon(Icons.favorite_border), selectedIcon: Icon(Icons.favorite), label: 'Favorites'),
      NavigationDestination(icon: Icon(Icons.forum_outlined), selectedIcon: Icon(Icons.forum), label: 'Chat'),
      NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
    ]),
  );
}
