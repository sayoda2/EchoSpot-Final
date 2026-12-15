import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/place.dart';

class PlacesCache {
  static const prefix = 'nearby_v3_';
  // Keep the last resolved city so it can be reopened without geocoding online.
  Future<({double lat, double lon, String label})?> readCity(String query) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final m = jsonDecode(prefs.getString('nearby_last_city') ?? '{}') as Map;
      if (m['query'] != query) return null;
      return (lat: (m['lat'] as num).toDouble(), lon: (m['lon'] as num).toDouble(), label: m['label'] as String);
    } catch (_) { return null; }
  }
  Future<void> saveCity(String query, ({double lat, double lon, String label}) city) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('nearby_last_city', jsonEncode({'query':query,'lat':city.lat,'lon':city.lon,'label':city.label}));
    } catch (_) { /* optional cache */ }
  }
  Future<List<Place>?> read(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$prefix$key');
      if (raw == null) return null;
      final data = jsonDecode(raw) as Map;
      return (data['places'] as List).map((p) => Place.fromMap(Map<String,dynamic>.from(p as Map))).toList();
    } catch (_) { return null; }
  }
  Future<void> save(String key, List<Place> places) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$prefix$key', jsonEncode({
        'savedAt': DateTime.now().millisecondsSinceEpoch,
        'places': places.map((p) => p.toMap()).toList(),
      }));
      final keys = prefs.getKeys().where((k) => k.startsWith(prefix)).toList();
      int stamp(String k) {
        try { return (jsonDecode(prefs.getString(k)!) as Map)['savedAt'] as int; } catch (_) { return 0; }
      }
      keys.sort((a,b) => stamp(b).compareTo(stamp(a)));
      for (final k in keys.skip(18)) { await prefs.remove(k); }
    } catch (_) { /* Local cache must not prevent live search. */ }
  }
}
