import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'hz_geo.dart';
import 'hz_map_data.dart';
import 'hz_map_page.dart';
import 'hz_map_view.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// Erişilebilir ulaşım koridoru, araç sağlama, nakil talebi ve
// "Yakınımdakiler" (gerçek OpenStreetMap verisi + AFAD alanları).

class CorridorScreen extends StatelessWidget {
  const CorridorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final fit = [for (final c in m.corridors) ...c.points];
    final selection = mapSelectionDetail(context, admin: false);
    final openMine = m.myTransports.where((t) => t.open).toList();
    final myTasks = m.driverTransports.where((t) => t.status == 1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            children: [
              Pressable(
                onTap: () => s.setSubScreen(null),
                pressScale: 0.95,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.round),
                  child: const Icon(Lu.arrowLeft, size: 16, color: C.stone800),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Erişilebilir Ulaşım Koridoru',
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.base, w: w7, ls: tight(Fs.base))),
                    Text('${m.corridors.length} koridor • ${m.readyVehicles.length} araç hazır',
                        style: ts(Fs.xs, c: C.stone500)),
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
                    Text('Canlı • AFAD', style: ts(Fs.x11, w: w7, c: C.emerald700)),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 250,
          child: HzMapView(
            layers: const MapLayers(incidents: true, places: true, corridors: true, vehicles: true),
            initialFit: fit,
          ),
        ),
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: VStack(gap: 14, children: [
                if (selection != null)
                  Container(padding: const EdgeInsets.all(16), decoration: whiteCard(22, Sh.card), child: selection),
                if (myTasks.isNotEmpty) ...[
                  const SectionLabel('Nakil görevlerin', bottom: 0, color: C.sky600),
                  for (final t in myTasks) _TransportCard(transport: t, driver: true),
                ],
                if (openMine.isNotEmpty) ...[
                  const SectionLabel('Nakil taleplerin', bottom: 0),
                  for (final t in openMine) _TransportCard(transport: t, driver: false),
                ],
                const SectionLabel('Koridor canlı durumu (öncelikli ulaşım)', bottom: 0),
                if (m.corridors.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: whiteCard(22, Sh.card),
                    child: Text(
                      'Henüz tanımlı koridor yok. Koridorları AFAD yetkilileri, kapalı yolları atlayacak şekilde '
                      'haritadan oluşturur. Bu sırada nakil talebi gönderebilir ya da aracını sağlayabilirsin.',
                      style: ts(Fs.xs, c: C.stone500, h: 1.5),
                    ),
                  ),
                for (final c in m.corridors)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: whiteCard(22, Sh.card),
                    child: VStack(gap: 10, children: [
                      CorridorDetail(corridor: c, admin: false),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SmallBtn(
                          label: 'Tahliye / nakil talebi oluştur',
                          icon: Lu.accessibility,
                          border: C.stone200,
                          bg: C.white,
                          onTap: () => showTransportSheet(context, corridorId: c.id),
                        ),
                      ),
                    ]),
                  ),
                if (m.myVehicles.isNotEmpty) ...[
                  const SectionLabel('Sağladığın araçlar', bottom: 0),
                  for (final v in m.myVehicles)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: whiteCard(22, Sh.card),
                      child: VehicleDetail(vehicle: v, admin: false),
                    ),
                ],
                Row(
                  children: [
                    Expanded(
                      child: SmallBtn(
                        label: 'Yol / engel bildir',
                        icon: Lu.alertTriangle,
                        bg: C.white,
                        fg: C.rose600,
                        border: C.rose100,
                        vertical: 14,
                        expand: true,
                        onTap: () {
                          s.setSubScreen('map');
                          m.startReport();
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SmallBtn(
                        label: 'Lojistik aracı sağla',
                        icon: Lu.truck,
                        bg: C.white,
                        fg: C.emerald700,
                        border: C.emerald100,
                        vertical: 14,
                        expand: true,
                        onTap: () => showVehicleSheet(context),
                      ),
                    ),
                  ],
                ),
                SmallBtn(
                  label: 'Erişilebilir ulaşım / tahliye talebi gönder',
                  icon: Lu.accessibility,
                  bg: C.stone900,
                  fg: C.white,
                  vertical: 16,
                  expand: true,
                  onTap: () => showTransportSheet(context),
                ),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

class _TransportCard extends StatelessWidget {
  const _TransportCard({required this.transport, required this.driver});

  final TransportRequest transport;

  /// true: bu görev bana (aracın sahibine) atanmış.
  final bool driver;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final t = transport;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(22, Sh.card),
      child: VStack(gap: 8, children: [
        Row(
          children: [
            Expanded(
              child: Text(driver ? '${t.person} • ${t.people} kişi' : '${t.people} kişi • ${t.toName.isEmpty ? 'Güvenli alana' : t.toName}',
                  style: ts(Fs.sm, w: w7)),
            ),
            StatusPill(transportStatuses[t.status.clamp(0, 3)],
                fg: t.status == 1 ? C.sky600 : C.amber700, bg: t.status == 1 ? C.sky50 : C.amber50),
          ],
        ),
        IconLine(Lu.mapPin, 'Nereden: ${t.fromName}'),
        if (t.toName.isNotEmpty) IconLine(Lu.flag, 'Nereye: ${t.toName}'),
        if (t.wheelchair > 0) IconLine(Lu.accessibility, '${t.wheelchair} tekerlekli sandalye kullanıcısı'),
        if (t.note.isNotEmpty) IconLine(Lu.info, t.note),
        if (!driver && t.status == 1)
          IconLine(Lu.truck, 'Araç yolda: ${t.driverName}', color: C.sky600, textColor: C.stone800, bold: true),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (driver && t.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, onTap: () => s.dial(t.phone)),
            if (!driver && t.status == 1 && t.driverPhone.isNotEmpty)
              SmallBtn(label: 'Sürücüyü ara', icon: Lu.phone, onTap: () => s.dial(t.driverPhone)),
            if (driver && t.from != null)
              SmallBtn(
                label: 'Kişiye rota',
                icon: Lu.route,
                bg: C.stone900,
                fg: C.white,
                onTap: () {
                  s.setSubScreen('map');
                  m.startRoute(to: t.from, toName: t.fromName);
                },
              ),
            if (driver && t.from != null && t.to != null)
              SmallBtn(
                label: 'Alana rota',
                icon: Lu.flag,
                onTap: () {
                  s.setSubScreen('map');
                  m.startRoute(from: t.from, fromName: t.fromName, to: t.to, toName: t.toName);
                },
              ),
            if (driver) SmallBtn(label: 'Tamamlandı', icon: Lu.checkCircle2, onTap: () => m.finishTransport(t)),
            if (!driver && t.status == 0)
              SmallBtn(label: 'İptal et', icon: Lu.circleX, bg: C.rose50, fg: C.rose700, onTap: () => m.cancelTransport(t)),
          ],
        ),
      ]),
    );
  }
}

