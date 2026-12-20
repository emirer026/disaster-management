import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:latlong2/latlong.dart' show LatLng;

// Harita ve rota servisleri.
//
// - Harita karoları: OpenStreetMap (anahtar istemez).
// - Adres arama ve adres bulma: Nominatim (OpenStreetMap).
// - Rota: openrouteservice anahtarı varsa onunla (kapalı alanları kesin atlar,
//   Türkçe yönerge verir). Anahtar yoksa ya da servis cevap vermezse OSRM
//   (routing.openstreetmap.de) ile alternatif rotalar ve sapma noktaları
//   denenerek kapalı noktalardan geçmeyen yol aranır.

/// Konum alınamazsa kullanılan nokta: Sakarya, Adapazarı merkez.
final LatLng sakaryaCenter = LatLng(40.7600, 30.3640);

const String mapTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// OpenStreetMap karosu gelmezse kullanılan yedek (CARTO, anahtar istemez).
const String mapTileFallbackUrl = 'https://basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png';
const String mapUserAgent = 'com.akim.afet';

const Duration _timeout = Duration(seconds: 20);

Map<String, String> get _headers => {
      'Accept': 'application/json',
      // Tarayıcı User-Agent değiştirmeye izin vermez; yalnızca telefonda gönderilir.
      if (!kIsWeb) 'User-Agent': 'Akim-Afet-Uygulamasi/1.0',
    };

// ============================================================================
// MESAFE HESAPLARI
// ============================================================================

const double _earth = 6371000;
double _rad(double d) => d * pi / 180;

/// İki nokta arası kuş uçuşu mesafe (metre).
double metersBetween(LatLng a, LatLng b) {
  final dLat = _rad(b.latitude - a.latitude);
  final dLng = _rad(b.longitude - a.longitude);
  final h = sin(dLat / 2) * sin(dLat / 2) +
      cos(_rad(a.latitude)) * cos(_rad(b.latitude)) * sin(dLng / 2) * sin(dLng / 2);
  return 2 * _earth * asin(min(1.0, sqrt(h)));
}

/// Noktanın bir çizgi parçasına en kısa uzaklığı (metre). Kısa mesafeler
/// için düzlem yaklaşımı yeterince doğrudur.
double metersToSegment(LatLng p, LatLng a, LatLng b) {
  final k = cos(_rad(p.latitude));
  double x(LatLng q) => (q.longitude - p.longitude) * 111320 * k;
  double y(LatLng q) => (q.latitude - p.latitude) * 110540;
  final ax = x(a), ay = y(a), bx = x(b), by = y(b);
  final dx = bx - ax, dy = by - ay;
  final len2 = dx * dx + dy * dy;
  var t = len2 == 0 ? 0.0 : -(ax * dx + ay * dy) / len2;
  t = t.clamp(0.0, 1.0);
  final cx = ax + t * dx, cy = ay + t * dy;
  return sqrt(cx * cx + cy * cy);
}

/// Noktanın çizgiye uzaklığı ve en yakın parçanın sırası.
({double meters, int index}) nearestOnLine(LatLng p, List<LatLng> line) {
  if (line.isEmpty) return (meters: double.infinity, index: 0);
  if (line.length == 1) return (meters: metersBetween(p, line.first), index: 0);
  var best = double.infinity;
  var bestIndex = 0;
  for (var i = 0; i < line.length - 1; i++) {
    final d = metersToSegment(p, line[i], line[i + 1]);
    if (d < best) {
      best = d;
      bestIndex = i;
    }
  }
  return (meters: best, index: bestIndex);
}

/// Bir noktadan belli yönde belli mesafedeki nokta.
LatLng offsetPoint(LatLng p, double meters, double bearingDeg) {
  final br = _rad(bearingDeg);
  final dLat = meters * cos(br) / 110540;
  final dLng = meters * sin(br) / (111320 * cos(_rad(p.latitude)));
  return LatLng(p.latitude + dLat, p.longitude + dLng);
}

