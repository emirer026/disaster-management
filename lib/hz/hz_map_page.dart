import 'dart:math';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'hz_data.dart';
import 'hz_firebase.dart';
import 'hz_geo.dart';
import 'hz_map_data.dart';
import 'hz_map_view.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// Canlı afet haritası: olay bildirme, kapalı yollardan kaçan rota, gün özeti.
// Vatandaş uygulamasında "Canlı harita" alt ekranı, yetkili panelinde
// "Kaynak-İhtiyaç haritası" sekmesi olarak kullanılır.

const List<String> citizenLayerNames = ['Tümü', 'Kapalı yollar', 'Tehlikeler', 'Toplanma alanları', 'Koridorlar'];
const List<String> adminLayerNames = [
  'Tümü',
  'İlaç & Sağlık',
  'Su & Gıda',
  'Çadır & Barınma',
  'Erişilebilir ulaşım',
  'Tehlikeler',
];

class MapPage extends StatelessWidget {
  const MapPage({super.key, required this.admin, this.onBack});

  final bool admin;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final layers = admin
        ? adminLayers(m.layer, summary: m.mode == 'summary')
        : citizenLayers(m.layer, summary: m.mode == 'summary');
    return LayoutBuilder(
      builder: (context, box) {
        final panelMax = min(360.0, box.maxHeight * 0.5);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(admin: admin, onBack: onBack),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: [
                  for (final l in admin ? adminLayerNames : citizenLayerNames) ...[
                    MapChip(label: l, active: m.layer == l, onTap: () => m.setLayer(l)),
                    const SizedBox(width: 8),
                  ],
                ],
              ),
            ),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(child: HzMapView(layers: layers, admin: admin)),
                  if (_hint(m) != null)
                    Positioned(
                      left: 12,
                      right: 64,
                      top: 12,
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: op(C.stone900, 92),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: Sh.round,
                          ),
                          child: Text(_hint(m)!, style: ts(Fs.xs, w: w6, c: C.white)),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            ConstrainedBox(
              constraints: BoxConstraints(maxHeight: panelMax),
              child: Container(
                decoration: BoxDecoration(
                  color: C.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  boxShadow: [cssShadow(-6, 20, -8, const Color(0x33000000))],
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                  child: _Panel(admin: admin),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static String? _hint(HzMap m) => switch (m.mode) {
        'report' => m.pickPoint == null
            ? 'Olayın olduğu yere dokun ya da "Konumum" de.'
            : 'Yeri değiştirmek için haritada başka bir yere dokun.',
        'route' => m.pickingStart
            ? 'Başlangıç noktası için haritaya dokun.'
            : (m.routeTo == null ? 'Gideceğin yeri ara ya da haritada dokun.' : null),
        'addPlace' => 'Yeni alanın yerine dokun.',
        'addCorridor' => m.corridorFrom == null
            ? '1/2: Koridorun başlangıcına dokun.'
            : (m.corridorTo == null ? '2/2: Koridorun bitişine dokun.' : null),
        _ => null,
      };
}

class _Header extends StatelessWidget {
  const _Header({required this.admin, this.onBack});

  final bool admin;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
      child: Row(
        children: [
          if (onBack != null) ...[
            Pressable(
              onTap: onBack,
              pressScale: 0.95,
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.round),
                child: const Icon(Lu.arrowLeft, size: 16, color: C.stone800),
              ),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(admin ? 'Kaynak-İhtiyaç Haritası' : 'Canlı Afet Haritası',
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.lg, w: w7, ls: tight(Fs.lg))),
                Text(
                  'Sakarya • ${m.closedRoadCount} kapalı yol • ${m.dangerCount} tehlike',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(Fs.xs, c: C.stone500),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: C.emerald50,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: C.emerald100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const PulseDot(color: C.emerald500, size: 6),
                const SizedBox(width: 6),
                Text('Canlı', style: ts(Fs.x11, w: w7, c: C.emerald700)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// ALT PANEL
// ============================================================================

class _Panel extends StatelessWidget {
  const _Panel({required this.admin});

  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    switch (m.mode) {
      case 'report':
        return const _ReportPanel();
      case 'route':
        return const _RoutePanel();
      case 'summary':
        return _SummaryPanel(admin: admin);
      case 'addPlace':
        return const _AddPlacePanel();
      case 'addCorridor':
        return const _AddCorridorPanel();
    }
    if (m.selectedKind.isNotEmpty) {
      final detail = _SelectionDetail.build(context, admin: admin);
      if (detail != null) return detail;
    }
    return _BrowsePanel(admin: admin);
  }
}

class _BrowsePanel extends StatelessWidget {
  const _BrowsePanel({required this.admin});

  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    return VStack(gap: 12, children: [
      Row(
        children: [
          Expanded(child: _Stat('${m.closedRoadCount}', 'Kapalı yol', C.rose600)),
          const SizedBox(width: 8),
          Expanded(child: _Stat('${m.dangerCount}', 'Tehlike', C.orange600)),
          const SizedBox(width: 8),
          Expanded(child: _Stat('${m.places.length}', 'Toplanma/dağıtım', C.emerald600)),
        ],
      ),
      Row(
        children: [
          Expanded(
            child: SmallBtn(
              label: 'Olay bildir',
              icon: Lu.alertTriangle,
              bg: C.rose600,
              fg: C.white,
              vertical: 14,
              expand: true,
              onTap: () => m.startReport(),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: SmallBtn(
              label: 'Rota bul',
              icon: Lu.route,
              bg: C.stone900,
              fg: C.white,
              vertical: 14,
              expand: true,
              onTap: () => m.startRoute(),
            ),
          ),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SmallBtn(label: 'Durum özeti', icon: Lu.calendar, onTap: () => m.setMode('summary')),
          if (admin) ...[
            SmallBtn(label: 'Alan ekle', icon: Lu.mapPinPlus, onTap: () => m.setMode('addPlace')),
            SmallBtn(label: 'Koridor ekle', icon: Lu.route, onTap: () => m.setMode('addCorridor')),
            SmallBtn(label: 'Ayarlar', icon: Lu.wrench, onTap: () => showMapSettings(context)),
          ],
        ],
      ),
      Text(
        'Haritadaki bir işarete dokunarak ayrıntısını görebilirsin. Bildirilen kapalı yollar ve '
        'tehlikeler, rota hesaplanırken otomatik olarak atlanır.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
    ]);
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: ts(Fs.lg, w: w7, c: color)),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.x11, w: w5, c: C.stone500)),
        ],
      ),
    );
  }
}

class _PanelTitle extends StatelessWidget {
  const _PanelTitle(this.title, {required this.onClose, this.trailing});