// ============================================================================
// NAKİL TALEBİ PENCERESİ
// ============================================================================

void showTransportSheet(BuildContext context, {String corridorId = ''}) {
  showHzSheet<void>(
    context,
    title: 'Tahliye / nakil talebi',
    builder: (ctx) => _TransportForm(corridorId: corridorId),
  );
}

class _TransportForm extends StatefulWidget {
  const _TransportForm({required this.corridorId});

  final String corridorId;

  @override
  State<_TransportForm> createState() => _TransportFormState();
}

class _TransportFormState extends State<_TransportForm> {
  int _people = 1;
  int _wheelchair = 0;
  String _placeId = '';
  late String _corridorId = widget.corridorId;
  final TextEditingController _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await hzOf(context).map.requestTransport(
          people: _people,
          wheelchair: _wheelchair,
          toPlaceId: _placeId,
          corridorId: _corridorId,
          note: _note.text,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final m = hzOf(context).map;
    return VStack(gap: 14, children: [
      Text(
        'Konumun talebe eklenir. Koordinasyon ekibi uygun (gerekirse engelsiz) bir aracı yönlendirir; '
        'araç yola çıkınca bildirim alırsın.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
      Row(
        children: [
          Expanded(child: Text('Kaç kişi?', style: ts(Fs.sm, w: w6))),
          CountStepper(value: _people, min: 1, onChanged: (v) => setState(() => _people = v.clamp(1, 60))),
        ],
      ),
      Row(
        children: [
          Expanded(child: Text('Tekerlekli sandalye kullanan', style: ts(Fs.sm, w: w6))),
          CountStepper(value: _wheelchair, onChanged: (v) => setState(() => _wheelchair = v.clamp(0, _people))),
        ],
      ),
      if (m.places.isNotEmpty) ...[
        Text('Nereye? (isteğe bağlı)', style: ts(Fs.xs, w: w7, c: C.stone500)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final p in m.placesByDistance.take(6))
              MapChip(
                label: p.name,
                icon: p.kind.icon,
                color: p.kind.color,
                active: _placeId == p.id,
                onTap: () => setState(() => _placeId = _placeId == p.id ? '' : p.id),
              ),
          ],
        ),
      ],
      if (m.corridors.isNotEmpty) ...[
        Text('Koridor (isteğe bağlı)', style: ts(Fs.xs, w: w7, c: C.stone500)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in m.corridors)
              MapChip(
                label: c.name,
                icon: Lu.route,
                color: C.emerald600,
                active: _corridorId == c.id,
                onTap: () => setState(() => _corridorId = _corridorId == c.id ? '' : c.id),
              ),
          ],
        ),
      ],
      MapTextField(controller: _note, hint: 'Not: ör. 3. kat, asansör çalışmıyor', maxLines: 2),
      SmallBtn(
        label: 'Talebi gönder',
        icon: Lu.send,
        bg: C.stone900,
        fg: C.white,
        vertical: 14,
        expand: true,
        busy: _busy,
        onTap: _send,
      ),
    ]);
  }
}