/// a'dan b'ye yön (kuzeyden saat yönünde derece).
double bearingBetween(LatLng a, LatLng b) {
  final y = sin(_rad(b.longitude - a.longitude)) * cos(_rad(b.latitude));
  final x = cos(_rad(a.latitude)) * sin(_rad(b.latitude)) -
      sin(_rad(a.latitude)) * cos(_rad(b.latitude)) * cos(_rad(b.longitude - a.longitude));
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

String distanceText(double m) {
  if (m < 1000) return '${m.round()} m';
  return '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

String durationText(double seconds) {
  final minutes = max(1, (seconds / 60).round());
  if (minutes < 60) return '$minutes dk';
  final h = minutes ~/ 60;
  final m = minutes % 60;
  return m == 0 ? '$h sa' : '$h sa $m dk';
}

String coordText(LatLng p) => '${p.latitude.toStringAsFixed(5)}, ${p.longitude.toStringAsFixed(5)}';

// ============================================================================
// KONUM
// ============================================================================

class LocationFix {
  const LocationFix(this.point, {this.error});

  /// null ise konum alınamadı.
  final LatLng? point;
  final String? error;
}

/// Telefonun ya da tarayıcının gerçek konumunu ister.
Future<LocationFix> fetchMyLocation() async {
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return const LocationFix(null, error: 'Konum servisi kapalı. Telefonunun konumunu aç.');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
      return const LocationFix(null, error: 'Konum izni verilmedi. Haritaya dokunarak yer seçebilirsin.');
    }
    final p = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationFix(LatLng(p.latitude, p.longitude));
  } catch (_) {
    return const LocationFix(null, error: 'Konum alınamadı. Haritaya dokunarak yer seçebilirsin.');
  }
}

// ============================================================================
// ADRES ARAMA (Nominatim)
// ============================================================================

class GeoHit {
  const GeoHit(this.name, this.detail, this.point);

  final String name;
  final String detail;
  final LatLng point;
}

/// Sakarya çevresinde adres ya da yer arar.
Future<List<GeoHit>> searchPlaces(String query) async {
  final q = query.trim();
  if (q.length < 2) return const [];
  Future<List<GeoHit>> run(bool bounded) async {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': q,
      'countrycodes': 'tr',
      'limit': '8',
      'addressdetails': '1',
      'accept-language': 'tr',
      'viewbox': '29.90,41.20,31.00,40.45',
      'bounded': bounded ? '1' : '0',
    });
    final res = await http.get(uri, headers: _headers).timeout(_timeout);
    if (res.statusCode != 200) throw Exception('Arama servisi cevap vermedi (${res.statusCode}).');
    final list = jsonDecode(utf8.decode(res.bodyBytes)) as List;
    return [
      for (final e in list.whereType<Map>())
        if (e['lat'] != null && e['lon'] != null)
          GeoHit(
            _hitName(e.cast<String, dynamic>()),
            _hitDetail(e.cast<String, dynamic>()),
            LatLng(double.parse('${e['lat']}'), double.parse('${e['lon']}')),
          ),
    ];
  }

  final local = await run(true);
  if (local.isNotEmpty) return local;
  return run(false);
}

String _hitName(Map<String, dynamic> e) {
  final name = (e['name'] as String?)?.trim() ?? '';
  if (name.isNotEmpty) return name;
  final display = (e['display_name'] as String?) ?? '';
  return display.split(',').first.trim();
}

String _hitDetail(Map<String, dynamic> e) {
  final a = (e['address'] as Map?)?.cast<String, dynamic>() ?? const {};
  final parts = <String>[
    for (final k in const ['road', 'suburb', 'neighbourhood', 'town', 'city_district', 'county', 'province'])
      if (a[k] is String && (a[k] as String).isNotEmpty) a[k] as String,
  ];
  final unique = <String>[];
  for (final p in parts) {
    if (!unique.contains(p)) unique.add(p);
  }
  return unique.take(3).join(', ');
}

