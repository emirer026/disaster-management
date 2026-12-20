import 'dart:math';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app_state.dart';
import '../services/places_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'equipment_screen.dart';
import 'map_common.dart';

/// Yakınımdakiler: gerçek toplanma alanı, hastane ve eczaneler.
/// Konum telefondan, yerler OpenStreetMap'ten gelir. İnternet gerekir.

/// AFAD'ın resmi toplanma alanı sorgulaması (e-Devlet).
const String afadGatheringUrl =
    'https://www.turkiye.gov.tr/afet-ve-acil-durum-yonetimi-acil-toplanma-alani-sorgulama';

const Set<PlaceKind> _kinds = {PlaceKind.gathering, PlaceKind.hospital, PlaceKind.pharmacy};

class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  PlaceKind? _filter;
  String? _selectedId;

  @override
  void initState() {
    super.initState();
    // Çizim bittikten sonra başlat (çizim sırasında durum değişmesin).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.places.isEmpty && !appState.placesLoading && !appState.locating) {
        appState.refreshLocation();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final places = state
        .placesOf(_filter == null ? _kinds : {_filter!})
      ..sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final shown = places.take(40).toList();
    RealPlace? selected;
    for (final p in shown) {
      if (p.id == _selectedId) selected = p;
    }
    final noGathering = !state.placesLoading &&
        state.placesError == null &&
        state.places.isNotEmpty &&
        state.placesOf({PlaceKind.gathering}).isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yakınımdakiler'),
        actions: [
          IconButton(
            tooltip: 'Konumu ve listeyi yenile',
            onPressed: state.locating || state.placesLoading ? null : state.refreshLocation,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const LocationStatusBar(),
          if (state.placesFromCache && !state.placesLoading)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Row(
                children: [
                  Icon(Icons.wifi_off, size: 18, color: AppColors.warning),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text('İnternet yok: son kaydedilen liste gösteriliyor',
                        style: TextStyle(
                            fontSize: 14, color: AppColors.warning, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          if (state.meetingPoint != null) ...[
            const SizedBox(height: 12),
            Panel(
              color: AppColors.safeSoft,
              child: Row(
                children: [
                  const Icon(Icons.family_restroom, color: AppColors.safe),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Aile buluşma noktan: ${state.meetingPoint}',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Hepsi'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final kind in _kinds)
                ChoiceChip(
                  avatar: Icon(kind.icon, size: 18, color: kind.color),
                  label: Text(kind.label),
                  selected: _filter == kind,
                  onSelected: (_) => setState(() => _filter = kind),
                ),
            ],
          ),
          const SizedBox(height: 12),
          AreaMap(
            minRadiusMeters: 300,
            markers: [
              for (final p in shown.take(25))
                MapMarker(
                  lat: p.lat,
                  lng: p.lng,
                  icon: p.kind.icon,
                  color: p.kind.color,
                  label: p.name,
                  selected: p == selected,
                  onTap: () => setState(() => _selectedId = p.id),
                ),
            ],
          ),
          if (selected != null) ...[
            const SizedBox(height: 12),
            _PlaceDetail(place: selected, isMeetingPoint: state.meetingPoint == selected.name),
          ],
          if (noGathering && (_filter == null || _filter == PlaceKind.gathering)) ...[
            const SizedBox(height: 12),
            const OfficialGatheringPanel(),
          ],
          const SectionTitle('Yakından uzağa'),
          if (state.placesLoading || state.locating)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (state.placesError != null)
            Panel(
              color: AppColors.emergencySoft,
              child: Row(
                children: [
                  const Icon(Icons.wifi_off, color: AppColors.emergency),
                  const SizedBox(width: 12),
                  Expanded(child: Text(state.placesError!)),
                  TextButton(onPressed: state.loadPlaces, child: const Text('Tekrar dene')),
                ],
              ),
            )
          else if (shown.isEmpty)
            const NoteText('Bu türde yakında kayıtlı yer bulunamadı.')
          else
            for (final p in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _PlaceRow(
                  place: p,
                  selected: p == selected,
                  onTap: () => setState(() => _selectedId = p.id),
                ),
              ),
          const NoteText('Yerler OpenStreetMap verisidir, eksik ya da eski olabilir. '
              'Eczanelerin nöbet bilgisi bu listede yok.'),
        ],
      ),
    );
  }
}

/// Konumun gerçek mi varsayılan mı olduğunu gösteren satır.
class LocationStatusBar extends StatelessWidget {
  const LocationStatusBar({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final String text;
    final Color color;
    final IconData icon;
    if (state.locating) {
      text = 'Konumun alınıyor...';
      color = AppColors.muted;
      icon = Icons.my_location;
    } else if (state.locationReal) {
      text = 'Gerçek konumun kullanılıyor';
      color = AppColors.safe;
      icon = Icons.my_location;
    } else {
      text = '${state.locationError ?? 'Konum alınamadı'}. Sakarya merkez gösteriliyor.';
      color = AppColors.warning;
      icon = Icons.location_disabled;
    }
    return Row(
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(fontSize: 14, color: color, fontWeight: FontWeight.w700)),
        ),
        if (!state.locationReal && !state.locating)
          TextButton(onPressed: state.refreshLocation, child: const Text('Konumu dene')),
      ],
    );
  }
}

/// OSM'de toplanma alanı yoksa AFAD'ın resmi sorgusuna yönlendirir.
class OfficialGatheringPanel extends StatelessWidget {
  const OfficialGatheringPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: AppColors.warningSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Yakında kayıtlı toplanma alanı bulunamadı',
              style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.warning)),
          const SizedBox(height: 4),
          const Text(
              'Resmi toplanma alanların AFAD\'ın e-Devlet sorgusunda. Oradan öğrenip aile buluşma noktası yapabilirsin.',
              style: TextStyle(fontSize: 14, height: 1.35)),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
            onPressed: () => launchUrl(Uri.parse(afadGatheringUrl),
                mode: LaunchMode.externalApplication),
            icon: const Icon(Icons.open_in_new),
            label: const Text('e-Devlet\'te sorgula'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Seçili yer ve liste
// ---------------------------------------------------------------------------

class _PlaceDetail extends StatelessWidget {
  const _PlaceDetail({required this.place, required this.isMeetingPoint});

  final RealPlace place;
  final bool isMeetingPoint;

  @override
  Widget build(BuildContext context) {
    final distance = distanceTo(place.lat, place.lng);
    final bearing = bearingTo(place.lat, place.lng);
    final phone = place.phone;
    final hours = place.openingHours;
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(place.kind.icon, color: place.kind.color, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text(
                      place.address.isEmpty ? place.kind.label : '${place.kind.label} · ${place.address}',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Transform.rotate(
                angle: bearing * pi / 180,
                child: const Icon(Icons.navigation, color: Color(0xFF2F6FE0), size: 36),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${distanceText(distance)} ${directionName(bearing)} yönünde',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('Yürüyerek yaklaşık ${walkMinutes(distance)} dk (kuş uçuşu)',
                        style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              Tag(hours == null ? 'Saat bilgisi yok' : 'Saatler: $hours',
                  color: AppColors.muted, background: AppColors.track),
              if (isMeetingPoint)
                const Tag('Aile buluşma noktan',
                    color: AppColors.info, background: AppColors.infoSoft),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () => openDirections(place.lat, place.lng),
                icon: const Icon(Icons.directions_walk),
                label: const Text('Yol tarifi'),
              ),
              if (phone != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => openDialer(phone),
                  icon: const Icon(Icons.phone),
                  label: Text(phone),
                ),
              if (place.kind == PlaceKind.gathering) ...[
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const EquipmentScreen())),
                  icon: const Icon(Icons.inventory_2),
                  label: const Text('Yakındaki ekipman'),
                ),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () {
                    appState.setMeetingPoint(isMeetingPoint ? null : place.name);
                    showMessage(
                      context,
                      isMeetingPoint
                          ? 'Buluşma noktası kaldırıldı'
                          : '${place.name} ailenin buluşma noktası oldu',
                    );
                  },
                  icon: Icon(isMeetingPoint ? Icons.close : Icons.family_restroom),
                  label: Text(isMeetingPoint ? 'Buluşma noktasını kaldır' : 'Aile buluşma noktası yap'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _PlaceRow extends StatelessWidget {
  const _PlaceRow({required this.place, required this.selected, required this.onTap});

  final RealPlace place;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final distance = distanceTo(place.lat, place.lng);
    return Material(
      color: selected ? AppColors.infoSoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(
            color: selected ? AppColors.info : AppColors.hairline, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: place.kind.color.withAlpha(45),
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(place.kind.icon, color: place.kind.color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(place.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      place.address.isEmpty ? place.kind.label : place.address,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(distanceText(distance), style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${walkMinutes(distance)} dk',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
