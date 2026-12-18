import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/private_service.dart';
import 'chat_screen.dart';
import 'private_thread.dart';

class PrivateHub extends StatefulWidget {
  const PrivateHub({super.key, this.notificationsOnly = false});
  final bool notificationsOnly;
  @override State<PrivateHub> createState() => _PrivateHubState();
}
class _PrivateHubState extends State<PrivateHub> {
  String search = '';
  late final inbox = PrivateService.inbox();
  void notice(String text) { if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text))); }
  void thread(String id, String peer) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => PrivateThread(roomId: id, peer: peer)));
  Future<void> open(String peer) async { try { final id = await PrivateService.open(peer); if (mounted) thread(id, peer); } catch (_) { notice('Could not open chat. Check connection and rules.'); } }
  @override Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text(widget.notificationsOnly ? 'Notifications' : 'Messages', style: Theme.of(context).textTheme.headlineMedium),
    if (!widget.notificationsOnly) ...[
      Card(child: ListTile(leading: const Icon(Icons.groups), title: const Text('Community chat'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(appBar: AppBar(title: const Text('Community')), body: const SafeArea(child: ChatScreen())))))),
      const SizedBox(height: 10), const Text('Private conversations'),
    ],
    StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: inbox, builder: (context,s) {
      if (s.hasError) return const Text('Inbox unavailable. Check Firestore rules.');
      if (!s.hasData) return const LinearProgressIndicator();
      final docs = s.data!.docs.where((d) => !widget.notificationsOnly || PrivateService.unread(d.data())).toList();
      docs.sort((a,b) => ((b.data()['lastAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0).compareTo((a.data()['lastAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0));
      if (docs.isEmpty) return Padding(padding: const EdgeInsets.all(12), child: Text(widget.notificationsOnly ? 'No unread messages' : 'No conversations yet. Choose a person below.'));
      return Column(children: docs.map((d) { final data=d.data(); final peer=PrivateService.other(data); return Card(child: ListTile(leading: const Icon(Icons.person), title: PeerName(uid: peer), subtitle: Text(data['lastText'] as String? ?? '', maxLines: 1, overflow: TextOverflow.ellipsis), trailing: PrivateService.unread(data) ? const Icon(Icons.circle, color: Colors.amber, size: 12) : const Icon(Icons.chevron_right), onTap: () => thread(d.id,peer))); }).toList());
    }),
    if (!widget.notificationsOnly) ...[
      const Divider(), const Text('Find people'),
      const Text('Join the directory to let signed-in users find your username. Your email stays private.'),
      Wrap(spacing: 8, children: [OutlinedButton(onPressed: () async {try {await PrivateService.publish(); notice('You are now discoverable.');} catch (_) {notice('Could not enable discovery.');}}, child: const Text('Enable discovery')), TextButton(onPressed: () async {try {await PrivateService.db.collection('chatDirectory').doc(PrivateService.uid).delete(); notice('Discovery disabled.');} catch (_) {notice('Could not disable discovery.');}}, child: const Text('Hide me'))]),
      TextField(onChanged: (v) => setState(() => search=v.trim().toLowerCase()), decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search username')),
      StreamBuilder<QuerySnapshot<Map<String,dynamic>>>(stream: PrivateService.db.collection('chatDirectory').limit(100).snapshots(), builder: (context,s) {
        if (s.hasError) return const Text('Directory unavailable.'); if (!s.hasData) return const LinearProgressIndicator();
        final docs=s.data!.docs.where((d) => d.id != PrivateService.uid && (d.data()['username'] as String? ?? '').toLowerCase().contains(search));
        if (docs.isEmpty) return const Padding(padding: EdgeInsets.all(12),child: Text('No people found. Ask your friend to enable discovery.'));
        return Column(children: docs.map((d)=>ListTile(leading: const CircleAvatar(child: Icon(Icons.person)), title: Text(d.data()['username'] as String? ?? 'Explorer'), trailing: const Icon(Icons.chat_bubble_outline), onTap: ()=>open(d.id))).toList());
      }),
    ],
  ]);
}
class PeerName extends StatelessWidget {
  const PeerName({super.key, required this.uid}); final String uid;
  @override Widget build(BuildContext context) => StreamBuilder<DocumentSnapshot<Map<String,dynamic>>>(stream: PrivateService.db.collection('chatDirectory').doc(uid).snapshots(), builder: (_,s)=>Text(s.data?.data()?['username'] as String? ?? 'Private contact'));
}