/// Koordinatın cadde/sokak adını bulur: "Çark Caddesi, Tığcılar".
Future<String?> streetAt(LatLng p) async {
  try {
    final uri = Uri.https('nominatim.openstreetmap.org', '/reverse', {
      'format': 'jsonv2',
      'lat': p.latitude.toStringAsFixed(6),
      'lon': p.longitude.toStringAsFixed(6),
      'zoom': '17',
      'addressdetails': '1',
      'accept-language': 'tr',
    });
    final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return null;
    final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
    final a = (data['address'] as Map?)?.cast<String, dynamic>() ?? const {};
    final road = (a['road'] ?? a['pedestrian'] ?? a['footway'] ?? a['path']) as String?;
    final area = (a['suburb'] ?? a['neighbourhood'] ?? a['quarter'] ?? a['town'] ?? a['county']) as String?;
    final parts = [
      if (road != null && road.isNotEmpty) road,
      if (area != null && area.isNotEmpty && area != road) area,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    final display = (data['display_name'] as String?) ?? '';
    return display.isEmpty ? null : display.split(',').take(2).join(',').trim();
  } catch (_) {
    return null;
  }
}

// ============================================================================
// ÇEVREDEKİ GERÇEK YERLER (OpenStreetMap / Overpass)
// ============================================================================

class OsmPlace {
  const OsmPlace(this.kind, this.name, this.point, this.address);

  /// 'toplanma', 'hastane', 'eczane'
  final String kind;
  final String name;
  final LatLng point;
  final String address;
}

const List<String> _overpassServers = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
  'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  'https://overpass.private.coffee/api/interpreter',
];

const String _placesCacheKey = 'akim_places_cache_v2';

/// Konumun çevresindeki toplanma alanı, hastane ve eczaneleri getirir.
/// Sırayla: Overpass (4 sunucu aynı anda) → Nominatim araması → son kayıtlı liste.
Future<List<OsmPlace>> fetchOsmPlaces(LatLng center, {int radius = 5000}) async {
  final errors = <String>[];
  try {
    final list = await _overpassPlaces(center, radius);
    if (list.isNotEmpty) {
      _savePlaces(list);
      return list;
    }
  } catch (e) {
    errors.add('Overpass: $e');
  }
  try {
    final list = await _nominatimPlaces(center);
    if (list.isNotEmpty) {
      _savePlaces(list);
      return list;
    }
  } catch (e) {
    errors.add('Nominatim: $e');
  }
  final cached = await _loadPlaces();
  if (cached.isNotEmpty) return cached;
  if (errors.isEmpty) return const [];
  throw Exception(errors.join(' | '));
}

Map<String, String> get _osmHeaders => {
      if (!kIsWeb) 'User-Agent': 'AkimAfetUygulamasi/1.0 (Sakarya hackathon)',
    };

Future<List<OsmPlace>> _overpassPlaces(LatLng center, int radius) {
  final around = '(around:$radius,${center.latitude.toStringAsFixed(5)},${center.longitude.toStringAsFixed(5)})';
  final query = '[out:json][timeout:25];('
      'nwr["emergency"="assembly_point"]$around;'
      'nwr["amenity"="hospital"]$around;'
      'nwr["amenity"="clinic"]$around;'
      'node["amenity"="pharmacy"]$around;'
      ');out center tags 150;';
  final completer = Completer<List<OsmPlace>>();
  var failures = 0;
  final reasons = <String>[];
  for (final server in _overpassServers) {
    final uri = Uri.parse(server).replace(queryParameters: {'data': query});
    http.get(uri, headers: _osmHeaders).timeout(const Duration(seconds: 30)).then((res) {
      if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
      final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
      final out = <OsmPlace>[];
      for (final e in ((data['elements'] as List?) ?? const []).whereType<Map>()) {
        final p = _osmElement(e.cast<String, dynamic>());
        if (p != null) out.add(p);
      }
      if (!completer.isCompleted) completer.complete(out);
    }).catchError((Object e) {
      failures++;
      reasons.add('$e');
      if (failures == _overpassServers.length && !completer.isCompleted) {
        completer.completeError(reasons.first);
      }
    });
  }
  return completer.future;
}