  final String title;
  final VoidCallback onClose;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title, style: ts(Fs.base, w: w7))),
        if (trailing != null) ...[trailing!, const SizedBox(width: 8)],
        Pressable(
          onTap: onClose,
          pressScale: 0.9,
          child: Container(
            width: 32,
            height: 32,
            decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
            child: const Icon(Lu.x, size: 15, color: C.stone600),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------- olay bildir

class _ReportPanel extends StatelessWidget {
  const _ReportPanel();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final type = incidentType(m.reportType);
    final p = m.pickPoint;
    return VStack(gap: 12, children: [
      _PanelTitle('Olay bildir', onClose: () => m.setMode('browse')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in incidentTypes)
            MapChip(
              label: t.label,
              icon: t.icon,
              color: t.color,
              active: m.reportType == t.key,
              onTap: () => m.setReportType(t.key),
            ),
        ],
      ),
      if (type.hint.isNotEmpty) Text(type.hint, style: ts(Fs.xs, c: C.stone500)),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
        child: Row(
          children: [
            Icon(Lu.mapPin, size: 18, color: p == null ? C.stone400 : type.color),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                p == null
                    ? 'Yer seçilmedi'
                    : (m.pickAddressLoading ? 'Adres bulunuyor...' : (m.pickAddress ?? coordText(p))),
                style: ts(Fs.xs, w: w6, c: C.stone700),
              ),
            ),
            const SizedBox(width: 8),
            SmallBtn(
              label: 'Konumum',
              icon: Lu.locateFixed,
              busy: m.locating,
              bg: C.white,
              border: C.stone200,
              onTap: m.useMyLocationForReport,
            ),
          ],
        ),
      ),
      MapTextField(controller: m.reportNote, hint: 'Kısa not (isteğe bağlı): ör. iki şerit de kapalı', maxLines: 2),
      Row(
        children: [
          SmallBtn(label: 'Vazgeç', onTap: () => m.setMode('browse'), vertical: 14),
          const SizedBox(width: 8),
          Expanded(
            child: SmallBtn(
              label: '${type.label} bildir',
              icon: Lu.send,
              bg: type.isOpenRoad ? C.emerald600 : C.rose600,
              fg: C.white,
              vertical: 14,
              expand: true,
              busy: m.sending,
              onTap: p == null ? null : m.submitReport,
            ),
          ),
        ],
      ),
      Text(
        'Hayati tehlike varsa önce 112\'yi ara. Bildirimin herkesin haritasında görünür ve rotalar bu noktadan kaçınır.',
        style: ts(Fs.x11, c: C.stone400, h: 1.5),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- rota

class _RoutePanel extends StatelessWidget {
  const _RoutePanel();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final plan = m.plan;
    return VStack(gap: 12, children: [
      _PanelTitle(
        'Rota',
        onClose: () {
          m.resetRoute();
          m.setMode('browse');
        },
        trailing: (m.routeFrom != null && m.routeTo != null)
            ? Pressable(
                onTap: m.swapRoute,
                pressScale: 0.9,
                child: Container(
                  width: 32,
                  height: 32,
                  decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                  child: const Icon(Lu.refreshCw, size: 14, color: C.stone600),
                ),
              )
            : null,
      ),
      // Başlangıç
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: m.pickingStart ? C.amber50 : C.stone50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: m.pickingStart ? C.amber400 : C.stone100),
        ),
        child: Row(
          children: [
            const Icon(Lu.circleDot, size: 16, color: C.stone900),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                m.routeFrom == null ? 'Başlangıç seçilmedi' : 'Nereden: ${m.routeFromName}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: ts(Fs.xs, w: w6, c: C.stone700),
              ),
            ),
            const SizedBox(width: 6),
            SmallBtn(
              label: 'Konumum',
              icon: Lu.locateFixed,
              busy: m.locating,
              bg: C.white,
              border: C.stone200,
              onTap: m.useMyLocationAsStart,
            ),
            const SizedBox(width: 6),
            SmallBtn(
              label: m.pickingStart ? 'Dokun...' : 'Seç',
              icon: Lu.mapPin,
              bg: m.pickingStart ? C.amber600 : C.white,
              fg: m.pickingStart ? C.white : C.stone800,
              border: C.stone200,
              onTap: () => m.setPickingStart(!m.pickingStart),
            ),
          ],
        ),
      ),
      // Varış
      if (m.routeTo != null)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.emerald50, borderRadius: BorderRadius.circular(14)),
          child: Row(
            children: [
              const Icon(Lu.flag, size: 16, color: C.emerald700),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Nereye: ${m.routeToName}',
                    maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, w: w7, c: C.emerald900)),
              ),
              Pressable(
                onTap: m.resetRoute,
                pressScale: 0.9,
                child: const Icon(Lu.x, size: 16, color: C.emerald700),
              ),
            ],
          ),
        )
      else ...[
        Row(
          children: [
            Expanded(
              child: MapTextField(
                controller: m.searchCtrl,
                hint: 'Adres, cadde ya da yer ara',
                icon: Lu.search,
                onSubmitted: (_) => m.searchDestination(),
              ),
            ),
            const SizedBox(width: 8),
            SmallBtn(
              label: 'Ara',
              bg: C.stone900,
              fg: C.white,
              vertical: 13,
              busy: m.searching,
              onTap: m.searchDestination,
            ),
          ],
        ),
        if (m.searchError != null) Text(m.searchError!, style: ts(Fs.xs, c: C.rose600)),
        if (m.searchHits.isNotEmpty)
          DividedCard(radius: 16, children: [
            for (final h in m.searchHits.take(6))
              Pressable(
                onTap: () => m.setDestination(h.point, h.name),
                pressScale: null,
                hoverColor: C.stone50,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: IconLine(Lu.mapPin, h.detail.isEmpty ? h.name : '${h.name}\n${h.detail}',
                      textColor: C.stone800),
                ),
              ),
          ]),
        if (m.searchHits.isEmpty && m.places.isNotEmpty) ...[
          Text('Yakındaki toplanma ve yardım noktaları', style: ts(Fs.xs, w: w7, c: C.stone500)),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in m.placesByDistance.take(5))
                MapChip(
                  label: m.myPoint == null ? p.name : '${p.name} • ${distanceText(metersBetween(m.myPoint!, p.point))}',
                  icon: p.kind.icon,
                  color: p.kind.color,
                  active: false,
                  onTap: () => m.setDestination(p.point, p.name),
                ),
            ],
          ),
        ],
      ],
      // Ulaşım şekli
      Row(
        children: [
          for (final e in routeModes.entries) ...[
            Expanded(
              child: MapChip(
                label: e.value,
                icon: e.key == 'arac' ? Lu.car : (e.key == 'engelsiz' ? Lu.accessibility : Lu.footprints),
                active: m.routeMode == e.key,
                onTap: () => m.setRouteMode(e.key),
              ),
            ),
            if (e.key != routeModes.keys.last) const SizedBox(width: 6),
          ],
        ],
      ),
      if (m.routing)
        Row(
          children: [
            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: C.emerald600)),
            const SizedBox(width: 10),
            Text('Kapalı yollar hesaba katılarak rota çiziliyor...', style: ts(Fs.xs, w: w6, c: C.stone600)),
          ],
        ),
      if (m.routeError != null)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(14)),
          child: IconLine(Lu.circleAlert, m.routeError!, color: C.rose600, textColor: C.rose900),
        ),
      if (plan != null && !m.routing) _PlanView(plan: plan),
    ]);
  }
}

