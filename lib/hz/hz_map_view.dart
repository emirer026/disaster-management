import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'hz_data.dart';
import 'hz_geo.dart';
import 'hz_map_data.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// Canlı harita (OpenStreetMap) ve haritalı ekranların ortak parçaları.

/// Haritada neler gösterilsin.
class MapLayers {
  const MapLayers({
    this.incidents = true,
    this.places = true,
    this.corridors = true,
    this.vehicles = false,
    this.requests = false,
    this.volunteers = false,
    this.onlyRoads = false,
    this.onlyDangers = false,
    this.summary = false,
  });

  final bool incidents;
  final bool places;
  final bool corridors;
  final bool vehicles;
  final bool requests;
  final bool volunteers;

  /// Yalnızca yol kapanmaları / açılmaları.
  final bool onlyRoads;

  /// Yalnızca tehlikeler (gaz, yangın...).
  final bool onlyDangers;

  /// Gün özeti: seçilen aralıktaki tüm bildirimler (çözülenler soluk).
  final bool summary;
}

/// Vatandaş haritasının katman seçimi.
MapLayers citizenLayers(String layer, {bool summary = false}) => switch (layer) {
      'Kapalı yollar' => const MapLayers(places: false, corridors: false, onlyRoads: true),
      'Tehlikeler' => const MapLayers(places: false, corridors: false, onlyDangers: true),
      'Toplanma alanları' => const MapLayers(incidents: false, corridors: false),
      'Koridorlar' => const MapLayers(incidents: true, places: true, corridors: true, vehicles: true),
      _ => MapLayers(summary: summary),
    };

/// Yetkili haritasının katman seçimi.
MapLayers adminLayers(String layer, {bool summary = false}) => switch (layer) {
      'Tehlikeler' => const MapLayers(places: false, corridors: false),
      'Erişilebilir ulaşım' => const MapLayers(incidents: true, places: true, corridors: true, vehicles: true),
      'İlaç & Sağlık' || 'Su & Gıda' || 'Çadır & Barınma' => const MapLayers(
          incidents: false, places: true, corridors: false, requests: true, volunteers: true),
      _ => MapLayers(vehicles: true, requests: true, volunteers: true, summary: summary),
    };

class HzMapView extends StatefulWidget {
  const HzMapView({
    super.key,
    required this.layers,
    this.admin = false,
    this.showControls = true,
    this.initialFit = const [],
    this.interactive = true,
  });

  final MapLayers layers;
  final bool admin;
  final bool showControls;

  /// İlk açılışta sığdırılacak noktalar (boşsa konumum ya da Sakarya merkez).
  final List<LatLng> initialFit;
  final bool interactive;

  @override
  State<HzMapView> createState() => _HzMapViewState();
}

class _HzMapViewState extends State<HzMapView> {
  final MapController _controller = MapController();
  bool _ready = false;
  int _appliedTick = -1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fit(List<LatLng> pts) {
    if (!_ready || pts.isEmpty) return;
    var spread = 0.0;
    for (final p in pts) {
      spread = max(spread, metersBetween(pts.first, p));
    }
    if (pts.length == 1 || spread < 30) {
      _controller.move(pts.first, 16);
    } else {
      _controller.fitCamera(CameraFit.coordinates(
        coordinates: pts,
        padding: const EdgeInsets.fromLTRB(36, 56, 36, 36),
        maxZoom: 17,
      ));
    }
  }

  void _applyPending(HzMap m) {
    if (!_ready || _appliedTick == m.fitTick) return;
    _appliedTick = m.fitTick;
    _fit(m.fitPoints);
  }

