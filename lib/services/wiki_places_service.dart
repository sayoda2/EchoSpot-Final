import 'dart:convert';
import 'dart:math' as math;
import 'package:http/http.dart' as http;
import '../models/place.dart';

class WikiPlacesService {
  static const _contact = String.fromEnvironment('WIKIMEDIA_CONTACT');
  Future<List<Place>> fetch({required double lat, required double lon, required int radius}) async {
    Future<List<Place>> language(String lang) async {
      final client = http.Client();
      try {
        final uri = Uri.https('$lang.wikipedia.org', '/w/api.php', {
          'action': 'query', 'list': 'geosearch', 'format': 'json',
          'gscoord': '${lat.toStringAsFixed(3)}|${lon.toStringAsFixed(3)}',
          'gsradius': '${math.min(radius + 100, 10000)}', 'gslimit': '50',
          'gsnamespace': '0', 'maxlag': '5',
        });
        final r = await client.get(uri, headers: {
          'Accept': 'application/json',
          'User-Agent': 'EchoSpot-ANU/1.0 (${_contact.isEmpty ? 'educational nearby places application' : _contact})',
        }).timeout(const Duration(seconds: 12));
        if (r.statusCode != 200) throw const FormatException('Wikipedia unavailable.');
        final data = jsonDecode(utf8.decode(r.bodyBytes));
        final rows = data is Map && data['query'] is Map ? data['query']['geosearch'] : null;
        if (rows is! List) throw const FormatException('Wikipedia unavailable.');
        return [for (final p in rows)
          if (p is Map && p['pageid'] is int && p['title'] is String && p['lat'] is num && p['lon'] is num)
            Place(id: 'wiki_${lang}_${p['pageid']}', name: p['title'] as String,
              category: 'Attraction', lat: (p['lat'] as num).toDouble(), lon: (p['lon'] as num).toDouble(),
              address: 'Nearby Wikipedia article', info: {
                'source': 'Wikipedia', 'kind': 'Article / landmark',
                'article': 'https://$lang.wikipedia.org/?curid=${p['pageid']}',
              })];
      } finally { client.close(); }
    }
    Future<List<Place>?> attempt(String lang) async {
      try { return await language(lang); } catch (_) { return null; }
    }
    final results = await Future.wait([attempt('ar'), attempt('en')]);
    if (results.every((x) => x == null)) throw const FormatException('Wikipedia unavailable.');
    return results.whereType<List<Place>>().expand((x) => x).toList();
  }
}