class _PlanView extends StatefulWidget {
  const _PlanView({required this.plan});

  final RoutePlan plan;

  @override
  State<_PlanView> createState() => _PlanViewState();
}

class _PlanViewState extends State<_PlanView> {
  bool _allSteps = false;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final plan = widget.plan;
    final advice = m.routeAdvice(plan);
    final steps = plan.route.steps.where((st) => st.text.isNotEmpty).toList();
    final shown = _allSteps ? steps : steps.take(5).toList();
    final ok = plan.stillBlocked.isEmpty;

    return VStack(gap: 10, children: [
      if (m.planOutdated)
        Pressable(
          onTap: m.computeRoute,
          pressScale: 0.98,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: C.amber50, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                const Icon(Lu.refreshCw, size: 16, color: C.amber700),
                const SizedBox(width: 10),
                Expanded(
                  child: Text('Rotana yeni bir engel bildirildi. Yeniden hesaplamak için dokun.',
                      style: ts(Fs.xs, w: w7, c: C.amber700)),
                ),
              ],
            ),
          ),
        ),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: ok ? C.emerald50 : C.amber50,
          borderRadius: BorderRadius.circular(16),
        ),
        child: VStack(gap: 8, children: [
          Row(
            children: [
              Icon(ok ? Lu.shieldCheck : Lu.alertTriangle, size: 18, color: ok ? C.emerald700 : C.amber700),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${distanceText(plan.route.distance)} • ${durationText(plan.route.duration)} '
                  '(${routeModes[m.routeMode]!.toLowerCase()})',
                  style: ts(Fs.sm, w: w7, c: ok ? C.emerald900 : C.amber950),
                ),
              ),
            ],
          ),
          for (final a in advice)
            IconLine(
              a.startsWith('DİKKAT') ? Lu.alertTriangle : (a.startsWith('Bunun yerine') ? Lu.cornerUpRight : Lu.info),
              a,
              color: a.startsWith('DİKKAT') ? C.rose600 : (ok ? C.emerald700 : C.amber700),
              textColor: C.stone800,
              bold: a.startsWith('Bunun yerine') || a.startsWith('DİKKAT'),
            ),
          if (plan.changed)
            Text('Gri kesikli çizgi: kapalı olan normal yol. Yeşil çizgi: önerilen yol.',
                style: ts(Fs.x11, c: C.stone500)),
        ]),
      ),
      if (plan.nearby.isNotEmpty)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.orange50, borderRadius: BorderRadius.circular(14)),
          child: VStack(gap: 6, children: [
            Text('Rotanın yakınında', style: ts(Fs.xs, w: w7, c: C.orange600)),
            for (final h in plan.nearby.take(4))
              IconLine(
                Lu.alertTriangle,
                '${h.obstacle.label}${h.street.isEmpty ? '' : ' • ${h.street}'} (${distanceText(h.distance)})',
                color: C.orange600,
              ),
          ]),
        ),
      if (steps.isNotEmpty)
        DividedCard(radius: 16, children: [
          for (final st in shown)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(_stepIcon(st.text), size: 16, color: C.stone700),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(st.text, style: ts(Fs.xs, w: w7, c: C.stone800)),
                        if (st.street.isNotEmpty && !st.text.contains(st.street))
                          Text(st.street, style: ts(Fs.x11, c: C.stone500)),
                      ],
                    ),
                  ),
                  if (st.distance > 0) Text(distanceText(st.distance), style: ts(Fs.x11, w: w6, c: C.stone400)),
                ],
              ),
            ),
          if (steps.length > 5)
            Pressable(
              onTap: () => setState(() => _allSteps = !_allSteps),
              pressScale: null,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(_allSteps ? 'Daha az göster' : 'Tüm adımlar (${steps.length})',
                    textAlign: TextAlign.center, style: ts(Fs.xs, w: w7, c: C.emerald700)),
              ),
            ),
        ]),
      Text(
        plan.source == 'ors'
            ? 'Rota: openrouteservice • Harita verisi: OpenStreetMap'
            : 'Rota: OSRM (routing.openstreetmap.de) • Harita verisi: OpenStreetMap',
        style: ts(Fs.x10, c: C.stone400),
      ),
    ]);
  }

  static IconData _stepIcon(String text) {
    final t = text.toLowerCase();
    if (t.contains('sağ')) return Lu.cornerUpRight;
    if (t.contains('sol')) return Lu.cornerUpLeft;
    if (t.contains('varış') || t.contains('ulaş')) return Lu.flag;
    return Lu.arrowUp;
  }
}