// ============================================================================
// ARAÇ SAĞLA PENCERESİ
// ============================================================================

void showVehicleSheet(BuildContext context) {
  showHzSheet<void>(context, title: 'Lojistik aracı sağla', builder: (ctx) => const _VehicleForm());
}

class _VehicleForm extends StatefulWidget {
  const _VehicleForm();

  @override
  State<_VehicleForm> createState() => _VehicleFormState();
}

class _VehicleFormState extends State<_VehicleForm> {
  String _type = vehicleTypes.first;
  int _capacity = 8;
  bool _accessible = false;
  final TextEditingController _note = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await hzOf(context).map.offerVehicle(
          type: _type,
          capacity: _capacity,
          accessible: _accessible,
          note: _note.text,
        );
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop();
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return VStack(gap: 14, children: [
      Text(
        'Aracın lojistik havuzuna eklenir. Konumun ve telefon numaran yalnızca görev için kullanılır. '
        'Görev atanınca bildirim alırsın; istediğin zaman "Pasif" yapabilirsin.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final t in vehicleTypes)
            MapChip(
              label: t,
              active: _type == t,
              onTap: () => setState(() {
                _type = t;
                if (t.contains('Alçak') || t == 'Ambulans') _accessible = true;
              }),
            ),
        ],
      ),
      Row(
        children: [
          Expanded(child: Text('Kaç kişi taşıyabilir?', style: ts(Fs.sm, w: w6))),
          CountStepper(value: _capacity, min: 1, onChanged: (v) => setState(() => _capacity = v.clamp(1, 60))),
        ],
      ),
      Row(
        children: [
          Expanded(child: Text('Tekerlekli sandalye uygun (rampa/alçak taban)', style: ts(Fs.sm, w: w6))),
          MapChip(
            label: _accessible ? 'Evet' : 'Hayır',
            icon: _accessible ? Lu.accessibility : Lu.x,
            color: C.emerald600,
            active: _accessible,
            onTap: () => setState(() => _accessible = !_accessible),
          ),
        ],
      ),
      MapTextField(controller: _note, hint: 'Not: ör. akşam 20:00\'ye kadar müsaitim', maxLines: 2),
      SmallBtn(
        label: 'Aracımı ekle',
        icon: Lu.truck,
        bg: C.emerald600,
        fg: C.white,
        vertical: 14,
        expand: true,
        busy: _busy,
        onTap: _send,
      ),
    ]);
  }
}

// ============================================================================
// YAKINIMDAKİLER
// ============================================================================

class NearbyPlacesScreen extends StatefulWidget {
  const NearbyPlacesScreen({super.key});

  @override
  State<NearbyPlacesScreen> createState() => _NearbyPlacesScreenState();
}

