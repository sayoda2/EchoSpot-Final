import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/place.dart';
import '../providers/places_provider.dart';
import '../widgets/tiles.dart';
import 'add_place_screen.dart';

class DiscoverScreen extends StatefulWidget {
  const DiscoverScreen({super.key});
  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _city = TextEditingController();
  final _search = TextEditingController();
  bool _changing = false;
  @override
  void dispose() { _city.dispose(); _search.dispose(); super.dispose(); }

  IconData _icon(String c) => switch (c) {
    'Historical' => Icons.account_balance_outlined,
    'Park' => Icons.park_outlined,
    'Restaurant' => Icons.restaurant_outlined,
    'Attraction' => Icons.attractions_outlined,
    'Cafe' => Icons.local_cafe_outlined,
    'Wikipedia' => Icons.menu_book_outlined,
    'Community' => Icons.groups_outlined,
    _ => Icons.grid_view_rounded,
  };

  Future<void> _select(PlacesProvider s, {bool gps = false}) async {
    FocusScope.of(context).unfocus();
    final work = gps ? s.useLocation() : s.chooseCity(_city.text);
    await work;
    if (!mounted || s.locationError != null || !s.hasArea) return;
    _search.clear();
    setState(() => _changing = false);
  }

  Future<void> _mystery(List<Place> list) async {
    final p = list[Random().nextInt(list.length)];
    final reveal = Future<void>.delayed(const Duration(milliseconds: 900));
    await showDialog<void>(context: context, builder: (ctx) => FutureBuilder<void>(
      future: reveal,
      builder: (context, snapshot) {
        final ready = snapshot.connectionState == ConnectionState.done;
        return AlertDialog(
          icon: const Icon(Icons.casino_outlined, size: 48),
          title: Text(ready ? 'Your Mystery Spot' : 'Finding a surprise…'),
          content: ready ? Text('${p.name}\n${p.category}')
              : const LinearProgressIndicator(),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
            if (ready) TextButton(onPressed: () {
              Navigator.pop(ctx);
              if (mounted) openPlace(this.context, p);
            }, child: const Text('Explore'))],
        );
      },
    ));
  }

  Widget _location(PlacesProvider s) => Center(child: SingleChildScrollView(
    padding: const EdgeInsets.all(24), child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 460), child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('ECHOSPOT', style: TextStyle(color: Colors.amber, letterSpacing: 4)),
          const SizedBox(height: 24),
          const Icon(Icons.location_on_outlined, color: Colors.amber, size: 84),
          const SizedBox(height: 16),
          Text('Where are you?', textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Discover interesting places close to you. GPS is optional.', textAlign: TextAlign.center),
          const SizedBox(height: 22),
          FilledButton.icon(onPressed: s.busy ? null : () => _select(s, gps: true),
            icon: const Icon(Icons.my_location), label: const Text('Use my location')),
          const SizedBox(height: 12),
          const Text('Or choose a city', textAlign: TextAlign.center),
          const SizedBox(height: 10),
          TextField(controller: _city, enabled: !s.busy, textInputAction: TextInputAction.search,
            onSubmitted: (_) => _select(s), decoration: const InputDecoration(
              prefixIcon: Icon(Icons.location_city), hintText: 'Egyptian city / المدينة (كفر الدوار)')),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: s.busy ? null : () => _select(s), child: const Text('Find nearby places')),
          if (s.busy) ...[const SizedBox(height: 16), const LinearProgressIndicator(),
            const SizedBox(height: 8), Text(s.locating ? 'Finding location…' : 'Loading nearby places…', textAlign: TextAlign.center)],
          if (s.locationError != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(s.locationError!, textAlign: TextAlign.center)),
          if (s.hasArea && !s.busy) TextButton(onPressed: () => setState(() => _changing = false), child: const Text('Back to places')),
          const SizedBox(height: 12),
          const Text('An approximate search area is sent to Geoapify and Wikipedia. City search covers Egypt.', textAlign: TextAlign.center, style: TextStyle(fontSize: 12)),
        ],
      ),
    ),
  ));

  @override
  Widget build(BuildContext context) {
    final s = context.watch<PlacesProvider>();
    if (!s.hasArea || _changing) return _location(s);
    final list = s.places;
    final theme = Theme.of(context);
    return Column(children: [
      Expanded(child: RefreshIndicator(onRefresh: () => s.load(refresh: true),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
          physics: const AlwaysScrollableScrollPhysics(), children: [
          Row(children: [
            const Icon(Icons.location_on, color: Colors.amber), const SizedBox(width: 8),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('EXPLORING NEAR', style: TextStyle(fontSize: 10, letterSpacing: 2)),
              Text(s.area!, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.bold))])),
            TextButton.icon(onPressed: s.busy ? null : () => setState(() => _changing = true),
              icon: const Icon(Icons.swap_horiz), label: const Text('Change')),
          ]),
          Text(s.centerLabel, style: theme.textTheme.bodySmall),
          const SizedBox(height: 12),
          Text('Explore nearby', style: theme.textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
          const Text('Find a new story around you.'), const SizedBox(height: 14),
          TextField(controller: _search, onChanged: (v) => s.filter(search: v),
            decoration: InputDecoration(hintText: 'Search nearby places', prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(onPressed: () { _search.clear(); s.filter(search: ''); }, icon: const Icon(Icons.clear)))),
          const SizedBox(height: 12),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final c in ['All', 'Historical', 'Park', 'Restaurant', 'Cafe', 'Attraction', 'Wikipedia', 'Community'])
              Padding(padding: const EdgeInsets.only(right: 6), child: ChoiceChip(
                avatar: Icon(_icon(c), size: 17), label: Text(c), selected: s.category == c,
                onSelected: (_) => s.filter(category: c))),
          ])),
          const SizedBox(height: 10),
          Card(color: const Color(0xFF41321E), child: ListTile(
            leading: const Icon(Icons.casino, color: Colors.amber, size: 32),
            title: const Text('Mystery Spot', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Let us surprise you'), trailing: const Icon(Icons.chevron_right),
            enabled: list.isNotEmpty && !s.busy, onTap: () => _mystery(list))),
          const SizedBox(height: 10),
          OutlinedButton.icon(onPressed: s.busy ? null : () async {
            final p = await Navigator.push<Place>(context, MaterialPageRoute(builder: (_) => const AddPlaceScreen()));
            if (!mounted || p == null) return;
            _search.clear(); s.addLocal(p);
            ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(
              s.distance(p) <= s.radius ? 'Public place added.' : 'Public place added outside the selected search radius.')));
          }, icon: const Icon(Icons.add_location_alt_outlined), label: const Text('Add a place')),
          Row(children: [Expanded(child: Text('Nearest places', style: theme.textTheme.titleLarge)),
            DropdownButton<int>(value: s.radius, onChanged: s.busy ? null : (v) { if (v != null) s.changeRadius(v); },
              items: [for (final r in [1000,3000,5000,10000]) DropdownMenuItem(value: r, child: Text('${r ~/ 1000} km'))])]),
          if (s.loading) ...[const LinearProgressIndicator(), const SizedBox(height: 10), const Text('Searching nearby…')],
          if (s.notice != null) Card(child: ListTile(title: Text(s.notice!), trailing: TextButton(onPressed: s.busy ? null : () => s.load(refresh: true), child: const Text('Retry')))),
          if (s.error != null && s.notice == null) Card(child: ListTile(title: Text(s.error!),
            trailing: TextButton(onPressed: s.busy ? null : () => s.load(refresh: true), child: const Text('Retry')))),
          if (!s.busy && s.error == null && list.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('No matching places in this area. Try All, increase the radius, or add a real public place.', textAlign: TextAlign.center)),
          for (final p in list) Card(child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: Container(width: 50, height: 50, decoration: BoxDecoration(
              color: const Color(0xFF2B394C), borderRadius: BorderRadius.circular(14)),
              child: Icon(_icon(p.category), color: Colors.amber)),
            title: Text(p.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text('${p.info['kind'] ?? p.category} · ${p.info['source'] ?? 'Place'}'), trailing: Text(s.distanceLabel(p)), onTap: () => openPlace(context, p))),
        ]))),
      Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center, children: [
        TextButton(onPressed: () async { await launchUrl(Uri.parse('https://www.geoapify.com/'), mode: LaunchMode.externalApplication); }, child: const Text('Powered by Geoapify', style: TextStyle(fontSize: 10))),
        TextButton(onPressed: () async { await launchUrl(Uri.parse('https://www.openstreetmap.org/copyright'), mode: LaunchMode.externalApplication); }, child: const Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 10))),
        TextButton(onPressed: () async { await launchUrl(Uri.parse('https://www.wikipedia.org/'), mode: LaunchMode.externalApplication); }, child: const Text('Wikipedia', style: TextStyle(fontSize: 10))),
      ]),
      const Text('Straight-line distances', style: TextStyle(fontSize: 10)),
    ]);
  }
}
