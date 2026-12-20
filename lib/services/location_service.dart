import 'dart:convert';

import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

/// Konum isteğinin sonucu. real false ise varsayılan konum kullanılıyor.
class LocationResult {
  const LocationResult(this.lat, this.lng, {required this.real, this.error});

  final double lat;
  final double lng;
  final bool real;
  final String? error;
}

/// Konum alınamazsa kullanılan nokta: Sakarya merkez.
const double defaultLat = 40.7600;
const double defaultLng = 30.3640;

/// Telefonun ya da tarayıcının gerçek konumunu ister.
Future<LocationResult> fetchLocation() async {
  LocationResult fallback(String why) =>
      LocationResult(defaultLat, defaultLng, real: false, error: why);
  try {
    if (!await Geolocator.isLocationServiceEnabled()) {
      return fallback('Konum servisi kapalı');
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      return fallback('Konum izni verilmedi');
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
    return LocationResult(position.latitude, position.longitude, real: true);
  } catch (_) {
    return fallback('Konum alınamadı');
  }
}

/// Koordinatın semt ve il adını OpenStreetMap'ten (Nominatim) bulur,
/// ör. "Sakarya, Serdivan". Bulunamazsa null.
Future<String?> fetchPlaceName(double lat, double lng) async {
  try {
    final uri = Uri.parse('https://nominatim.openstreetmap.org/reverse').replace(queryParameters: {
      'format': 'jsonv2',
      'lat': lat.toStringAsFixed(5),
      'lon': lng.toStringAsFixed(5),
      'zoom': '14',
      'accept-language': 'tr',
    });
    final response = await http.get(uri).timeout(const Duration(seconds: 8));
    if (response.statusCode != 200) return null;
    final data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    final a = (data['address'] as Map?)?.cast<String, dynamic>() ?? const {};
    final city = (a['province'] ?? a['state'] ?? a['city']) as String?;
    final district = (a['town'] ?? a['county'] ?? a['city_district'] ?? a['suburb']) as String?;
    final parts = [
      if (city != null) city,
      if (district != null && district != city) district,
    ];
    return parts.isEmpty ? null : parts.join(', ');
  } catch (_) {
    return null;
  }
}