// ---------------------------------------------------------------- gün özeti

class _SummaryPanel extends StatelessWidget {
  const _SummaryPanel({required this.admin});

  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final list = m.summaryIncidents;
    final closed = list.where((i) => i.active && i.type.blocksRoad && !m.isCleared(i)).toList();
    final opened =
        list.where((i) => i.type.isOpenRoad || (i.type.blocksRoad && (m.isCleared(i) || i.status == 2))).toList();
    final dangers = list.where((i) => i.active && !i.type.blocksRoad && !i.type.isOpenRoad).toList();

    Widget section(String title, Color color, List<Incident> items) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$title (${items.length})', style: ts(Fs.xs, w: w7, c: color)),
            const SizedBox(height: 6),
            if (items.isEmpty)
              Text('Yok', style: ts(Fs.xs, c: C.stone400))
            else
              for (final i in items.take(12))
                Pressable(
                  onTap: () {
                    if (i.point != null) m.fitTo([i.point!]);
                  },
                  pressScale: null,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: IconLine(i.type.icon, '${i.place} • ${i.type.label.toLowerCase()} • ${hzAgo(i.at)}',
                        color: i.type.color),
                  ),
                ),
            if (items.length > 12) Text('+${items.length - 12} bildirim daha', style: ts(Fs.x11, c: C.stone400)),
          ],
        );

    return VStack(gap: 12, children: [
      _PanelTitle('Durum özeti', onClose: () => m.setMode('browse')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (var i = 0; i < HzMap.summaryRanges.length; i++)
            MapChip(label: HzMap.summaryRanges[i], active: m.summaryRange == i, onTap: () => m.setSummaryRange(i)),
        ],
      ),
      Text('Haritada bu aralıktaki tüm bildirimler görünüyor; çözülenler soluk.',
          style: ts(Fs.x11, c: C.stone500)),
      section('Kapalı yollar', C.rose600, closed),
      section('Açılan yollar', C.emerald700, opened),
      section('Tehlikeler', C.orange600, dangers),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SmallBtn(label: 'Özeti kopyala', icon: Lu.copy, onTap: m.copySummary),
          if (admin)
            SmallBtn(
              label: 'AFAD kanalında yayınla',
              icon: Lu.megaphone,
              bg: C.stone900,
              fg: C.white,
              onTap: m.publishSummary,
            ),
        ],
      ),
    ]);
  }
}

// ---------------------------------------------------------------- yetkili: alan ekle

class _AddPlacePanel extends StatelessWidget {
  const _AddPlacePanel();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final p = m.pickPoint;
    return VStack(gap: 12, children: [
      _PanelTitle('Alan ekle', onClose: () => m.setMode('browse')),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final k in placeKinds)
            MapChip(
              label: k.label,
              icon: k.icon,
              color: k.color,
              active: m.placeKindKey == k.key,
              onTap: () => m.setPlaceKind(k.key),
            ),
        ],
      ),
      IconLine(Lu.mapPin,
          p == null ? 'Haritada yerine dokun' : (m.pickAddressLoading ? 'Adres bulunuyor...' : (m.pickAddress ?? coordText(p))),
          color: p == null ? C.stone400 : C.emerald600),
      MapTextField(controller: m.formName, hint: 'Ad (ör. Esentepe Kampüsü Toplanma Alanı)'),
      _CountRow('Yaklaşık kişi sayısı', m.formPeople, m.setFormPeople, step: 10),
      _CountRow('Engelli / yaşlı / hasta', m.formVulnerable, m.setFormVulnerable),
      MapTextField(controller: m.formNote, hint: 'Not (ör. su ve çadır var, şarj yok)', maxLines: 2),
      Row(
        children: [
          SmallBtn(label: 'Vazgeç', onTap: () => m.setMode('browse'), vertical: 14),
          const SizedBox(width: 8),
          Expanded(
            child: SmallBtn(
              label: 'Kaydet',
              icon: Lu.check,
              bg: C.emerald600,
              fg: C.white,
              vertical: 14,
              expand: true,
              onTap: p == null ? null : m.savePlace,
            ),
          ),
        ],
      ),
    ]);
  }
}

class _CountRow extends StatelessWidget {
  const _CountRow(this.label, this.value, this.onChanged, {this.step = 1});

  final String label;
  final int value;
  final ValueChanged<int> onChanged;
  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label, style: ts(Fs.xs, w: w6, c: C.stone700))),
        CountStepper(value: value, onChanged: onChanged, step: step),
      ],
    );
  }
}

// ---------------------------------------------------------------- yetkili: koridor ekle

class _AddCorridorPanel extends StatelessWidget {
  const _AddCorridorPanel();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    return VStack(gap: 12, children: [
      _PanelTitle('Koridor ekle', onClose: () => m.setMode('browse')),
      Text(
        'Başlangıç ve bitiş noktalarına dokun. Koridor, bildirilen kapalı yollar ve tehlikeler '
        'atlanarak otomatik çizilir.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
      IconLine(Lu.circleDot,
          m.corridorFrom == null ? 'Başlangıç seçilmedi' : 'Başlangıç: ${m.corridorFromName.isEmpty ? '...' : m.corridorFromName}',
          color: C.stone900),
      IconLine(Lu.flag,
          m.corridorTo == null ? 'Bitiş seçilmedi' : 'Bitiş: ${m.corridorToName.isEmpty ? '...' : m.corridorToName}',
          color: C.emerald600),
      MapTextField(controller: m.formName, hint: 'Ad (ör. Esentepe – Serdivan Engelsiz Tahliye Hattı)'),
      Row(
        children: [
          Expanded(child: Text('Engelsiz (tekerlekli sandalye uygun)', style: ts(Fs.xs, w: w6, c: C.stone700))),
          MapChip(
            label: m.corridorAccessible ? 'Evet' : 'Hayır',
            icon: m.corridorAccessible ? Lu.accessibility : Lu.x,
            color: C.emerald600,
            active: m.corridorAccessible,
            onTap: () => m.setCorridorAccessible(!m.corridorAccessible),
          ),
        ],
      ),
      MapTextField(controller: m.formNote, hint: 'Not (ör. alçak tabanlı minibüsler ring yapıyor)', maxLines: 2),
      Row(
        children: [
          SmallBtn(label: 'Vazgeç', onTap: () => m.setMode('browse'), vertical: 14),
          const SizedBox(width: 8),
          Expanded(
            child: SmallBtn(
              label: 'Rotayı çiz ve kaydet',
              icon: Lu.route,
              bg: C.emerald600,
              fg: C.white,
              vertical: 14,
              expand: true,
              busy: m.corridorSaving,
              onTap: (m.corridorFrom != null && m.corridorTo != null) ? m.createCorridor : null,
            ),
          ),
        ],
      ),
    ]);
  }
}