OsmPlace? _osmElement(Map<String, dynamic> e) {
  final tags = (e['tags'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
  final c = e['center'] as Map?;
  final lat = (e['lat'] ?? c?['lat']) as num?;
  final lon = (e['lon'] ?? c?['lon']) as num?;
  if (lat == null || lon == null) return null;
  final amenity = tags['amenity'];
  final kind = tags['emergency'] == 'assembly_point'
      ? 'toplanma'
      : (amenity == 'hospital' || amenity == 'clinic')
          ? 'hastane'
          : 'eczane';
  final fallback = switch (kind) { 'toplanma' => 'Toplanma alanı', 'hastane' => 'Hastane', _ => 'Eczane' };
  final name = ((tags['name:tr'] ?? tags['name']) as String?)?.trim();
  final street = tags['addr:street'] as String?;
  final no = tags['addr:housenumber'] as String?;
  return OsmPlace(
    kind,
    (name == null || name.isEmpty) ? fallback : name,
    LatLng(lat.toDouble(), lon.toDouble()),
    street == null ? '' : (no == null ? street : '$street No: $no'),
  );
}

/// Overpass cevap vermezse: Nominatim'de çevrede "hastane", "eczane", "toplanma alanı" araması.
Future<List<OsmPlace>> _nominatimPlaces(LatLng c) async {
  const d = 0.06;
  final box = '${c.longitude - d},${c.latitude + d},${c.longitude + d},${c.latitude - d}';
  final out = <OsmPlace>[];
  final seen = <String>{};
  for (final q in const [('hastane', 'hastane'), ('eczane', 'eczane'), ('toplanma', 'toplanma alanı')]) {
    final uri = Uri.https('nominatim.openstreetmap.org', '/search', {
      'format': 'jsonv2',
      'q': q.$2,
      'viewbox': box,
      'bounded': '1',
      'limit': '25',
      'addressdetails': '1',
      'accept-language': 'tr',
    });
    final res = await http.get(uri, headers: _headers).timeout(const Duration(seconds: 15));
    if (res.statusCode != 200) throw 'HTTP ${res.statusCode}';
    for (final e in (jsonDecode(utf8.decode(res.bodyBytes)) as List).whereType<Map>()) {
      final m = e.cast<String, dynamic>();
      if (m['lat'] == null || m['lon'] == null) continue;
      final key = '${m['osm_type']}${m['osm_id']}';
      if (!seen.add(key)) continue;
      out.add(OsmPlace(
        q.$1,
        _hitName(m),
        LatLng(double.parse('${m['lat']}'), double.parse('${m['lon']}')),
        _hitDetail(m),
      ));
    }
    // Nominatim kullanım kuralı: saniyede en fazla 1 istek.
    await Future<void>.delayed(const Duration(milliseconds: 1100));
  }
  return out;
}

Future<void> _savePlaces(List<OsmPlace> list) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _placesCacheKey,
      jsonEncode([
        for (final p in list)
          {'k': p.kind, 'n': p.name, 'a': p.address, 'la': p.point.latitude, 'lo': p.point.longitude},
      ]),
    );
  } catch (_) {}
}

Future<List<OsmPlace>> _loadPlaces() async {
  try {
    final text = (await SharedPreferences.getInstance()).getString(_placesCacheKey);
    if (text == null) return const [];
    return [
      for (final e in (jsonDecode(text) as List).whereType<Map>())
        OsmPlace(
          '${e['k']}',
          '${e['n']}',
          LatLng((e['la'] as num).toDouble(), (e['lo'] as num).toDouble()),
          '${e['a'] ?? ''}',
        ),
    ];
  } catch (_) {
    return const [];
  }
}

// ============================================================================
// ROTA
// ============================================================================

/// Rotada kaçınılacak nokta (kapalı yol, enkaz, gaz kaçağı...).
class RouteObstacle {
  const RouteObstacle({
    required this.id,
    required this.point,
    required this.radius,
    required this.label,
    this.address = '',
    this.blocksRoad = true,
  });

  final String id;
  final LatLng point;

  /// Kaçınma yarıçapı (metre).
  final double radius;

  /// "Yol kapalı", "Gaz kaçağı"...
  final String label;

  /// Bildirimdeki cadde/sokak adı.
  final String address;

  /// true: yol geçilemez. false: tehlike (yine de kaçınılır).
  final bool blocksRoad;
}

class RouteStep {
  const RouteStep(this.text, this.street, this.distance, this.index);

  /// "Sağa dön", "Düz devam et"...
  final String text;

  /// Adımdaki cadde/sokak adı (bilinmiyorsa boş).
  final String street;

  /// Bu adımda gidilen mesafe (metre).
  final double distance;

  /// Adımın rota çizgisindeki başlangıç sırası.
  final int index;
}

class RouteData {
  RouteData(this.points, this.distance, this.duration, this.steps);

  final List<LatLng> points;
  final double distance;
  final double duration;
  final List<RouteStep> steps;

