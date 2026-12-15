import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/place.dart';
import '../services/firebase_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/live_query.dart';
import '../widgets/tiles.dart';
import 'create_echo_screen.dart';
import 'chat_screen.dart';

class DetailsScreen extends StatelessWidget {
  const DetailsScreen(this.place, {super.key});
  final Place place;

  Future<void> _toggle(BuildContext context, bool save) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await FirebaseService.setFavorite(place, save);
    } catch (_) {
      messenger.showSnackBar(
          const SnackBar(content: Text('Could not update favorites.')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(place.name), actions: [
          SizedBox(
            width: 56,
            child: LiveQuery(
              query: FirebaseService.favorites,
              builder: (docs) {
                final saved = docs.any((d) => d['placeId'] == place.id);
                return IconButton(
                  icon: Icon(saved ? Icons.favorite : Icons.favorite_border),
                  onPressed: () => _toggle(context, !saved),
                );
              },
            ),
          ),
        ]),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.edit_note),
          label: const Text('Create an Echo'),
          onPressed: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => CreateEchoScreen(place))),
        ),
        body: ListView(padding: const EdgeInsets.all(12), children: [
          Text('${place.category}, ${place.address}'),
          Text('${place.lat.toStringAsFixed(5)}, ${place.lon.toStringAsFixed(5)}'),
          if (place.info['source'] == 'Community') const Text('Community contributed · Not independently verified'),
          if (place.info['source'] == 'Wikipedia') const Text('Nearby encyclopedia article · Not necessarily a visitor attraction'),
          for (final e in place.info.entries) if (e.key != 'article') Text('${e.key}: ${e.value}'),
          if (place.info['source'] == 'Wikipedia' && place.info['article'] != null)
            OutlinedButton.icon(icon: const Icon(Icons.menu_book), label: const Text('Read on Wikipedia'), onPressed: () async {
              final uri = Uri.tryParse(place.info['article']!);
              if (uri != null && uri.scheme == 'https' && ['ar.wikipedia.org','en.wikipedia.org'].contains(uri.host)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            }),
          if (place.info.isEmpty) const Text('No extra official information.'),
          const SizedBox(height: 12),
          OutlinedButton.icon(icon: const Icon(Icons.forum_outlined), label: const Text('Chat about this place'),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => Scaffold(
              appBar: AppBar(title: const Text('Place discussion')), body: SafeArea(child: ChatScreen(room: 'place_${place.id}', title: place.name)))))),
          const Divider(),
          LiveQuery(
            query: () => FirebaseService.storiesWhere('placeId', place.id),
            builder: (docs) => docs.isEmpty
                ? const EmptyState('No stories yet. Be the first.')
                : Column(
                    children: [for (final d in docs) StoryCard(d.data())]),
          ),
          const SizedBox(height: 80),
        ]),
      );
}
