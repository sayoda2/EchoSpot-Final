import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import '../services/wiki_places_service.dart';
import '../services/community_places_service.dart';
import '../services/places_cache.dart';
import '../models/place.dart';
import '../services/places_service.dart';

class PlacesProvider extends ChangeNotifier {
  List<Place> _all = [];
  final _cache = PlacesCache();
  final _cities = <String, ({double lat, double lon, String label})>{};
  String? notice;
  bool usingCache = false;
  double? get centerLat => _lat;
  double? get centerLon => _lon;
  String get centerLabel => hasArea ? '${_lat!.toStringAsFixed(3)}, ${_lon!.toStringAsFixed(3)}' : '';
  bool loading = false;
  bool locating = false;
  String? error;
  String? locationError;
  String category = 'All';
  String search = '';
  String? area;
  double? _lat, _lon;
  int radius = 3000;
  bool get busy => loading || locating;
  bool get hasArea => _lat != null && _lon != null;

  double distance(Place p) => hasArea
      ? Geolocator.distanceBetween(_lat!, _lon!, p.lat, p.lon) : 0;
  String distanceLabel(Place p) {
    final d = distance(p);
    return d < 1000 ? '${d.round()} m' : '${(d / 1000).toStringAsFixed(1)} km';
  }
  List<Place> get places {
    final q = search.trim().toLowerCase();
    final result = _all.where((p) =>
      distance(p) <= radius &&
      (category == 'All' || p.category == category ||
        (category == 'Wikipedia' && p.info['source'] == 'Wikipedia') ||
        (category == 'Cafe' && p.info['kind'] == 'Cafe') ||
        (category == 'Community' && p.info['source'] == 'Community')) &&
      '${p.name} ${p.info['name:ar'] ?? ''} ${p.info['name'] ?? ''} ${p.info['name:en'] ?? ''} ${p.address}'
          .toLowerCase().contains(q)).toList();
    result.sort((a, b) => distance(a).compareTo(distance(b)));
    return result.take(50).toList();
  }

  Future<void> useLocation() async {
    if (busy) return;
    locating = true; locationError = null; notifyListeners();
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on device location (GPS) and try again.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        throw Exception('Allow location in Android app settings or choose a city.');
      }
      if (permission != LocationPermission.whileInUse &&
          permission != LocationPermission.always) {
        throw Exception('Location permission denied. Choose a city instead.');
      }
      final p = await Geolocator.getCurrentPosition(locationSettings:
        const LocationSettings(accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 15)));
      _setArea('Current location', p.latitude, p.longitude);
    } catch (e) {
      locationError = 'Could not get location. $e';
    } finally {
      locating = false; notifyListeners();
    }
    if (locationError == null) await load();
  }

  Future<void> chooseCity(String city) async {
    city = city.trim();
    if (busy || city.isEmpty) return;
    locating = true; locationError = null; notifyListeners();
    try {
      final key = city.toLowerCase();
      final p = _cities[key] ?? await _cache.readCity(key) ?? await PlacesService().city(city);
      await _cache.saveCity(key, p);
      _cities[key] = p;
      _setArea(p.label, p.lat, p.lon);
    } catch (e) {
      debugPrint('$e');
      locationError = e is FormatException ? e.message : 'City lookup failed. Try Arabic or English, or use GPS.';
    } finally {
      locating = false; notifyListeners();
    }
    if (locationError == null) await load();
  }

  void _setArea(String name, double lat, double lon) {
    area = name; _lat = lat; _lon = lon;
    _all = []; error = null; notice = null; usingCache = false; category = 'All'; search = '';
  }
  Future<void> changeRadius(int value) async {
    if (busy || radius == value) return;
    radius = value; _all = []; await load();
  }
  Future<void> load({bool refresh = false}) async {
    if (busy || !hasArea) return;
    final lat = _lat!, lon = _lon!, range = radius;
    final key = '${lat.toStringAsFixed(2)},${lon.toStringAsFixed(2)},$range';
    loading = true; error = null; notice = null; usingCache = false; notifyListeners();
    final failures = <String>[];
    final savedSources = <String>[];
    Future<List<Place>> getSource(String name, Future<List<Place>> Function() fetch, {bool persist = true}) async {
      try {
        final result = await fetch();
        if (persist) await _cache.save('${key}_$name', result);
        return result;
      } catch (e) {
        failures.add(e is FormatException ? e.message : '$name unavailable');
        final saved = persist ? await _cache.read('${key}_$name') : null;
        if (saved != null && saved.isNotEmpty) savedSources.add(name);
        return saved ?? [];
      }
    }
    try {
      final saved = await Future.wait([_cache.read('${key}_Geoapify'), _cache.read('${key}_Wikipedia')]);
      final cached = saved.whereType<List<Place>>().expand((x) => x).toList();
      if (cached.isNotEmpty) {
        _all = cached; usingCache = true; notice = 'Showing saved results while refreshing.'; notifyListeners();
      }
      final results = await Future.wait([
        getSource('Geoapify', () => PlacesService().fetch(lat:lat,lon:lon,radius:range)),
        getSource('Wikipedia', () => WikiPlacesService().fetch(lat:lat,lon:lon,radius:range)),
        getSource('Community', () => CommunityPlacesService().fetch(lat:lat,lon:lon,radius:range), persist:false),
      ]);
      _all = {for (final p in results.expand((x) => x)) p.id: p}.values.toList();
      usingCache = savedSources.isNotEmpty;
      notice = null;
      if (failures.isNotEmpty) notice = '${failures.join(' · ')}. '
        '${usingCache ? 'Showing saved results where available. ' : ''}Pull down or tap Retry.';
      if (places.isEmpty && failures.length == 3) error = 'No live results available. Check internet and retry.';
    } finally {
      loading = false; notifyListeners();
    }
  }
  void addLocal(Place p) {
    _all = [..._all.where((x) => x.id != p.id), p];
    category = 'All'; search = ''; if (places.isNotEmpty) error = null; notifyListeners();
  }
  void filter({String? category, String? search}) {
    this.category = category ?? this.category;
    this.search = search ?? this.search;
    notifyListeners();
  }
}