  /// Rota çizgisinde i. noktanın bulunduğu adımın cadde adı.
  String streetAtIndex(int i) {
    var name = '';
    for (final s in steps) {
      if (s.index <= i) {
        if (s.street.isNotEmpty) name = s.street;
      } else {
        break;
      }
    }
    return name;
  }

  List<String> get streets {
    final out = <String>[];
    for (final s in steps) {
      if (s.street.isNotEmpty && !out.contains(s.street)) out.add(s.street);
    }
    return out;
  }
}

/// Rotanın üstünde (ya da çok yakınında) kalan engel.
class ObstacleHit {
  const ObstacleHit(this.obstacle, this.street, this.distance);

  final RouteObstacle obstacle;

  /// Engelin bulunduğu cadde (bildirimden ya da rotadan).
  final String street;

  /// Rotaya uzaklık (metre).
  final double distance;
}

class RoutePlan {
  RoutePlan({
    required this.route,
    required this.baseline,
    required this.avoided,
    required this.stillBlocked,
    required this.nearby,
    required this.detourStreets,
    required this.source,
  });

  /// Önerilen rota.
  final RouteData route;

  /// Engelleri hesaba katmayan en kısa rota (karşılaştırma için).
  final RouteData baseline;

  /// En kısa rotanın üstünde olup önerilen rotanın atladığı engeller.
  final List<ObstacleHit> avoided;

  /// Önerilen rotada hâlâ kalan engeller (atlanamadı).
  final List<ObstacleHit> stillBlocked;

  /// Önerilen rotaya 150 m'den yakın tehlikeler.
  final List<ObstacleHit> nearby;

  /// Sapma için kullanılan caddeler.
  final List<String> detourStreets;

  /// 'ors' ya da 'osrm'
  final String source;

  bool get changed => avoided.isNotEmpty;
}