// ============================================================================
// SEÇİLEN İŞARETİN AYRINTISI
// ============================================================================

/// Haritada seçili işaretin ayrıntı kartı (yoksa null).
Widget? mapSelectionDetail(BuildContext context, {required bool admin}) =>
    _SelectionDetail.build(context, admin: admin);

class _SelectionDetail {
  static Widget? build(BuildContext context, {required bool admin}) {
    final s = hzOf(context);
    final m = s.map;
    switch (m.selectedKind) {
      case 'incident':
        for (final i in m.incidents) {
          if (i.id == m.selectedId) return _IncidentDetail(incident: i, admin: admin);
        }
      case 'place':
        final place = m.placeById(m.selectedId);
        if (place != null) return _PlaceDetail(place: place, admin: admin);
      case 'vehicle':
        final vehicle = m.vehicleById(m.selectedId);
        if (vehicle != null) return VehicleDetail(vehicle: vehicle, admin: admin, onClose: m.clearSelection);
      case 'corridor':
        final corridor = m.corridorById(m.selectedId);
        if (corridor != null) return CorridorDetail(corridor: corridor, admin: admin, onClose: m.clearSelection);
      case 'request':
        for (final r in s.adminRequests) {
          if (r.docId == m.selectedId) return RequestDetail(request: r, onClose: m.clearSelection);
        }
      case 'volunteer':
        for (final vol in s.volunteers) {
          if (vol.uid == m.selectedId) return _VolunteerDetail(volunteer: vol);
        }
    }
    return null;
  }
}

class _IncidentDetail extends StatelessWidget {
  const _IncidentDetail({required this.incident, required this.admin});

  final Incident incident;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final i = incident;
    final cleared = m.isCleared(i);
    final mine = i.uid == s.uid;
    final confirmed = i.confirmedBy.contains(s.uid);
    final cluster = i.type.key == 'enkaz' ? m.clusterOf(i) : null;
    final cPublic = cluster != null && m.isClusterPublic(cluster);
    return VStack(gap: 10, children: [
      Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: i.type.bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(i.type.icon, size: 20, color: i.type.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(i.type.label, style: ts(Fs.base, w: w7)),
                Text('${hzAgo(i.at)} • ${incidentStatuses[i.status.clamp(0, 2)]}',
                    style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          Pressable(
            onTap: m.clearSelection,
            pressScale: 0.9,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
              child: const Icon(Lu.x, size: 15, color: C.stone600),
            ),
          ),
        ],
      ),
      IconLine(Lu.mapPin, i.place, textColor: C.stone800, bold: true),
      if (i.note.isNotEmpty) IconLine(Lu.messageSquare, i.note),
      if (cluster == null)
        IconLine(Lu.users,
            '${i.confirmedBy.length} kişi onayladı${admin && i.person.isNotEmpty ? ' • Bildiren: ${i.person}' : ''}')
      else
        IconLine(
          Lu.users,
          '${cluster.count} kişi bildirdi (eşik ${m.collapseThreshold}) • '
          '${cluster.approved ? 'AFAD onayladı' : (cluster.rejected ? 'Reddedildi' : (cPublic ? 'Eşik aşıldı, AFAD onayı bekleniyor' : 'Henüz yalnızca sen görüyorsun'))}',
          color: cPublic ? C.rose600 : C.stone500,
          bold: true,
        ),
      if (cleared)
        IconLine(Lu.checkCircle2, 'Sonradan "yol açık" bildirildi; rotalar buradan geçebilir.',
            color: C.emerald600, textColor: C.emerald700, bold: true),
      if (!cleared && i.type.radius > 0 && i.active)
        IconLine(Lu.route, 'Rotalar bu noktanın ${i.type.radius.round()} m çevresinden kaçınıyor.',
            color: C.rose600),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (i.active && !mine)
            SmallBtn(
              label: confirmed ? 'Onayladın' : 'Ben de gördüm',
              icon: Lu.eye,
              onTap: confirmed ? null : () => m.confirmIncident(i),
            ),
          if (i.active && i.type.blocksRoad && !cleared)
            SmallBtn(
              label: 'Burası artık açık',
              icon: Lu.checkCircle2,
              bg: C.emerald50,
              fg: C.emerald700,
              onTap: () => m.reportOpenAt(i),
            ),
          if (admin && cluster != null) ...[
            if (!cluster.approved)
              SmallBtn(
                label: 'Onayla (${cluster.count} kişi)',
                icon: Lu.check,
                bg: C.stone900,
                fg: C.white,
                onTap: () => m.setClusterStatus(cluster, 1),
              ),
            if (!cluster.rejected)
              SmallBtn(label: 'Reddet / çözüldü', icon: Lu.circleX, onTap: () => m.setClusterStatus(cluster, 2)),
          ],
          if (admin && cluster == null && i.status == 0)
            SmallBtn(label: 'Doğrula', icon: Lu.check, bg: C.stone900, fg: C.white, onTap: () => m.setIncidentStatus(i, 1)),
          if (admin && cluster == null && i.status < 2)
            SmallBtn(label: 'Çözüldü', icon: Lu.circleX, onTap: () => m.setIncidentStatus(i, 2)),
          if (admin && cluster == null && i.status == 2)
            SmallBtn(label: 'Yeniden aç', icon: Lu.refreshCw, onTap: () => m.setIncidentStatus(i, 0)),
          if (admin || mine)
            SmallBtn(label: 'Sil', icon: Lu.trash2, bg: C.rose50, fg: C.rose700, onTap: () => m.deleteIncident(i)),
        ],
      ),
    ]);
  }
}

