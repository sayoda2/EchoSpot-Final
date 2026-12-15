import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/place.dart';

class PlacesService {
  static const _apiKey = String.fromEnvironment('GEOAPIFY_API_KEY');

  Future<Map<String, dynamic>> _get(Uri uri, String source) async {
    final client = http.Client();
    try {
      final response = await client.get(uri, headers: {
        'Accept': 'application/json',
      }).timeout(const Duration(seconds: 15));
      if (response.statusCode != 200) {
        throw FormatException('$source HTTP ${response.statusCode}');
      }
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) {
        throw FormatException('Invalid $source response.');
      }
      return data;
    } on TimeoutException {
      throw FormatException('$source request timed out.');
    } on http.ClientException {
      throw FormatException('Could not connect to $source.');
    } finally {
      client.close();
    }
  }

  void _checkKey() {
    if (_apiKey.trim().isEmpty) {
      throw const FormatException('Geoapify API key is missing.');
    }
  }

  Future<List<Place>> fetch({required double lat, required double lon,
      required int radius}) async {
    _checkKey();
    final center = '${lon.toStringAsFixed(3)},${lat.toStringAsFixed(3)}';
    // Separate food and sights so restaurants cannot crowd all other categories out.
    Future<List<Place>> group(String categories) async {
      final data = await _get(Uri.https('api.geoapify.com', '/v2/places', {
        'categories': categories,
        'filter': 'circle:$center,${radius + 100}',
        'bias': 'proximity:$center', 'limit': '100', 'apiKey': _apiKey,
      }), 'Geoapify');
      final features = data['features'];
      if (features is! List) throw const FormatException('Invalid places response.');
      final places = <Place>[];
      for (final raw in features) {
        if (raw is! Map<String, dynamic>) continue;
        try { places.add(Place.fromGeoapifyJson(raw)); } on FormatException { continue; }
      }
      if (features.isNotEmpty && places.isEmpty) {
        throw const FormatException('No valid place records in response.');
      }
      return places;
    }
    final results = await Future.wait([
      group('catering'),
      group('leisure.park,tourism.sights,heritage,entertainment.museum'),
    ]);
    return {for (final p in results.expand((x) => x)) p.id: p}.values.toList();
  }

  // City lookup is restricted to Egypt; the user can still use GPS elsewhere.
  Future<({double lat, double lon, String label})> city(String text) async {
    final normalized = text.toLowerCase().replaceAll(RegExp(r'[\s,_-]+'), '');
    if (const ['kafreldawar','kafraldawwar','kafreldawwar',
      'kafreldawaregypt','kafrdawar','kafredawar','كفرالدوار','كفرالدوارمصر'].contains(normalized)) {
      return (lat: 31.13379, lon: 30.12969, label: 'Kafr El Dawar, Egypt');
    }
    _checkKey();
    final data = await _get(Uri.https('api.geoapify.com','/v1/geocode/search', {
      'text': text, 'filter': 'countrycode:eg', 'type': 'city',
      'format': 'json', 'limit': '5', 'apiKey': _apiKey,
    }), 'City search');
    final results = data['results'];
    if (results is List) {
      for (final p in results) {
        if (p is Map && p['country_code'] == 'eg' && p['lat'] is num && p['lon'] is num) {
          return (lat: (p['lat'] as num).toDouble(), lon: (p['lon'] as num).toDouble(),
            label: (p['formatted'] ?? text).toString());
        }
      }
    }
    throw const FormatException('City not found in Egypt. Try Arabic or English, or use GPS.');
  }
}