class RouteException implements Exception {
  RouteException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Ulaşım şekli: 'yuruyus', 'arac', 'engelsiz'.
const Map<String, String> routeModes = {
  'yuruyus': 'Yürüyerek',
  'arac': 'Araçla',
  'engelsiz': 'Engelsiz',
};

/// Rotayı hesaplar ve engelleri atlar.
Future<RoutePlan> planRoute({
  required LatLng from,
  required LatLng to,
  required String mode,
  required List<RouteObstacle> obstacles,
  String orsKey = '',
}) async {
  if (metersBetween(from, to) < 15) {
    throw RouteException('Başlangıç ve varış noktası aynı yerde.');
  }
  // Başlangıç ya da varış bir engelin içindeyse o engel yok sayılır
  // (yoksa hiçbir rota bulunamaz). Uyarı olarak gösterilir.
  final usable = <RouteObstacle>[];
  for (final o in obstacles) {
    final r = o.radius + 15;
    if (metersBetween(o.point, from) <= r || metersBetween(o.point, to) <= r) continue;
    if (!_inCorridor(o.point, from, to)) continue;
    usable.add(o);
  }

  if (orsKey.trim().isNotEmpty) {
    try {
      return await _planWithOrs(from, to, mode, usable, obstacles, orsKey.trim());
    } on RouteException {
      rethrow;
    } catch (e) {
      debugPrint('openrouteservice hatası, OSRM deneniyor: $e');
    }
  }
  return _planWithOsrm(from, to, mode, usable, obstacles);
}

/// Engel, iki nokta arasındaki geniş alanın içinde mi? (uzaktakiler hesaba katılmaz)
bool _inCorridor(LatLng p, LatLng a, LatLng b) {
  final span = metersBetween(a, b);
  final margin = max(2500.0, span * 0.6);
  return metersToSegment(p, a, b) <= margin;
}

List<ObstacleHit> _hitsOn(RouteData r, List<RouteObstacle> obstacles, {double extra = 8}) {
  final out = <ObstacleHit>[];
  for (final o in obstacles) {
    final n = nearestOnLine(o.point, r.points);
    if (n.meters <= o.radius + extra) {
      out.add(ObstacleHit(o, o.address.isNotEmpty ? o.address : r.streetAtIndex(n.index), n.meters));
    }
  }
  return out;
}

List<ObstacleHit> _nearbyOn(RouteData r, List<RouteObstacle> obstacles, Set<String> exclude) {
  final out = <ObstacleHit>[];
  for (final o in obstacles) {
    if (exclude.contains(o.id)) continue;
    final n = nearestOnLine(o.point, r.points);
    if (n.meters <= 150) {
      out.add(ObstacleHit(o, o.address.isNotEmpty ? o.address : r.streetAtIndex(n.index), n.meters));
    }
  }
  out.sort((a, b) => a.distance.compareTo(b.distance));
  return out;
}

RoutePlan _finish(RouteData best, RouteData baseline, List<RouteObstacle> usable, List<RouteObstacle> all,
    String source) {
  final baseHits = _hitsOn(baseline, usable);
  final stillHits = _hitsOn(best, usable);
  final stillIds = stillHits.map((h) => h.obstacle.id).toSet();
  final avoided = baseHits.where((h) => !stillIds.contains(h.obstacle.id)).toList();
  final baseStreets = baseline.streets.toSet();
  final detour = avoided.isEmpty ? <String>[] : best.streets.where((s) => !baseStreets.contains(s)).take(3).toList();
  final nearby = _nearbyOn(best, all, stillIds);
  return RoutePlan(
    route: best,
    baseline: baseline,
    avoided: avoided,
    stillBlocked: stillHits,
    nearby: nearby,
    detourStreets: detour,
    source: source,
  );
}

// ---------------------------------------------------------------- openrouteservice

Future<RoutePlan> _planWithOrs(LatLng from, LatLng to, String mode, List<RouteObstacle> usable,
    List<RouteObstacle> all, String key) async {
  var profile = switch (mode) { 'arac' => 'driving-car', 'engelsiz' => 'wheelchair', _ => 'foot-walking' };
  RouteData baseline;
  try {
    baseline = await _orsRoute(from, to, profile, const [], key, mode);
  } on RouteException {
    // Engelsiz profilde veri eksikse yaya rotasıyla devam edilir.
    if (profile != 'wheelchair') rethrow;
    profile = 'foot-walking';
    baseline = await _orsRoute(from, to, profile, const [], key, mode);
  }
  if (_hitsOn(baseline, usable).isEmpty) return _finish(baseline, baseline, usable, all, 'ors');
  RouteData avoided;
  try {
    avoided = await _orsRoute(from, to, profile, usable, key, mode);
  } on RouteException {
    // Engelleri atlayan yol yok: en kısa rota gösterilir, engeller uyarı olur.
    avoided = baseline;
  }
  return _finish(avoided, baseline, usable, all, 'ors');
}

Future<RouteData> _orsRoute(LatLng from, LatLng to, String profile, List<RouteObstacle> avoid, String key,
    String mode) async {
  final body = <String, dynamic>{
    'coordinates': [
      [from.longitude, from.latitude],
      [to.longitude, to.latitude],
    ],
    'language': 'tr',
    'instructions': true,
    'units': 'm',
    if (avoid.isNotEmpty)
      'options': {
        'avoid_polygons': {
          'type': 'MultiPolygon',
          'coordinates': [for (final o in avoid) _octagon(o.point, o.radius)],
        },
      },
  };
  final res = await http
      .post(
        Uri.parse('https://api.openrouteservice.org/v2/directions/$profile/geojson'),
        headers: {'Authorization': key, 'Content-Type': 'application/json', 'Accept': 'application/geo+json'},
        body: jsonEncode(body),
      )
      .timeout(_timeout);
  final data = jsonDecode(utf8.decode(res.bodyBytes));
  if (res.statusCode != 200) {
    final msg = (data is Map && data['error'] is Map) ? '${(data['error'] as Map)['message']}' : '${res.statusCode}';
    final code = (data is Map && data['error'] is Map) ? (data['error'] as Map)['code'] : null;
    // 2009/2010: rota bulunamadı (engeller yüzünden olabilir).
    if (code == 2009 || code == 2010) throw RouteException('Rota bulunamadı: $msg');
    if (res.statusCode == 401 || res.statusCode == 403) throw Exception('Rota anahtarı geçersiz.');
    throw Exception('openrouteservice: $msg');
  }
  final feature = ((data as Map)['features'] as List).first as Map;
  final coords = ((feature['geometry'] as Map)['coordinates'] as List)
      .map((c) => LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble()))
      .toList();
  final props = feature['properties'] as Map;
  final summary = (props['summary'] as Map?) ?? const {};
  final steps = <RouteStep>[];
  for (final seg in ((props['segments'] as List?) ?? const []).whereType<Map>()) {
    for (final st in ((seg['steps'] as List?) ?? const []).whereType<Map>()) {
      final name = '${st['name'] ?? ''}'.trim();
      final wp = (st['way_points'] as List?) ?? const [0];
      steps.add(RouteStep(
        '${st['instruction'] ?? ''}',
        name == '-' ? '' : name,
        ((st['distance'] as num?) ?? 0).toDouble(),
        ((wp.isEmpty ? 0 : wp.first) as num).toInt(),
      ));
    }
  }
  final distance = ((summary['distance'] as num?) ?? 0).toDouble();
  var duration = ((summary['duration'] as num?) ?? 0).toDouble();
  if (mode == 'engelsiz' && duration == 0) duration = distance / 0.9;
  return RouteData(coords, distance, duration, steps);
}

