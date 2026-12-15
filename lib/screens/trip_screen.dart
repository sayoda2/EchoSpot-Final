import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/place.dart';
import '../providers/places_provider.dart';
import '../widgets/tiles.dart';

class TripScreen extends StatefulWidget {
  const TripScreen(this.places, {super.key});
  final List<Place> places;
  @override
  State<TripScreen> createState() => _TripScreenState();
}
class _TripScreenState extends State<TripScreen> {
  final _excluded = <String>{};
  String? _startId;
  double _between(Place a, Place b) => Geolocator.distanceBetween(a.lat, a.lon, b.lat, b.lon);
  @override
  Widget build(BuildContext context) {
    final provider = context.watch<PlacesProvider>();
    final remaining = widget.places.where((p) => !_excluded.contains(p.id)).toList();
    final ordered = <Place>[];
    if (remaining.isNotEmpty) {
      remaining.sort((a, b) => provider.hasArea ? provider.distance(a).compareTo(provider.distance(b)) : a.name.compareTo(b.name));
      final first = remaining.indexWhere((p) => p.id == _startId);
      ordered.add(remaining.removeAt(first < 0 ? 0 : first));
      while (remaining.isNotEmpty) {
        remaining.sort((a, b) => _between(ordered.last, a).compareTo(_between(ordered.last, b)));
        ordered.add(remaining.removeAt(0));
      }
    }
    double total = 0;
    for (var i = 1; i < ordered.length; i++) { total += _between(ordered[i-1], ordered[i]); }
    return Scaffold(appBar: AppBar(title: const Text('Trip planner')), body: ListView(padding: const EdgeInsets.all(16), children: [
      Text('${ordered.length} stops · ${(total/1000).toStringAsFixed(1)} km', style: Theme.of(context).textTheme.headlineSmall),
      const Text('Estimated straight-line distance between stops only. Not driving directions or a guaranteed shortest route.'),
      const SizedBox(height: 10),
      if (ordered.isNotEmpty) DropdownButtonFormField<String>(initialValue: ordered.first.id, isExpanded: true,
        key: ValueKey(ordered.first.id), decoration: const InputDecoration(labelText: 'First stop'),
        items: [for (final p in ordered) DropdownMenuItem(value: p.id, child: Text(p.name, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => setState(() => _startId = v)),
      const SizedBox(height: 10),
      for (var i = 0; i < ordered.length; i++) Card(child: ListTile(
        leading: CircleAvatar(child: Text('${i+1}')), title: Text(ordered[i].name),
        subtitle: Text(i == 0 ? 'Starting point' : '${(_between(ordered[i-1], ordered[i])/1000).toStringAsFixed(2)} km from previous stop'),
        onTap: () => openPlace(context, ordered[i]), trailing: IconButton(icon: const Icon(Icons.directions_outlined), tooltip: 'Open map',
          onPressed: () async {
            final p = ordered[i];
            final ok = await launchUrl(Uri.https('www.google.com', '/maps/search/', {'api':'1','query':'${p.lat},${p.lon}'}), mode: LaunchMode.externalApplication);
            if (!ok && context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open map.')));
          }))),
      const Divider(), const Text('Choose stops'),
      for (final p in widget.places) CheckboxListTile(title: Text(p.name), value: !_excluded.contains(p.id), onChanged: (v) => setState(() {
        if (v == true) { _excluded.remove(p.id); } else { _excluded.add(p.id); }
      })),
    ]));
  }
}
