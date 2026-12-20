import 'package:geolocator/geolocator.dart';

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
