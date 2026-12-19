import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../theme.dart';

/// Haritalı ekranların ortak parçaları: gerçek konum, mesafe/yön hesabı
/// ve OpenStreetMap verisiyle gerçek Sakarya haritası (internet gerekir).

/// Benim konumum: telefonun gerçek konumu. Alınamazsa Sakarya merkez.
double get myLat => appState.lat;
double get myLng => appState.lng;

const double _earth = 6371000;

double _rad(double d) => d * pi / 180;

/// Benim konumumdan kuş uçuşu mesafe (metre).
int distanceTo(double lat, double lng) {
  final dLat = _rad(lat - myLat);
  final dLng = _rad(lng - myLng);
  final a = sin(dLat / 2) * sin(dLat / 2) +
      cos(_rad(myLat)) * cos(_rad(lat)) * sin(dLng / 2) * sin(dLng / 2);
  return (2 * _earth * asin(sqrt(a))).round();
}

/// Kuzeyden saat yönünde açı (derece).
double bearingTo(double lat, double lng) {
  final y = sin(_rad(lng - myLng)) * cos(_rad(lat));
  final x = cos(_rad(myLat)) * sin(_rad(lat)) -
      sin(_rad(myLat)) * cos(_rad(lat)) * cos(_rad(lng - myLng));
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

String directionName(double bearing) {
  const names = ['kuzey', 'kuzeydoğu', 'doğu', 'güneydoğu', 'güney', 'güneybatı', 'batı', 'kuzeybatı'];
  return names[((bearing + 22.5) % 360 ~/ 45)];
}

String distanceText(int m) =>
    m < 1000 ? '$m m' : '${(m / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

int walkMinutes(int m) => max(1, (m / 80).ceil());

/// Google Haritalar'da yürüyerek yol tarifi açar.
Future<bool> openDirections(double lat, double lng) {
  final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=$lat,$lng&travelmode=walking');
  return launchUrl(uri, mode: LaunchMode.externalApplication);
}

/// Telefonun arama ekranını numara yazılı olarak açar. Aramayı kullanıcı başlatır.
Future<bool> openDialer(String phone) {
  final digits = phone.replaceAll(RegExp(r'[^0-9+]'), '');
  return launchUrl(Uri(scheme: 'tel', path: digits));
}

class MapMarker {
  const MapMarker({
    required this.lat,
    required this.lng,
    required this.icon,
    required this.color,
    required this.label,
    this.selected = false,
    this.onTap,
  });

  final double lat;
  final double lng;
  final IconData icon;
  final Color color;
  final String label;
  final bool selected;
  final VoidCallback? onTap;
}

/// OpenStreetMap harita karoları. Uygulamada koyulaştırılarak gösterilir
/// (darkModeTileBuilder). Anahtar istemez.
const String mapTileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

/// Haritayı kullanan uygulamanın adı (karo sunucusu bunu ister).
const String mapUserAgent = 'com.example.afad';

/// Harita kaynağını gösteren küçük yazı. Kullanım koşulu gereği haritada durmalı.
Widget mapAttribution() => RichAttributionWidget(
      alignment: AttributionAlignment.bottomLeft,
      attributions: [
        TextSourceAttribution('OpenStreetMap katkıcıları'),
      ],
    );

/// Verilen yarıçap (metre) ekrana sığacak yakınlaştırma seviyesi.
double zoomForRadius(double meters, double pixels) {
  final metersPerPixel = meters / max(pixels, 60);
  final z = log(156543.03 * cos(_rad(myLat)) / metersPerPixel) / ln2;
  return z.clamp(11.0, 17.5).toDouble();
}

/// Benim konumum: mavi nokta.
Marker myLocationMarker() => Marker(
      point: LatLng(myLat, myLng),
      width: 26,
      height: 26,
      child: IgnorePointer(
        child: Container(
          decoration: BoxDecoration(
            color: const Color(0xFF2F6FE0),
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 4),
            boxShadow: const [BoxShadow(color: Color(0x662F6FE0), blurRadius: 12, spreadRadius: 4)],
          ),
        ),
      ),
    );

/// Gerçek harita: ortada ben, çevrede işaretler. onTapMap verilirse haritaya
/// dokunulan yerin koordinatı bildirilir (ör. yeni tehlike işaretlemek için).
class AreaMap extends StatelessWidget {
  const AreaMap({
    super.key,
    required this.markers,
    this.onTapMap,
    this.minRadiusMeters = 400,
    this.hint,
  });

  final List<MapMarker> markers;
  final void Function(double lat, double lng)? onTapMap;
  final double minRadiusMeters;

  /// Haritanın üstünde gösterilecek kısa yönerge.
  final String? hint;

  @override
  Widget build(BuildContext context) {
    // Konum değişince harita yeniden çizilsin.
    AppScope.of(context);
    final onTapMap = this.onTapMap;
    final hint = this.hint;
    var maxDist = minRadiusMeters;
    for (final m in markers) {
      maxDist = max(maxDist, distanceTo(m.lat, m.lng).toDouble());
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 1.25,
        child: LayoutBuilder(
          builder: (context, box) {
            final half = min(box.maxWidth, box.maxHeight) / 2 - 30;
            return Stack(
              children: [
                Positioned.fill(
                  child: FlutterMap(
                    key: ValueKey('map-$myLat-$myLng'),
                    options: MapOptions(
                      initialCenter: LatLng(myLat, myLng),
                      initialZoom: zoomForRadius(maxDist * 1.1, half),
                      backgroundColor: const Color(0xFF182636),
                      interactionOptions: const InteractionOptions(
                        flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                      ),
                      onTap: onTapMap == null
                          ? null
                          : (tapPosition, point) => onTapMap(point.latitude, point.longitude),
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: mapTileUrl,
                        userAgentPackageName: mapUserAgent,
                        maxZoom: 19,
                        tileBuilder: darkModeTileBuilder,
                      ),
                      MarkerLayer(
                        markers: [
                          myLocationMarker(),
                          for (final m in markers) _toMarker(m),
                        ],
                      ),
                      mapAttribution(),
                    ],
                  ),
                ),
                if (hint != null)
                  Positioned(
                    left: 10,
                    right: 10,
                    top: 10,
                    child: IgnorePointer(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xE60C141D),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Text(hint,
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  Marker _toMarker(MapMarker m) {
    final size = m.selected ? 44.0 : 34.0;
    return Marker(
      point: LatLng(m.lat, m.lng),
      width: size,
      height: size,
      child: Semantics(
        button: m.onTap != null,
        label: m.label,
        child: GestureDetector(
          onTap: m.onTap,
          child: Container(
            decoration: BoxDecoration(
              color: m.color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: m.selected ? 4 : 3),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 6)],
            ),
            child: Icon(m.icon, color: Colors.white, size: m.selected ? 24 : 18),
          ),
        ),
      ),
    );
  }
}
