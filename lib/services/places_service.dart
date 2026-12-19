import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../theme.dart';

/// Gerçek yer türleri. Veri OpenStreetMap'ten (Overpass API) gelir.
enum PlaceKind {
  gathering('Toplanma alanı', Icons.groups, AppColors.safe),
  hospital('Hastane', Icons.local_hospital, AppColors.emergency),
  pharmacy('Eczane', Icons.local_pharmacy, AppColors.info),
  defibrillator('Defibrilatör (OED)', Icons.favorite, Color(0xFFE5484D)),
  water('İçme suyu', Icons.water_drop, Color(0xFF4FA3E0));

  const PlaceKind(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

/// OpenStreetMap'ten gelen gerçek bir yer.
class RealPlace {
  const RealPlace({
    required this.id,
    required this.kind,
    required this.name,
    required this.address,
    required this.lat,
    required this.lng,
    this.phone,
    this.openingHours,
    this.hasName = true,
  });

  final String id;
  final PlaceKind kind;
  final String name;
  final String address;
  final double lat;
  final double lng;
  final String? phone;

  /// OSM'deki açılış saatleri, ör. "Mo-Fr 08:30-19:00".
  final String? openingHours;

  /// false ise OSM'de adı yok, türünün adı gösteriliyor.
  final bool hasName;
}

/// Overpass sunucuları. Hepsine aynı anda sorulur, ilk gelen cevap kullanılır.
const List<String> _servers = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
  'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
];

/// Konumun çevresindeki gerçek yerleri OpenStreetMap'ten getirir.
/// İnternet yoksa son kaydedilen liste döner (fromCache: true).
/// Hiçbiri yoksa istisna fırlatır.
Future<({List<RealPlace> places, bool fromCache})> fetchNearbyPlaces(double lat, double lng,
    {int radius = 4000}) async {
  final around = '(around:$radius,${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)})';
  final query = '[out:json][timeout:20];('
      'nwr["emergency"="assembly_point"]$around;'
      'nwr["amenity"="hospital"]$around;'
      'node["amenity"="pharmacy"]$around;'
      'node["emergency"="defibrillator"]$around;'
      'node["amenity"="drinking_water"]$around;'
      ');out center tags;';

  try {
    final elements = await _firstAnswer(query);
    final places = _parseAll(elements);
    _saveCache(elements);
    return (places: places, fromCache: false);
  } catch (e) {
    final cached = await _loadCache();
    if (cached != null) return (places: _parseAll(cached), fromCache: true);
    rethrow;
  }
}

/// Tüm sunuculara birden sorar; ilk başarılı cevabı döndürür.
Future<List> _firstAnswer(String query) {
  final completer = Completer<List>();
  var failures = 0;
  Object? lastError;
  for (final server in _servers) {
    final uri = Uri.parse(server).replace(queryParameters: {'data': query});
    http.get(uri).timeout(const Duration(seconds: 25)).then((response) {
      if (response.statusCode != 200) throw 'Sunucu cevabı ${response.statusCode}';
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
      final elements = (data['elements'] as List?) ?? const [];
      if (!completer.isCompleted) completer.complete(elements);
    }).catchError((Object e) {
      lastError = e;
      failures++;
      if (failures == _servers.length && !completer.isCompleted) {
        completer.completeError(Exception('Yerler alınamadı: $lastError'));
      }
    });
  }
  return completer.future;
}

List<RealPlace> _parseAll(List elements) {
  final places = <RealPlace>[];
  final seen = <String>{};
  for (final e in elements) {
    if (e is! Map) continue;
    final place = _parse(e.cast<String, dynamic>());
    if (place == null) continue;
    // Aynı yer hem bina hem nokta olarak işaretlenmiş olabilir.
    final key = '${place.kind.name}|${place.name}|${place.lat.toStringAsFixed(3)}';
    if (place.hasName && !seen.add(key)) continue;
    places.add(place);
  }
  return places;
}

const _cacheKey = 'places_cache_v1';

/// Son listeyi telefona kaydeder: internet kesilince de gösterilebilsin.
Future<void> _saveCache(List elements) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_cacheKey, jsonEncode(elements));
  } catch (_) {}
}

Future<List?> _loadCache() async {
  try {
    final text = (await SharedPreferences.getInstance()).getString(_cacheKey);
    return text == null ? null : jsonDecode(text) as List;
  } catch (_) {
    return null;
  }
}

RealPlace? _parse(Map<String, dynamic> e) {
  final tags = (e['tags'] as Map?)?.cast<String, dynamic>() ?? const <String, dynamic>{};
  final center = e['center'] as Map?;
  final lat = (e['lat'] ?? center?['lat']) as num?;
  final lng = (e['lon'] ?? center?['lon']) as num?;
  if (lat == null || lng == null) return null;

  final PlaceKind kind;
  if (tags['emergency'] == 'assembly_point') {
    kind = PlaceKind.gathering;
  } else if (tags['amenity'] == 'hospital') {
    kind = PlaceKind.hospital;
  } else if (tags['amenity'] == 'pharmacy') {
    kind = PlaceKind.pharmacy;
  } else if (tags['emergency'] == 'defibrillator') {
    kind = PlaceKind.defibrillator;
  } else if (tags['amenity'] == 'drinking_water') {
    kind = PlaceKind.water;
  } else {
    return null;
  }

  final rawName = (tags['name:tr'] ?? tags['name']) as String?;
  final name = (rawName == null || rawName.trim().isEmpty) ? kind.label : rawName.trim();

  final street = tags['addr:street'] as String?;
  final number = tags['addr:housenumber'] as String?;
  final district = (tags['addr:district'] ?? tags['addr:suburb'] ?? tags['addr:neighbourhood']) as String?;
  final parts = <String>[
    if (street != null) number == null ? street : '$street No: $number',
    if (district != null) district,
  ];
  final location = tags['defibrillator:location'] as String?;
  final address = parts.isNotEmpty ? parts.join(', ') : (location ?? '');

  return RealPlace(
    id: '${e['type']}/${e['id']}',
    kind: kind,
    name: name,
    address: address,
    lat: lat.toDouble(),
    lng: lng.toDouble(),
    phone: (tags['phone'] ?? tags['contact:phone']) as String?,
    openingHours: tags['opening_hours'] as String?,
    hasName: rawName != null && rawName.trim().isNotEmpty,
  );
}
