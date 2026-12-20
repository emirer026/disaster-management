import 'package:flutter/material.dart';

import '../app_state.dart';
import '../services/places_service.dart';
import '../theme.dart';
import '../widgets.dart';
import 'map_common.dart';
import 'nearby_screen.dart';

/// Alan ekipmanları: yakındaki gerçek defibrilatörler (OED), içme suyu
/// noktaları ve toplanma alanları. Veri OpenStreetMap'ten gelir.
/// Toplanma alanlarındaki stok (çadır, battaniye) için açık veri yok;
/// AFAD ekibi panelden girince burada görünecek.

const Set<PlaceKind> _kinds = {PlaceKind.defibrillator, PlaceKind.water, PlaceKind.gathering};

class EquipmentScreen extends StatefulWidget {
  const EquipmentScreen({super.key});

  @override
  State<EquipmentScreen> createState() => _EquipmentScreenState();
}

class _EquipmentScreenState extends State<EquipmentScreen> {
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
    final items = state.placesOf(_filter == null ? _kinds : {_filter!})
      ..sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final shown = items.take(30).toList();
    RealPlace? selected;
    for (final p in shown) {
      if (p.id == _selectedId) selected = p;
    }
    final loading = state.placesLoading || state.locating;
    final nearestAed = state.placesOf({PlaceKind.defibrillator})
      ..sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));

    return Scaffold(
      appBar: AppBar(title: const Text('Alan ekipmanları')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const LocationStatusBar(),
          const SizedBox(height: 12),
          if (!loading && state.placesError == null)
            Panel(
              color: nearestAed.isEmpty ? AppColors.warningSoft : AppColors.emergencySoft,
              child: Row(
                children: [
                  const Icon(Icons.favorite, color: AppColors.emergency, size: 28),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      nearestAed.isEmpty
                          ? 'Yakında kayıtlı defibrilatör (OED) bulunamadı.'
                          : 'En yakın defibrilatör: ${nearestAed.first.name}, '
                              '${distanceText(distanceTo(nearestAed.first.lat, nearestAed.first.lng))}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
            ),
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
            minRadiusMeters: 500,
            markers: [
              for (final p in shown.take(25))
                MapMarker(
                  lat: p.lat,
                  lng: p.lng,
                  icon: p.kind.icon,
                  color: p.name == state.meetingPoint ? AppColors.info : p.kind.color,
                  label: p.name,
                  selected: p == selected,
                  onTap: () => setState(() => _selectedId = p.id),
                ),
            ],
          ),
          const SectionTitle('Yakından uzağa'),
          if (loading)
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
            const NoteText('Bu türde yakında kayıtlı nokta bulunamadı.')
          else
            for (final p in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PointCard(
                  place: p,
                  selected: p == selected,
                  isMeetingPoint: p.name == state.meetingPoint,
                  onTap: () => setState(() => _selectedId = p.id),
                ),
              ),
          if (!loading &&
              state.placesError == null &&
              state.places.isNotEmpty &&
              state.placesOf({PlaceKind.gathering}).isEmpty) ...[
            const SizedBox(height: 4),
            const OfficialGatheringPanel(),
          ],
          const NoteText('Noktalar OpenStreetMap verisidir, eksik olabilir. Toplanma alanlarındaki '
              'çadır, battaniye gibi stoklar AFAD ekibi panelden girince burada görünecek.'),
        ],
      ),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({
    required this.place,
    required this.selected,
    required this.isMeetingPoint,
    required this.onTap,
  });

  final RealPlace place;
  final bool selected;
  final bool isMeetingPoint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = place;
    final distance = distanceTo(p.lat, p.lng);
    final hours = p.openingHours;
    return Material(
      color: AppColors.surface,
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: (isMeetingPoint ? AppColors.info : p.kind.color).withAlpha(45),
                      borderRadius: BorderRadius.circular(AppRadius.md),
                    ),
                    child: Icon(p.kind.icon, color: isMeetingPoint ? AppColors.info : p.kind.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        Text(
                          p.address.isEmpty ? p.kind.label : '${p.kind.label} · ${p.address}',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(distanceText(distance),
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      Text('${walkMinutes(distance)} dk',
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ],
              ),
              if (hours != null || isMeetingPoint) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (hours != null)
                      Tag('Erişim: $hours', color: AppColors.muted, background: AppColors.track),
                    if (isMeetingPoint)
                      const Tag('Aile buluşma noktan',
                          color: AppColors.info, background: AppColors.infoSoft),
                  ],
                ),
              ],
              if (selected) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                      onPressed: () => openDirections(p.lat, p.lng),
                      icon: const Icon(Icons.directions_walk),
                      label: const Text('Yol tarifi'),
                    ),
                    if (p.kind == PlaceKind.gathering)
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                        onPressed: () {
                          appState.setMeetingPoint(isMeetingPoint ? null : p.name);
                          showMessage(
                              context,
                              isMeetingPoint
                                  ? 'Buluşma noktası kaldırıldı'
                                  : '${p.name} ailenin buluşma noktası oldu');
                        },
                        icon: Icon(isMeetingPoint ? Icons.close : Icons.family_restroom),
                        label: Text(isMeetingPoint ? 'Buluşma noktasını kaldır' : 'Buluşma noktası yap'),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