class _PlaceDetail extends StatelessWidget {
  const _PlaceDetail({required this.place, required this.admin});

  final AidPlace place;
  final bool admin;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final p = place;
    final me = m.myPoint;
    return VStack(gap: 10, children: [
      Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: p.kind.bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(p.kind.icon, size: 20, color: p.kind.color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.name, style: ts(Fs.base, w: w7)),
                Text(
                  '${p.kind.label}${me == null ? '' : ' • ${distanceText(metersBetween(me, p.point))}'}',
                  style: ts(Fs.xs, c: C.stone500),
                ),
              ],
            ),
          ),
          Pressable(
            onTap: m.clearSelection,
            pressScale: 0.9,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
              child: const Icon(Lu.x, size: 15, color: C.stone600),
            ),
          ),
        ],
      ),
      if (p.address.isNotEmpty) IconLine(Lu.mapPin, p.address),
      if (p.people > 0 || p.vulnerable > 0)
        IconLine(Lu.users, '${p.people} kişi • ${p.vulnerable} engelli/yaşlı/hasta'),
      if (p.note.isNotEmpty) IconLine(Lu.info, p.note),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SmallBtn(
            label: 'Buraya rota',
            icon: Lu.route,
            bg: C.stone900,
            fg: C.white,
            onTap: () => m.startRoute(to: p.point, toName: p.name),
          ),
          if (admin)
            SmallBtn(label: 'Sayıları güncelle', icon: Lu.users, onTap: () => _editCounts(context, p)),
          if (admin)
            SmallBtn(label: 'Sil', icon: Lu.trash2, bg: C.rose50, fg: C.rose700, onTap: () => m.deletePlace(p)),
        ],
      ),
    ]);
  }

  static void _editCounts(BuildContext context, AidPlace p) {
    var people = p.people;
    var vulnerable = p.vulnerable;
    showHzSheet<void>(
      context,
      title: p.name,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => VStack(gap: 14, children: [
          _CountRow('Kişi sayısı', people, (v) => setState(() => people = max(0, v)), step: 10),
          _CountRow('Engelli / yaşlı / hasta', vulnerable, (v) => setState(() => vulnerable = max(0, v))),
          SmallBtn(
            label: 'Kaydet',
            icon: Lu.check,
            bg: C.emerald600,
            fg: C.white,
            vertical: 14,
            expand: true,
            onTap: () {
              hzOf(ctx).map.updatePlaceCounts(p, people: people, vulnerable: vulnerable);
              Navigator.of(ctx).pop();
            },
          ),
        ]),
      ),
    );
  }
}

class _VolunteerDetail extends StatelessWidget {
  const _VolunteerDetail({required this.volunteer});

  final VolunteerProfile volunteer;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final v = volunteer;
    final at = m.volunteerLocAt[v.uid];
    final busy = s.adminRequests.where((r) => r.matchedUid == v.uid && r.statusIndex < 3).toList();
    return VStack(gap: 10, children: [
      Row(
        children: [
          InitialsAvatar(HzState.initialsOf(v.name), size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.name, style: ts(Fs.base, w: w7)),
                Text(v.role.isEmpty ? 'Onaylı gönüllü' : v.role, style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          Pressable(
            onTap: m.clearSelection,
            pressScale: 0.9,
            child: Container(
              width: 32,
              height: 32,
              decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
              child: const Icon(Lu.x, size: 15, color: C.stone600),
            ),
          ),
        ],
      ),
      if (v.skills.isNotEmpty) IconLine(Lu.award, v.skills.join(', ')),
      if (at != null) IconLine(Lu.locateFixed, 'Konum ${hzAgo(at)} paylaşıldı'),
      IconLine(Lu.package, busy.isEmpty ? 'Şu an görevi yok' : '${busy.length} açık görev: ${busy.map((r) => r.id).join(', ')}'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (v.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, onTap: () => s.dial(v.phone)),
          if (v.phone.isNotEmpty)
            SmallBtn(
              label: 'Mesaj',
              icon: Lu.messageSquare,
              onTap: () => showNewMessageSheet(context, initialPhone: v.phone),
            ),
        ],
      ),
    ]);
  }
}

// ============================================================================
// PAYLAŞILAN AYRINTI KARTLARI (harita, koridor ekranı, eşleştirme panosu)
// ============================================================================

class _CloseButton extends StatelessWidget {
  const _CloseButton(this.onTap);

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.9,
      child: Container(
        width: 32,
        height: 32,
        decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
        child: const Icon(Lu.x, size: 15, color: C.stone600),
      ),
    );
  }
}

class VehicleDetail extends StatelessWidget {
  const VehicleDetail({super.key, required this.vehicle, required this.admin, this.onClose});

