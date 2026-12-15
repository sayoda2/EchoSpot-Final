import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/chat_message.dart';
import '../services/chat_service.dart';
import '../services/firebase_service.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, this.room = 'community', this.title = 'Community chat'});
  final String room, title;
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  late var _stream = ChatService.watch(widget.room);
  @override
  void dispose() { _text.dispose(); super.dispose(); }
  void _notice(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }
  Future<void> _send() async {
    final text = _text.text.trim();
    if (text.isEmpty || text.length > 1000) return;
    _text.clear();
    try { await ChatService.send(widget.room, text); }
    catch (_) {
      if (!mounted) return;
      if (_text.text.isEmpty) _text.text = text;
      _notice('Message not accepted. Check connection and rules, then retry.');
    }
  }
  Future<void> _read(ChatMessage m) async {
    try { await ChatService.markRead(widget.room, m.id); }
    catch (_) { _notice('Could not confirm reading. Try again.'); }
  }
  @override
  Widget build(BuildContext context) {
    final uid = FirebaseService.user.uid;
    final colors = Theme.of(context).colorScheme;
    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Row(children: [
        const CircleAvatar(child: Icon(Icons.forum_outlined)), const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleLarge),
          const Text('Group chat · visible to signed-in users', style: TextStyle(fontSize: 12)),
        ])),
      ])),
      const Divider(height: 1),
      Expanded(child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _stream, builder: (context, snap) {
          if (snap.hasError) return Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Chat unavailable. Check connection or permissions.'),
            TextButton(onPressed: () => setState(() => _stream = ChatService.watch(widget.room)), child: const Text('Retry')),
          ]));
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final data = snap.data!;
          final messages = data.docs.map((d) => ChatMessage.fromJson(d.id, d.data(), d.metadata.hasPendingWrites)).toList();
          return Column(children: [
            if (data.metadata.isFromCache) const Padding(padding: EdgeInsets.all(8), child: Text('Cached messages · waiting for live sync')),
            Expanded(child: messages.isEmpty ? const Center(child: Text('Start the conversation.')) : ListView.builder(
              reverse: true, padding: const EdgeInsets.all(12), itemCount: messages.length,
              itemBuilder: (context, i) {
                final m = messages[i]; final mine = m.uid == uid;
                final read = m.readBy.contains(uid);
                final time = m.time == null ? '' : TimeOfDay.fromDateTime(m.time!).format(context);
                return Align(alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 320), child: Card(
                    color: mine ? colors.primaryContainer : colors.surfaceContainerHighest,
                    child: Padding(padding: const EdgeInsets.all(12), child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                        Text(mine ? 'You' : m.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 5), Text(m.text), const SizedBox(height: 5),
                        Text([if (time.isNotEmpty) time, if (mine) m.pending ? 'Sending…' : m.readBy.isEmpty ? 'Synced' : 'Read by ${m.readBy.length}'].join(' · '), style: const TextStyle(fontSize: 11)),
                        if (!mine) read ? const Text('Read confirmed', style: TextStyle(fontSize: 11)) : TextButton.icon(
                          onPressed: m.pending ? null : () => _read(m), icon: const Icon(Icons.done_all, size: 17), label: const Text('Mark read')),
                      ],
                    )),
                  )));
              },
            )),
          ]);
        },
      )),
      SafeArea(top: false, child: Padding(padding: const EdgeInsets.all(10), child: Row(children: [
        Expanded(child: TextField(controller: _text, maxLength: 1000, minLines: 1, maxLines: 3,
          decoration: const InputDecoration(hintText: 'Write a message…', counterText: ''))),
        IconButton.filled(onPressed: _send, tooltip: 'Send', icon: const Icon(Icons.send_rounded)),
      ]))),
    ]);
  }
}