/// Noktanın çevresinde sekizgen (GeoJSON polygon koordinatları).
List<List<List<double>>> _octagon(LatLng c, double radius) {
  final ring = <List<double>>[];
  for (var i = 0; i < 8; i++) {
    final p = offsetPoint(c, radius, i * 45.0);
    ring.add([p.longitude, p.latitude]);
  }
  ring.add(ring.first);
  return [ring];
}

// ---------------------------------------------------------------- OSRM

Future<RoutePlan> _planWithOsrm(
    LatLng from, LatLng to, String mode, List<RouteObstacle> usable, List<RouteObstacle> all) async {
  final routes = await _osrm([from, to], mode, alternatives: true);
  final baseline = routes.first;
  if (usable.isEmpty || _hitsOn(baseline, usable).isEmpty) return _finish(baseline, baseline, usable, all, 'osrm');

  // 1) Alternatif rotalardan engelsiz olanı seç.
  RouteData? best;
  var bestHits = 1 << 30;
  for (final r in routes) {
    final h = _hitsOn(r, usable).length;
    if (h < bestHits || (h == bestHits && best != null && r.distance < best.distance)) {
      best = r;
      bestHits = h;
    }
  }
  if (bestHits == 0) return _finish(best!, baseline, usable, all, 'osrm');

  // 2) Sapma noktalarıyla dene: ilk engelin iki yanından, artan mesafelerle.
  var current = best!;
  for (var round = 0; round < 3; round++) {
    final hits = _hitsOn(current, usable);
    if (hits.isEmpty) break;
    final o = hits.first.obstacle;
    final n = nearestOnLine(o.point, current.points);
    final a = current.points[n.index];
    final b = current.points[min(n.index + 1, current.points.length - 1)];
    final heading = bearingBetween(a, b);
    RouteData? found;
    var foundHits = 1 << 30;
    for (final dist in [o.radius + 120, o.radius + 260, o.radius + 450]) {
      final candidates = <Future<List<RouteData>>>[
        for (final side in [90.0, -90.0])
          _osrm([from, offsetPoint(o.point, dist, heading + side), to], mode, alternatives: false)
              .catchError((Object _) => <RouteData>[]),
      ];
      for (final list in await Future.wait(candidates)) {
        for (final r in list) {
          final h = _hitsOn(r, usable).length;
          if (h < foundHits || (h == foundHits && found != null && r.distance < found.distance)) {
            found = r;
            foundHits = h;
          }
        }
      }
      if (foundHits == 0) break;
    }
    if (found == null || foundHits >= hits.length) break;
    current = found;
  }
  return _finish(current, baseline, usable, all, 'osrm');
}