  void _zoom(double delta) {
    if (!_ready) return;
    final cam = _controller.camera;
    _controller.move(cam.center, (cam.zoom + delta).clamp(4.0, 19.0));
  }

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _applyPending(m);
    });

    return Stack(
      children: [
        Positioned.fill(
          child: FlutterMap(
            mapController: _controller,
            options: MapOptions(
              initialCenter: m.myPoint ?? sakaryaCenter,
              initialZoom: 13.5,
              minZoom: 4,
              maxZoom: 19,
              backgroundColor: C.stone100,
              interactionOptions: InteractionOptions(
                flags: widget.interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
              ),
              onTap: (_, p) => m.onMapTap(p),
              onMapReady: () {
                _ready = true;
                if (widget.initialFit.isNotEmpty) {
                  _fit(widget.initialFit);
                  _appliedTick = m.fitTick;
                } else {
                  _applyPending(m);
                }
              },
            ),
            children: [
              TileLayer(
                urlTemplate: mapTileUrl,
                fallbackUrl: mapTileFallbackUrl,
                userAgentPackageName: mapUserAgent,
                maxZoom: 19,
              ),
              if (widget.layers.corridors) PolylineLayer(polylines: _corridorLines(m)),
              CircleLayer(circles: _dangerZones(m)),
              PolylineLayer(polylines: _routeLines(m)),
              MarkerLayer(markers: _markers(s)),
              RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [TextSourceAttribution('OpenStreetMap katkıcıları')],
              ),
            ],
          ),
        ),
        if (widget.showControls)
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                MapRoundButton(icon: Lu.plus, onTap: () => _zoom(1)),
                const SizedBox(height: 8),
                MapRoundButton(icon: Lu.minus, onTap: () => _zoom(-1)),
                const SizedBox(height: 8),
                MapRoundButton(
                  icon: Lu.locateFixed,
                  busy: m.locating,
                  onTap: () => m.locate(),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // ---------------------------------------------------------------- katmanlar

  List<Polyline> _corridorLines(HzMap m) => [
        for (final c in m.corridors)
          if (c.points.length > 1)
            Polyline(
              points: c.points,
              strokeWidth: m.selectedKind == 'corridor' && m.selectedId == c.id ? 8 : 6,
              color: _corridorColor(c, m),
              borderStrokeWidth: 2,
              borderColor: op(C.white, 90),
            ),
      ];

  static Color _corridorColor(Corridor c, HzMap m) {
    if (c.status == 2) return C.rose600;
    if (c.status == 1 || m.corridorBlocks(c).isNotEmpty) return C.amber500;
    return C.emerald500;
  }

  List<CircleMarker> _dangerZones(HzMap m) {
    if (!widget.layers.incidents || widget.layers.onlyRoads) return const [];
    return [
      for (final o in m.obstacles)
        if (o.radius >= 35)
          CircleMarker(
            point: o.point,
            radius: o.radius,
            useRadiusInMeter: true,
            color: op(o.blocksRoad ? C.rose500 : C.orange600, 16),
            borderColor: op(o.blocksRoad ? C.rose500 : C.orange600, 60),
            borderStrokeWidth: 1.5,
          ),
    ];
  }

  List<Polyline> _routeLines(HzMap m) {
    final out = <Polyline>[];
    final plan = m.plan;
    if (plan != null && (m.mode == 'route' || widget.admin)) {
      if (plan.changed) {
        out.add(Polyline(
          points: plan.baseline.points,
          strokeWidth: 4,
          color: op(C.stone500, 70),
          pattern: StrokePattern.dashed(segments: const [10.0, 8.0]),
        ));
      }
      out.add(Polyline(
        points: plan.route.points,
        strokeWidth: 7,
        color: plan.stillBlocked.isEmpty ? C.emerald600 : C.amber600,
        borderStrokeWidth: 2.5,
        borderColor: C.white,
      ));
    }
    if (m.mode == 'addCorridor' && m.corridorFrom != null && m.corridorTo != null) {
      out.add(Polyline(
        points: [m.corridorFrom!, m.corridorTo!],
        strokeWidth: 3,
        color: op(C.emerald600, 70),
        pattern: StrokePattern.dashed(segments: const [8.0, 8.0]),
      ));
    }
    return out;
  }

  List<Marker> _markers(HzState s) {
    final m = s.map;
    final l = widget.layers;
    final out = <Marker>[];
    bool sel(String kind, String id) => m.selectedKind == kind && m.selectedId == id;

    if (l.places) {
      for (final p in m.places) {
        out.add(_dot(p.point, p.kind.icon, p.kind.color, selected: sel('place', p.id),
            onTap: () => m.select('place', p.id)));
      }
    }

    if (l.incidents) {
      final list = l.summary
          ? m.summaryIncidents.where((i) => i.point != null).toList()
          : (widget.admin ? m.allActiveIncidents : m.activeIncidents);
      // Yıkılan binalar tek işaretle (kaç kişinin bildirdiğiyle) gösterilir.
      if (!l.onlyDangers) {
        for (final c in m.collapseClusters) {
          if (!c.incidents.any((i) => list.contains(i))) continue;
          final public = m.isClusterPublic(c);
          out.add(Marker(
            point: c.center,
            width: 50,
            height: 50,
            child: GestureDetector(
              onTap: () => m.select('incident', c.id),
              child: _CountMarker(
                count: c.count,
                color: c.approved ? C.rose700 : (public ? C.rose600 : C.stone500),
                selected: sel('incident', c.id),
                faded: !public,
              ),
            ),
          ));
        }
      }
      for (final i in list) {
        if (i.type.key == 'enkaz') continue;
        final cleared = m.isCleared(i) || !i.active;
        if (l.onlyRoads && !(i.type.blocksRoad || i.type.isOpenRoad)) continue;
        if (l.onlyDangers && (i.type.blocksRoad || i.type.isOpenRoad)) continue;
        out.add(_dot(i.point!, i.type.icon, i.type.color,
            faded: cleared, selected: sel('incident', i.id), onTap: () => m.select('incident', i.id)));
      }
    }

    if (l.vehicles) {
      for (final v in m.vehicles) {
        if (v.point == null || v.status == 2) continue;
        out.add(_dot(v.point!, v.accessible ? Lu.accessibility : Lu.truck, v.status == 1 ? C.sky600 : C.indigo600,
            selected: sel('vehicle', v.id), onTap: () => m.select('vehicle', v.id)));
      }
    }

    if (l.volunteers && widget.admin) {
      for (final v in s.volunteers) {
        final p = m.volunteerPoints[v.uid];
        if (p == null) continue;
        out.add(_dot(p, Lu.userCheck, C.emerald700, selected: sel('volunteer', v.uid),
            onTap: () => m.select('volunteer', v.uid)));
      }
    }

    if (l.requests && widget.admin) {
      for (final r in s.adminRequests) {
        if (!r.hasPoint || r.statusIndex >= 3) continue;
        if (!requestInCategory(r, m.layer)) continue;
        final score = priorityOf(r);
        out.add(Marker(
          point: LatLng(r.lat!, r.lng!),
          width: 46,
          height: 46,
          child: GestureDetector(
            onTap: () => m.select('request', r.docId),
            child: _ScoreBadge(score: score.value, color: score.color, selected: sel('request', r.docId)),
          ),
        ));
      }
    }

    // Seçim ve rota uçları
    if ((m.mode == 'report' || m.mode == 'addPlace') && m.pickPoint != null) {
      final color = m.mode == 'report' ? incidentType(m.reportType).color : placeKind(m.placeKindKey).color;
      out.add(_pin(m.pickPoint!, color));
    }
    if (m.mode == 'addCorridor') {
      if (m.corridorFrom != null) out.add(_dot(m.corridorFrom!, Lu.circleDot, C.stone900, selected: true));
      if (m.corridorTo != null) out.add(_dot(m.corridorTo!, Lu.flag, C.emerald600, selected: true));
    }
    if (m.mode == 'route' || (widget.admin && m.plan != null)) {
      if (m.routeFrom != null) out.add(_dot(m.routeFrom!, Lu.circleDot, C.stone900, selected: true));
      if (m.routeTo != null) out.add(_dot(m.routeTo!, Lu.flag, C.emerald600, selected: true));
    }

    final me = m.myPoint;
    if (me != null) {
      out.add(Marker(
        point: me,
        width: 26,
        height: 26,
        child: IgnorePointer(
          child: Container(
            decoration: BoxDecoration(
              color: const Color(0xFF2F6FE0),
              shape: BoxShape.circle,
              border: Border.all(color: C.white, width: 4),
              boxShadow: const [BoxShadow(color: Color(0x662F6FE0), blurRadius: 12, spreadRadius: 4)],
            ),
          ),
        ),
      ));
    }
    return out;
  }

  Marker _dot(LatLng p, IconData icon, Color color,
      {bool selected = false, bool faded = false, VoidCallback? onTap}) {
    final size = selected ? 42.0 : 34.0;
    return Marker(
      point: p,
      width: size,
      height: size,
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: faded ? 0.45 : 1,
          child: Container(
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: C.white, width: selected ? 4 : 3),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
            ),
            child: Icon(icon, color: C.white, size: selected ? 20 : 16),
          ),
        ),
      ),
    );
  }

  Marker _pin(LatLng p, Color color) => Marker(
        point: p,
        width: 44,
        height: 44,
        alignment: Alignment.topCenter,
        child: IgnorePointer(child: Icon(Lu.mapPin, size: 40, color: color)),
      );
}