  final Vehicle vehicle;
  final bool admin;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final v = vehicle;
    final corridor = m.corridorById(v.corridorId);
    final mine = v.uid == s.uid;
    return VStack(gap: 10, children: [
      Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: C.indigo50, borderRadius: BorderRadius.circular(14)),
            child: Icon(v.accessible ? Lu.accessibility : Lu.truck, size: 20, color: C.indigo600),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.type, style: ts(Fs.base, w: w7)),
                Text('${v.ownerName} • ${v.capacity} kişilik${v.accessible ? ' • engelsiz' : ''}',
                    style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          StatusPill(vehicleStatuses[v.status.clamp(0, 2)],
              fg: v.status == 0 ? C.emerald700 : (v.status == 1 ? C.sky600 : C.stone500),
              bg: v.status == 0 ? C.emerald50 : (v.status == 1 ? C.sky50 : C.stone100)),
          if (onClose != null) ...[const SizedBox(width: 8), _CloseButton(onClose!)],
        ],
      ),
      if (corridor != null) IconLine(Lu.route, 'Koridor: ${corridor.name}'),
      if (v.note.isNotEmpty) IconLine(Lu.info, v.note),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (admin || mine)
            for (var i = 0; i < vehicleStatuses.length; i++)
              MapChip(label: vehicleStatuses[i], active: v.status == i, onTap: () => m.setVehicleStatus(v, i)),
        ],
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (admin && v.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, onTap: () => s.dial(v.phone)),
          if (admin && m.corridors.isNotEmpty)
            SmallBtn(label: 'Koridora ata', icon: Lu.route, onTap: () => _pickCorridor(context, v)),
          if (admin || mine)
            SmallBtn(label: 'Kaldır', icon: Lu.trash2, bg: C.rose50, fg: C.rose700, onTap: () => m.deleteVehicle(v)),
        ],
      ),
    ]);
  }

  static void _pickCorridor(BuildContext context, Vehicle v) {
    showHzSheet<void>(
      context,
      title: 'Koridor seç',
      builder: (ctx) {
        final m = hzOf(ctx).map;
        return VStack(gap: 8, children: [
          for (final c in m.corridors)
            SmallBtn(
              label: c.name,
              icon: Lu.route,
              expand: true,
              bg: v.corridorId == c.id ? C.emerald600 : C.stone100,
              fg: v.corridorId == c.id ? C.white : C.stone800,
              onTap: () {
                m.setVehicleCorridor(v, c.id);
                Navigator.of(ctx).pop();
              },
            ),
          if (v.corridorId.isNotEmpty)
            SmallBtn(
              label: 'Koridordan çıkar',
              expand: true,
              onTap: () {
                m.setVehicleCorridor(v, '');
                Navigator.of(ctx).pop();
              },
            ),
        ]);
      },
    );
  }
}

class CorridorDetail extends StatelessWidget {
  const CorridorDetail({super.key, required this.corridor, required this.admin, this.onClose});

  final Corridor corridor;
  final bool admin;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final c = corridor;
    final blocks = m.corridorBlocks(c);
    final cars = m.vehiclesOn(c);
    final status = blocks.isNotEmpty && c.status == 0 ? 1 : c.status;
    return VStack(gap: 10, children: [
      Row(
        children: [
          Expanded(child: Text(c.name, style: ts(Fs.base, w: w7))),
          StatusPill(
            '${corridorStatuses[status.clamp(0, 2)].toUpperCase()} • ${cars.length} araç',
            fg: status == 0 ? C.emerald700 : (status == 1 ? C.amber700 : C.rose700),
            bg: status == 0 ? C.emerald50 : (status == 1 ? C.amber50 : C.rose50),
          ),
          if (onClose != null) ...[const SizedBox(width: 8), _CloseButton(onClose!)],
        ],
      ),
      IconLine(Lu.route, '${c.fromName} → ${c.toName} • ${distanceText(c.distance)}'),
      if (c.accessible) const IconLine(Lu.accessibility, 'Engelsiz: alçak tabanlı araç ve rampa uygun'),
      for (final b in blocks)
        IconLine(Lu.alertTriangle,
            '${b.obstacle.label}${b.street.isEmpty ? '' : ': ${b.street}'} — koridor üzerinde',
            color: C.rose600, textColor: C.rose700, bold: true),
      if (c.note.isNotEmpty) IconLine(Lu.info, c.note),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          SmallBtn(
            label: 'Haritada göster',
            icon: Lu.map,
            onTap: () {
              m.select('corridor', c.id);
              m.fitTo(c.points);
            },
          ),
          if (admin) ...[
            for (var i = 0; i < corridorStatuses.length; i++)
              MapChip(label: corridorStatuses[i], active: c.status == i, onTap: () => m.setCorridorStatus(c, i)),
            SmallBtn(label: 'Engellere göre yeniden çiz', icon: Lu.refreshCw, onTap: () => m.recalcCorridor(c)),
            SmallBtn(label: 'Sil', icon: Lu.trash2, bg: C.rose50, fg: C.rose700, onTap: () => m.deleteCorridor(c)),
          ],
        ],
      ),
    ]);
  }
}

/// İhtiyaç talebinin ayrıntısı: skor, eşleşen gönüllü, rota.
class RequestDetail extends StatelessWidget {
  const RequestDetail({super.key, required this.request, this.onClose, this.onShowMap, this.rank});

  final SupplyRequest request;

  /// Öncelik sırası (eşleştirme panosunda).
  final int? rank;
  final VoidCallback? onClose;