class _NearbyPlacesScreenState extends State<NearbyPlacesScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) hzOf(context).map.loadOsmPlaces();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final me = m.myPoint;
    const kinds = ['Tümü', 'Toplanma', 'Hastane', 'Eczane'];

    final items = <({String kind, String name, String detail, LatLng point, bool afad})>[
      for (final p in m.places)
        (
          kind: p.kind.key == 'saglik' ? 'Hastane' : 'Toplanma',
          name: p.name,
          detail: [p.kind.label, if (p.note.isNotEmpty) p.note].join(' • '),
          point: p.point,
          afad: true,
        ),
      for (final o in m.osmPlaces)
        (
          kind: switch (o.kind) { 'hastane' => 'Hastane', 'eczane' => 'Eczane', _ => 'Toplanma' },
          name: o.name,
          detail: o.address,
          point: o.point,
          afad: false,
        ),
    ].where((e) => m.nearbyKind == 'Tümü' || e.kind == m.nearbyKind).toList();
    if (me != null) {
      items.sort((a, b) => metersBetween(me, a.point).compareTo(metersBetween(me, b.point)));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubHeader(title: 'Yakınımdakiler', onBack: () => s.setSubScreen(null)),
        Expanded(
          child: ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              child: VStack(gap: 14, children: [
                Text(
                  me == null
                      ? 'Konumun alınamadı; Sakarya merkezine göre listeleniyor.'
                      : 'Konumuna göre yakından uzağa. Veriler AFAD alanları ve OpenStreetMap\'ten gelir.',
                  style: ts(Fs.xs, c: C.stone500),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final k in kinds) MapChip(label: k, active: m.nearbyKind == k, onTap: () => m.setNearbyKind(k)),
                    SmallBtn(
                      label: 'Yenile',
                      icon: Lu.refreshCw,
                      busy: m.osmLoading,
                      onTap: () => m.loadOsmPlaces(force: true),
                    ),
                  ],
                ),
                if (m.osmLoading && items.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator(color: C.emerald600)),
                  ),
                if (m.osmError != null && items.isEmpty) Text(m.osmError!, style: ts(Fs.xs, c: C.rose600)),
                if (items.isNotEmpty)
                  DividedCard(children: [
                    for (final e in items.take(40))
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(e.kind.toUpperCase(),
                                          style: ts(Fs.x10, w: w7, c: C.emerald600, ls: wider(Fs.x10))),
                                      if (e.afad) ...[
                                        const SizedBox(width: 6),
                                        const StatusPill('AFAD', fg: C.white, bg: C.emerald600),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(e.name, style: ts(Fs.sm, w: w7)),
                                  if (e.detail.isNotEmpty) Text(e.detail, style: ts(Fs.xs, c: C.stone500)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Pressable(
                              onTap: () {
                                s.setSubScreen('map');
                                m.startRoute(to: e.point, toName: e.name);
                              },
                              pressScale: 0.96,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                decoration: BoxDecoration(color: C.emerald50, borderRadius: BorderRadius.circular(12)),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(me == null ? 'Rota' : distanceText(metersBetween(me, e.point)),
                                        style: ts(Fs.xs, w: w7, c: C.emerald700)),
                                    Text('Güvenli rota', style: ts(Fs.x10, w: w5, c: op(C.emerald600, 80))),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ]),
                Text('Rota, bildirilen kapalı yolları ve tehlikeleri atlayarak çizilir.',
                    style: ts(Fs.x11, c: C.stone400)),
              ]),
            ),
          ),
        ),
      ],
    );
  }
}

/// Onaylı gönüllüye atanan teslimatlar (Sonra sekmesi).
class AssignmentList extends StatelessWidget {
  const AssignmentList({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final open = m.myAssignments.where((r) => r.statusIndex < 3).toList();
    return VStack(gap: 10, children: [
      Row(
        children: [
          Expanded(
            child: Text(
              open.isEmpty ? 'Sana atanmış teslimat yok' : '${open.length} teslimat sana atandı',
              style: ts(Fs.xs, w: w6, c: open.isEmpty ? C.stone500 : C.sky600),
            ),
          ),
          SmallBtn(
            label: 'Konumumu paylaş',
            icon: Lu.locateFixed,
            busy: m.locating,
            onTap: m.shareVolunteerLocation,
          ),
        ],
      ),
      for (final r in open)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.sky50, borderRadius: BorderRadius.circular(16)),
          child: VStack(gap: 8, children: [
            Text('${r.id} • ${r.items}', style: ts(Fs.sm, w: w7)),
            IconLine(Lu.mapPin, '${r.placeName.isEmpty ? 'Teslim yeri belirtilmedi' : r.placeName} • ${r.people} kişi'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (r.hasPoint)
                  SmallBtn(
                    label: 'Rota',
                    icon: Lu.route,
                    bg: C.stone900,
                    fg: C.white,
                    onTap: () {
                      s.setSubScreen('map');
                      m.startRoute(to: LatLng(r.lat!, r.lng!), toName: r.placeName);
                    },
                  ),
                if (r.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, bg: C.white, onTap: () => s.dial(r.phone)),
                SmallBtn(
                  label: 'Teslim ettim',
                  icon: Lu.checkCircle2,
                  bg: C.emerald600,
                  fg: C.white,
                  onTap: () => m.deliverRequest(r),
                ),
              ],
            ),
          ]),
        ),
    ]);
  }
}
