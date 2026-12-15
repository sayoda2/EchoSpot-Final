import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import '../models/place.dart';

class CommunityPlacesService {
  final _collection = FirebaseFirestore.instance.collection('communityPlaces');
  Future<List<Place>> fetch({required double lat, required double lon, required int radius}) async {
    // A latitude band needs only the automatic single-field index.
    final center = double.parse(lat.toStringAsFixed(3));
    final delta = (radius + 100) / 110000.0;
    final snap = await _collection.where('lat', isGreaterThanOrEqualTo: center-delta)
        .where('lat', isLessThanOrEqualTo: center+delta).limit(300).get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 10));
    final results = <Place>[];
    for (final doc in snap.docs) {
      final d = doc.data();
      try {
        final p = Place.fromMap({...d, 'placeId': 'local_${doc.id}',
          'info': <String,String>{'source':'Community', 'description': d['description'] as String}});
        if (Geolocator.distanceBetween(lat, lon, p.lat, p.lon) <= radius) results.add(p);
      } catch (_) { continue; }
    }
    return results;
  }
  Future<Place> add({required String name, required String category, required String address,
    required String description, required double lat, required double lon}) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Sign in first.');
    final doc = _collection.doc();
    final p = Place(id:'local_${doc.id}', name:name, category:category, lat:lat, lon:lon,
      address:address, info:{'source':'Community', 'description':description});
    await doc.set({'name':name,'category':category,'address':address,'description':description,
      'lat':lat,'lon':lon,'userId':user.uid,'createdAt':FieldValue.serverTimestamp()})
      .timeout(const Duration(seconds: 15));
    return p;
  }
}