/// Yıkılan bina işareti: bina simgesi ve bildiren kişi sayısı.
class _CountMarker extends StatelessWidget {
  const _CountMarker({required this.count, required this.color, required this.selected, required this.faded});

  final int count;
  final Color color;
  final bool selected;
  final bool faded;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 46.0 : 38.0;
    return Opacity(
      opacity: faded ? 0.6 : 1,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: C.white, width: selected ? 4 : 3),
              boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
            ),
            child: Icon(Lu.building2, color: C.white, size: selected ? 20 : 16),
          ),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: C.white,
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: color, width: 1.5),
              ),
              child: Text('$count', style: ts(Fs.x10, w: w7, c: color, h: 1.2)),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScoreBadge extends StatelessWidget {
  const _ScoreBadge({required this.score, required this.color, required this.selected});

  final int score;
  final Color color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final size = selected ? 46.0 : 38.0;
    return Center(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: C.white, width: selected ? 4 : 3),
          boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
        ),
        child: Text('$score', style: ts(Fs.xs, w: w7, c: C.white, h: 1)),
      ),
    );
  }
}

// ============================================================================
// ORTAK KÜÇÜK PARÇALAR
// ============================================================================

class MapRoundButton extends StatelessWidget {
  const MapRoundButton({super.key, required this.icon, required this.onTap, this.busy = false, this.active = false});

