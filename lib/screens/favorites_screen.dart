import 'package:flutter/material.dart';
import '../models/place.dart';
import '../services/firebase_service.dart';
import '../widgets/live_query.dart';
import '../widgets/empty_state.dart';
import '../widgets/tiles.dart';
import 'trip_screen.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Favorites', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
      const Text('Your saved places, all in one spot.'),
    ])),
    Expanded(child: LiveQuery(query: FirebaseService.favorites, showSyncStatus: true, builder: (docs) {
      final places = docs.map((d) => Place.fromMap(d.data())).toList();
      if (places.isEmpty) return const EmptyState('No favorites yet. Open a place and tap its heart.');
      return ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 20), children: [
        Card(child: ListTile(leading: const Icon(Icons.route, color: Colors.amber),
          title: const Text('Plan a trip'), subtitle: Text('${places.length} saved places'), trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TripScreen(places))))),
        for (final p in places) PlaceCard(p, trailing: IconButton(icon: const Icon(Icons.favorite, color: Colors.amber),
          tooltip: 'Remove favorite', onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            try { await FirebaseService.setFavorite(p, false); }
            catch (_) { messenger.showSnackBar(const SnackBar(content: Text('Could not remove favorite.'))); }
          })),
      ]);
    })),
  ]);
}
