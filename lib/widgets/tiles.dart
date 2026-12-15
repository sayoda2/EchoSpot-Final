import 'package:flutter/material.dart';
import '../models/place.dart';
import '../screens/details_screen.dart';

void openPlace(BuildContext context, Place p) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => DetailsScreen(p)));

class PlaceCard extends StatelessWidget {
  const PlaceCard(this.place, {super.key, this.trailing});
  final Place place;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Card(
        child: ListTile(
          leading: const Icon(Icons.place, color: Colors.amber),
          title: Text(place.name),
          subtitle: Text('${place.category}, ${place.address}'),
          trailing: trailing,
          onTap: () => openPlace(context, place),
        ),
      );
}

class StoryCard extends StatelessWidget {
  const StoryCard(this.data, {super.key});
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          if (data['imageUrl'] is String && (data['imageUrl'] as String).isNotEmpty) Image.network(data['imageUrl'] as String,
              height: 180,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox(
                  height: 80, child: Icon(Icons.broken_image))),
          ListTile(
            title: Text(data['title']),
            subtitle: Text('${data['description']}\n'
                '${data['username']} at ${data['placeName']}'),
          ),
        ]),
      );
}