Future<List<RouteData>> _osrm(List<LatLng> points, String mode, {required bool alternatives}) async {
  final server = mode == 'arac' ? 'routed-car' : 'routed-foot';
  final coords = points.map((p) => '${p.longitude.toStringAsFixed(6)},${p.latitude.toStringAsFixed(6)}').join(';');
  final uri = Uri.parse('https://routing.openstreetmap.de/$server/route/v1/driving/$coords').replace(queryParameters: {
    'overview': 'full',
    'geometries': 'geojson',
    'steps': 'true',
    'alternatives': alternatives ? '3' : 'false',
  });
  final res = await http.get(uri, headers: _headers).timeout(_timeout);
  if (res.statusCode != 200) {
    throw RouteException(res.statusCode == 429
        ? 'Rota servisi şu an yoğun. Birkaç saniye sonra tekrar dene.'
        : 'Rota servisi cevap vermedi (${res.statusCode}).');
  }
  final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
  if (data['code'] != 'Ok') throw RouteException('Bu iki nokta arasında yol bulunamadı.');
  final out = <RouteData>[];
  for (final r in ((data['routes'] as List?) ?? const []).whereType<Map>()) {
    final coordsList = ((r['geometry'] as Map)['coordinates'] as List)
        .map((c) => LatLng(((c as List)[1] as num).toDouble(), (c[0] as num).toDouble()))
        .toList();
    final steps = <RouteStep>[];
    var cursor = 0;
    for (final leg in ((r['legs'] as List?) ?? const []).whereType<Map>()) {
      for (final st in ((leg['steps'] as List?) ?? const []).whereType<Map>()) {
        final man = (st['maneuver'] as Map?) ?? const {};
        final loc = (man['location'] as List?) ?? const [];
        var idx = cursor;
        if (loc.length == 2) {
          final p = LatLng((loc[1] as num).toDouble(), (loc[0] as num).toDouble());
          idx = _indexNear(coordsList, p, cursor);
          cursor = idx;
        }
        final type = '${man['type'] ?? ''}';
        // Ara noktadaki "varış" adımları gösterilmez.
        if (type == 'arrive' && leg != (r['legs'] as List).last) continue;
        if (type == 'depart' && leg != (r['legs'] as List).first) continue;
        final name = '${st['name'] ?? ''}'.trim();
        steps.add(RouteStep(
          _osrmText(type, '${man['modifier'] ?? ''}', name, man['exit']),
          name,
          ((st['distance'] as num?) ?? 0).toDouble(),
          idx,
        ));
      }
    }
    final distance = ((r['distance'] as num?) ?? 0).toDouble();
    // Yaya için OSRM süresi bazen eksik gelir; 4,5 km/sa ile hesaplanır.
    final rawDuration = ((r['duration'] as num?) ?? 0).toDouble();
    final duration = mode == 'arac' ? rawDuration : max(rawDuration, distance / (mode == 'engelsiz' ? 0.9 : 1.25));
    out.add(RouteData(coordsList, distance, duration, steps));
  }
  if (out.isEmpty) throw RouteException('Bu iki nokta arasında yol bulunamadı.');
  return out;
}

int _indexNear(List<LatLng> line, LatLng p, int from) {
  var best = double.infinity;
  var bestIndex = from;
  final end = min(line.length, from + 400);
  for (var i = from; i < end; i++) {
    final d = metersBetween(line[i], p);
    if (d < best) {
      best = d;
      bestIndex = i;
    }
    if (d < 1) break;
  }
  return bestIndex;
}

String _osrmText(String type, String modifier, String street, Object? exit) {
  final dir = switch (modifier) {
    'left' => 'sola',
    'right' => 'sağa',
    'slight left' => 'hafif sola',
    'slight right' => 'hafif sağa',
    'sharp left' => 'keskin sola',
    'sharp right' => 'keskin sağa',
    'uturn' => 'geri',
    _ => 'düz',
  };
  final on = street.isEmpty ? '' : ' ($street)';
  switch (type) {
    case 'depart':
      return street.isEmpty ? 'Yola çık' : '$street üzerinden yola çık';
    case 'arrive':
      return 'Varış noktasına ulaştın';
    case 'roundabout':
    case 'rotary':
    case 'roundabout turn':
      return exit is num ? 'Dönel kavşaktan ${exit.toInt()}. çıkışı al$on' : 'Dönel kavşaktan geç$on';
    case 'continue':
    case 'new name':
      return dir == 'düz' ? 'Düz devam et$on' : '${_cap(dir)} devam et$on';
    case 'fork':
      return 'Yol ayrımında ${dir == 'düz' ? 'düz' : dir} devam et$on';
    case 'end of road':
      return 'Yolun sonunda ${dir == 'düz' ? 'devam et' : '$dir dön'}$on';
    case 'merge':
    case 'on ramp':
    case 'off ramp':
      return 'Yola katıl$on';
    default:
      if (dir == 'geri') return 'Geri dön$on';
      return dir == 'düz' ? 'Düz devam et$on' : '${_cap(dir)} dön$on';
  }
}

String _cap(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