  final IconData icon;
  final VoidCallback onTap;
  final bool busy;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.92,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? C.stone900 : C.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: Sh.round,
        ),
        child: busy
            ? const SizedBox(
                width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: C.stone700))
            : Icon(icon, size: 18, color: active ? C.white : C.stone800),
      ),
    );
  }
}

/// Seçilebilir hap (filtre, tür seçimi).
class MapChip extends StatelessWidget {
  const MapChip({
    super.key,
    required this.label,
    required this.active,
    required this.onTap,
    this.icon,
    this.color = C.stone900,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;
  final IconData? icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.96,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: active ? color : C.white,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? color : C.stone200),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: active ? C.white : color),
              const SizedBox(width: 6),
            ],
            Text(label, style: ts(Fs.xs, w: w6, c: active ? C.white : C.stone700)),
          ],
        ),
      ),
    );
  }
}

/// Simgeli küçük düğme.
class SmallBtn extends StatelessWidget {
  const SmallBtn({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.bg = C.stone100,
    this.fg = C.stone800,
    this.border,
    this.busy = false,
    this.expand = false,
    this.vertical = 10,
  });

  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final Color bg;
  final Color fg;
  final Color? border;
  final bool busy;
  final bool expand;
  final double vertical;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !busy;
    final child = Pressable(
      onTap: enabled ? onTap : null,
      pressScale: 0.97,
      child: Opacity(
        opacity: onTap == null ? 0.5 : 1,
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: vertical),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(12),
            border: border == null ? null : Border.all(color: border!),
          ),
          child: Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (busy)
                SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
              else if (icon != null)
                Icon(icon, size: 15, color: fg),
              if (busy || icon != null) const SizedBox(width: 6),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(Fs.xs, w: w7, c: fg)),
              ),
            ],
          ),
        ),
      ),
    );
    return child;
  }
}

