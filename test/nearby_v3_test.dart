import 'package:flutter_test/flutter_test.dart';
import '../lib/models/place.dart';

void main() {
  Map<String,dynamic> feature(String category) => {'properties': {
    'name':'Test place','lat':31.13,'lon':30.13,'place_id':'demo',
    'formatted':'Test address','categories':[category],
  }};
  test('Cafe and fast food remain compatible with existing favorite categories', () {
    final cafe = Place.fromGeoapifyJson(feature('catering.cafe'));
    expect(cafe.category,'Restaurant'); expect(cafe.info['kind'],'Cafe');
    final fast = Place.fromGeoapifyJson(feature('catering.fast_food'));
    expect(fast.category,'Restaurant'); expect(fast.info['kind'],'Fast food');
    expect(Place.fromMap(cafe.toMap()).id,cafe.id);
    expect(Place.fromMap(cafe.toMap()).info['source'],'Geoapify');
  });
  test('Heritage and parks remain correctly categorized', () {
    expect(Place.fromGeoapifyJson(feature('heritage')).category,'Historical');
    expect(Place.fromGeoapifyJson(feature('leisure.park')).category,'Park');
  });
  test('Malformed features are rejected', () {
    expect(() => Place.fromGeoapifyJson({'properties':{}}),throwsFormatException);
  });
}
