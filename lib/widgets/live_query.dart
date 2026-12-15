import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'empty_state.dart';

typedef Docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>;

/// Real-time Firestore query with loading, error and retry states.
class LiveQuery extends StatefulWidget {
  const LiveQuery({super.key, required this.query, required this.builder, this.showSyncStatus = false});
  final Stream<QuerySnapshot<Map<String, dynamic>>> Function() query;
  final Widget Function(Docs docs) builder;
  final bool showSyncStatus;

  @override
  State<LiveQuery> createState() => _LiveQueryState();
}

class _LiveQueryState extends State<LiveQuery> {
  late var _stream = widget.query();

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: _stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return EmptyState('Could not load data.',
                onRetry: () => setState(() => _stream = widget.query()));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          // Newest first (sorted here to avoid a Firestore index).
          int time(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
              (d.data()['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
          final content = widget.builder(
              [...snap.data!.docs]..sort((a, b) => time(b) - time(a)));
          if (!widget.showSyncStatus) return content;
          final metadata = snap.data!.metadata;
          return Column(children: [
            if (metadata.isFromCache || metadata.hasPendingWrites)
              Padding(padding: const EdgeInsets.all(8), child: Text(metadata.hasPendingWrites
                  ? 'Changes waiting to sync' : 'Showing cached data')),
            Expanded(child: content),
          ]);
        },
      );
}