/// − sayı + (kişi sayısı vb.)
class CountStepper extends StatelessWidget {
  const CountStepper({super.key, required this.value, required this.onChanged, this.step = 1, this.min = 0});

  final int value;
  final ValueChanged<int> onChanged;
  final int step;
  final int min;

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback? onTap) => Pressable(
          onTap: onTap,
          pressScale: 0.9,
          child: Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(color: onTap == null ? C.stone50 : C.stone100, shape: BoxShape.circle),
            child: Icon(icon, size: 14, color: onTap == null ? C.stone300 : C.stone700),
          ),
        );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        btn(Lu.minus, value - step >= min ? () => onChanged(value - step) : null),
        SizedBox(
          width: 52,
          child: Text('$value', textAlign: TextAlign.center, style: ts(Fs.sm, w: w7)),
        ),
        btn(Lu.plus, () => onChanged(value + step)),
      ],
    );
  }
}

/// Simge + metin satırı.
class IconLine extends StatelessWidget {
  const IconLine(this.icon, this.text, {super.key, this.color = C.stone500, this.textColor = C.stone700, this.bold = false});

  final IconData icon;
  final String text;
  final Color color;
  final Color textColor;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(padding: const EdgeInsets.only(top: 2), child: Icon(icon, size: 14, color: color)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: ts(Fs.xs, w: bold ? w7 : w5, c: textColor, h: 1.45))),
      ],
    );
  }
}

/// Renkli durum hapı.
class StatusPill extends StatelessWidget {
  const StatusPill(this.text, {super.key, required this.fg, required this.bg});

  final String text;
  final Color fg;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(999)),
      child: Text(text, style: ts(Fs.x11, w: w7, c: fg)),
    );
  }
}

/// Kısa yazı alanı (form).
class MapTextField extends StatelessWidget {
  const MapTextField({
    super.key,
    required this.controller,
    required this.hint,
    this.maxLines = 1,
    this.onSubmitted,
    this.icon,
  });

  final TextEditingController controller;
  final String hint;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: C.stone50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.stone200),
      ),
      child: Row(
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: C.stone400), const SizedBox(width: 8)],
          Expanded(
            child: TextField(
              controller: controller,
              maxLines: maxLines,
              minLines: 1,
              onSubmitted: onSubmitted,
              textInputAction: onSubmitted == null ? null : TextInputAction.search,
              cursorColor: C.stone800,
              style: ts(Fs.sm, c: C.stone800),
              decoration: InputDecoration.collapsed(hintText: hint, hintStyle: ts(Fs.sm, c: C.stone400)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Alttan açılan pencere.
Future<T?> showHzSheet<T>(BuildContext context, {required String title, required WidgetBuilder builder}) {
  final s = hzOf(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.transparent,
    barrierColor: op(C.stone950, 40),
    builder: (ctx) => HzScope(
      notifier: s,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 430, maxHeight: MediaQuery.of(ctx).size.height * 0.85),
            child: Container(
              decoration: const BoxDecoration(
                color: C.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 10),
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: C.stone200, borderRadius: BorderRadius.circular(99)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 14, 16, 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(title, style: ts(Fs.lg, w: w7, ls: tight(Fs.lg)))),
                        Pressable(
                          onTap: () => Navigator.of(ctx).pop(),
                          pressScale: 0.9,
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                            child: const Icon(Lu.x, size: 16, color: C.stone600),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
                      child: Builder(builder: builder),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// Talebin konumu (yoksa null).
LatLng? requestPoint(SupplyRequest r) => r.hasPoint ? LatLng(r.lat!, r.lng!) : null;
