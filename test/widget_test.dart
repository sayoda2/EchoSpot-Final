import 'package:echospot/models/place.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Place.fromJson reads an Overpass way', () {
    final p = Place.fromJson({
      'type': 'way',
      'id': 1,
      'center': {'lat': 31.2, 'lon': 29.9},
      'tags': {'name': 'Test Park', 'leisure': 'park'},
    });
    expect(p.id, 'way_1');
    expect(p.category, 'Park');
  });
}