  /// Yetkili panelinde harita sekmesine geçmek için.
  final VoidCallback? onShowMap;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final r = request;
    final score = priorityOf(r);
    final target = requestPoint(r);
    final candidates = m.candidatesFor(r);
    final best = candidates.isEmpty ? null : candidates.first;
    return VStack(gap: 10, children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${rank == null ? '' : '$rank. '}${r.placeName.isEmpty ? r.person : r.placeName}',
                    style: ts(Fs.base, w: w7)),
                Text('${r.id} • ${r.person} • ${hzAgo(r.at)}', style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          StatusPill('Skor ${score.value} • ${score.label}', fg: C.white, bg: score.color),
          if (onClose != null) ...[const SizedBox(width: 8), _CloseButton(onClose!)],
        ],
      ),
      IconLine(Lu.package, 'Talep: ${r.items} • ${r.people} kişi${r.vulnerable ? ' • engelli/yaşlı/hasta var' : ''}',
          textColor: C.stone800, bold: true),
      Text(score.explain, style: ts(Fs.x11, c: C.stone400)),
      if (target == null) const IconLine(Lu.circleAlert, 'Konum yok: mesafe hesaplanamıyor.', color: C.amber600),
      if (target != null && _corridorNear(m, target) != null)
        IconLine(
          Lu.route,
          'Koridor: ${_corridorNear(m, target)!.name} (${corridorStatuses[_corridorNear(m, target)!.status.clamp(0, 2)].toLowerCase()})',
          color: C.emerald600,
        ),
      Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: C.stone50,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.stone100),
        ),
        child: r.matchedUid.isNotEmpty
            ? IconLine(Lu.checkCircle2,
                'EŞLEŞEN: ${r.matchedName} • ${requestStages[r.statusIndex.clamp(0, requestStages.length - 1)]}',
                color: C.emerald600, textColor: C.emerald800, bold: true)
            : (best == null
                ? const IconLine(Lu.users, 'Onaylı gönüllü yok. Gönüllüler sekmesinden başvuruları onayla.')
                : IconLine(
                    Lu.userCheck,
                    'ÖNERİ: ${best.volunteer.name}'
                    '${best.meters == null ? '' : ' • ${distanceText(best.meters!)}'}'
                    '${best.skill ? ' • beceri uygun' : ''}'
                    '${best.busy > 0 ? ' • ${best.busy} açık görevi var' : ''}',
                    color: C.sky600,
                    textColor: C.stone800,
                    bold: true,
                  )),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (r.matchedUid.isEmpty && best != null)
            SmallBtn(
              label: 'Eşleştirmeyi onayla ve görevlendir',
              icon: Lu.check,
              bg: C.emerald600,
              fg: C.white,
              onTap: () => m.assignRequest(r, best.volunteer),
            ),
          if (candidates.isNotEmpty)
            SmallBtn(
              label: r.matchedUid.isEmpty ? 'Başka gönüllü seç' : 'Gönüllüyü değiştir',
              icon: Lu.users,
              onTap: () => showCandidates(context, r),
            ),
          if (r.matchedUid.isNotEmpty && r.statusIndex < 3) ...[
            SmallBtn(label: 'Teslim edildi', icon: Lu.checkCircle2, onTap: () => s.setRequestStatus(r, 3)),
            SmallBtn(label: 'Eşleştirmeyi kaldır', icon: Lu.circleX, onTap: () => m.unassignRequest(r)),
          ],
          if (target != null)
            SmallBtn(
              label: 'Haritada rota',
              icon: Lu.route,
              bg: C.stone900,
              fg: C.white,
              onTap: () {
                final from = r.matchedUid.isNotEmpty ? m.volunteerPoints[r.matchedUid] : null;
                final depot = _nearestDepot(m, target);
                m.startRoute(
                  to: target,
                  toName: r.placeName.isEmpty ? r.id : r.placeName,
                  from: from ?? depot?.point,
                  fromName: from != null ? r.matchedName : (depot?.name ?? ''),
                );
                onShowMap?.call();
              },
            ),
          if (r.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, onTap: () => s.dial(r.phone)),
        ],
      ),
    ]);
  }

  /// Teslim noktasına 400 m'den yakın koridor.
  static Corridor? _corridorNear(HzMap m, LatLng target) {
    for (final c in m.corridors) {
      if (c.points.length > 1 && nearestOnLine(target, c.points).meters <= 400) return c;
    }
    return null;
  }

  static AidPlace? _nearestDepot(HzMap m, LatLng target) {
    AidPlace? best;
    var bestD = double.infinity;
    for (final p in m.places) {
      if (p.kind.key != 'depo' && p.kind.key != 'dagitim') continue;
      final d = metersBetween(p.point, target);
      if (d < bestD) {
        bestD = d;
        best = p;
      }
    }
    return best;
  }
}

/// Talebe gönüllü seçme penceresi.
void showCandidates(BuildContext context, SupplyRequest r) {
  showHzSheet<void>(
    context,
    title: '${r.id} için gönüllü seç',
    builder: (ctx) {
      final m = hzOf(ctx).map;
      final list = m.candidatesFor(r);
      return VStack(gap: 8, children: [
        Text('Beceri uyanlar önce, sonra en az işi olan ve en yakın olanlar.', style: ts(Fs.xs, c: C.stone500)),
        for (final c in list)
          Pressable(
            onTap: () {
              m.assignRequest(r, c.volunteer);
              Navigator.of(ctx).pop();
            },
            pressScale: 0.98,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: r.matchedUid == c.volunteer.uid ? C.emerald50 : C.stone50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  InitialsAvatar(HzState.initialsOf(c.volunteer.name), size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.volunteer.name, style: ts(Fs.sm, w: w7)),
                        Text(
                          [
                            if (c.meters != null) distanceText(c.meters!) else 'konum yok',
                            if (c.skill) 'beceri uygun',
                            if (c.busy > 0) '${c.busy} açık görev',
                            if (c.volunteer.skills.isNotEmpty) c.volunteer.skills.take(2).join(', '),
                          ].join(' • '),
                          style: ts(Fs.xs, c: C.stone500),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Lu.chevronRight, size: 16, color: C.stone300),
                ],
              ),
            ),
          ),
      ]);
    },
  );
}

// ============================================================================
// YETKİLİ: HARİTA AYARLARI
// ============================================================================

void showMapSettings(BuildContext context) {
  final m = hzOf(context).map;
  final key = TextEditingController(text: m.orsKey);
  showHzSheet<void>(
    context,
    title: 'Harita ve rota ayarları',
    builder: (ctx) => VStack(gap: 14, children: [
      Text('Afet sayacı', style: ts(Fs.sm, w: w7)),
      Text(
        m.disasterStart == null
            ? 'Başlangıç ayarlanmadı. Panoda "Canlı" yazar.'
            : 'Başlangıç: ${_dateText(m.disasterStart!)} • ${m.disasterLabel}',
        style: ts(Fs.xs, c: C.stone500),
      ),
      SmallBtn(
        label: 'Afet başlangıcını şimdi olarak ayarla',
        icon: Lu.clock,
        onTap: () {
          m.setDisasterStartNow();
          Navigator.of(ctx).pop();
        },
      ),
      const Divider(height: 8, color: C.stone100),
      Text('Rota servisi anahtarı (isteğe bağlı)', style: ts(Fs.sm, w: w7)),
      Text(
        'openrouteservice.org üzerinden ücretsiz alınan anahtar girilirse kapalı yollar kesin olarak atlanır '
        've yönergeler Türkçe gelir. Boş bırakılırsa yedek servis (OSRM) kullanılır. Anahtar, giriş yapmış '
        'kullanıcıların uygulamasına iletilir.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
      MapTextField(controller: key, hint: 'openrouteservice anahtarı'),
      SmallBtn(
        label: 'Kaydet',
        icon: Lu.check,
        bg: C.emerald600,
        fg: C.white,
        vertical: 14,
        expand: true,
        onTap: () {
          m.saveOrsKey(key.text);
          Navigator.of(ctx).pop();
        },
      ),
    ]),
  );
}

String _dateText(DateTime t) {
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(t.day)}.${two(t.month)}.${t.year} ${two(t.hour)}:${two(t.minute)}';
}
