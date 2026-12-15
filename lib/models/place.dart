class Place {
  final String id, name, category, address;
  final double lat, lon;
  final Map<String, String> info;

  const Place({
    required this.id,
    required this.name,
    required this.category,
    required this.lat,
    required this.lon,
    this.address = 'Address unavailable',
    this.info = const {},
  });

  /// Builds a Place from one Overpass element.
  factory Place.fromJson(Map<String, dynamic> json) {
    final tags = Map<String, String>.from(json['tags'] ?? {});
    final center = json['center'] ?? json; // ways and relations use "center"
    final category = tags.containsKey('historic')
        ? 'Historical'
        : tags['leisure'] == 'park'
            ? 'Park'
            : tags['amenity'] == 'restaurant'
                ? 'Restaurant'
                : 'Attraction';
    return Place(
      id: '${json['type']}_${json['id']}',
      name: tags['name:en'] ?? tags['name'] ?? 'Unnamed place',
      category: category,
      lat: (center['lat'] as num).toDouble(),
      lon: (center['lon'] as num).toDouble(),
      address: tags['addr:street'] ?? tags['addr:city'] ?? 'Address unavailable',
      info: {
        for (final k in ['description', 'opening_hours', 'website', 'phone', 'wikipedia', 'name:ar', 'name'])
          if (tags[k] != null) k: tags[k]!,
      },
    );
  }

  /// Converts a Geoapify GeoJSON feature into the app's Place model.
  factory Place.fromGeoapifyJson(Map<String, dynamic> json) {
    final p = json['properties'];
    if (p is! Map || p['lat'] is! num || p['lon'] is! num) {
      throw const FormatException('Invalid place coordinates.');
    }
    final ds = p['datasource'];
    final raw = ds is Map && ds['raw'] is Map ? ds['raw'] as Map : const {};
    final categories = p['categories'];
    final cats = categories is List ? categories.whereType<String>().toList() : <String>[];
    bool has(String c) => cats.any((v) => v == c || v.startsWith('$c.'));
    String? str(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    final name = str(p['name']) ?? str(raw['name']) ?? str(p['address_line1']);
    if (name == null) throw const FormatException('Missing place name.');
    final osmType = const {'n':'node','w':'way','r':'relation','node':'node','way':'way','relation':'relation'}[raw['osm_type']];
    final osmId = raw['osm_id']?.toString();
    final geoId = str(p['place_id']);
    final id = osmType != null && osmId != null && osmId.isNotEmpty
        ? '${osmType}_$osmId' : geoId != null ? 'geo_$geoId' : null;
    if (id == null) throw const FormatException('Missing place ID.');
    final category = raw['historic'] != null || has('heritage')
        ? 'Historical' : has('leisure.park') ? 'Park'
        : has('catering') ? 'Restaurant' : 'Attraction';
    final info = <String, String>{'source': 'Geoapify'};
    if (has('catering.cafe')) info['kind'] = 'Cafe';
    if (has('catering.fast_food')) info['kind'] = 'Fast food';
    final attribution = ds is Map ? str(ds['attribution']) : null;
    if (attribution != null) info['attribution'] = attribution;
    for (final k in ['description', 'opening_hours', 'website', 'phone', 'wikipedia', 'name:ar', 'name', 'name:en']) {
      final value = str(raw[k]) ?? str(p[k]);
      if (value != null) info[k] = value;
    }
    return Place(id: id, name: name, category: category,
      lat: (p['lat'] as num).toDouble(), lon: (p['lon'] as num).toDouble(),
      address: str(p['formatted']) ?? 'Address unavailable', info: info);
  }

  Map<String, dynamic> toMap() => {
        'placeId': id, 'name': name, 'category': category,
        'lat': lat, 'lon': lon, 'address': address, 'info': info,
      };

  factory Place.fromMap(Map<String, dynamic> m) => Place(
        id: m['placeId'], name: m['name'], category: m['category'],
        lat: (m['lat'] as num).toDouble(), lon: (m['lon'] as num).toDouble(),
        address: m['address'], info: Map<String, String>.from(m['info'] ?? {}),
      );
}
