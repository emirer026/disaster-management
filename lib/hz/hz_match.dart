import 'package:flutter/material.dart';

import 'hz_data.dart';
import 'hz_geo.dart';
import 'hz_map_data.dart';
import 'hz_map_page.dart';
import 'hz_map_view.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// Yetkili paneli: Eşleştirme Panosu (öncelikli talepler, gönüllü ekipleri,
// koridor ve ulaşım). Tüm sayılar Firestore'daki canlı veriden hesaplanır.

class MatchBoard extends StatefulWidget {
  const MatchBoard({super.key, required this.onOpenMap});

  /// Harita sekmesine geçer.
  final VoidCallback onOpenMap;

  @override
  State<MatchBoard> createState() => _MatchBoardState();
}

class _MatchBoardState extends State<MatchBoard> {
  String _tab = 'priority';
  bool _byScore = true;
  bool _showDone = false;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final reqs = s.adminRequests;
    final critical = reqs.where((r) => r.statusIndex < 2).length;
    final onWay = reqs.where((r) => r.statusIndex == 2).length;
    final done = reqs.where((r) => r.statusIndex >= 3).length;
    final content = switch (_tab) {
      'teams' => _teams(context),
      'corridors' => _corridors(context),
      _ => _priority(context),
    };

    return VStack(gap: 16, children: [
      Row(
        children: [
          Expanded(
            child: Text('Sakarya afet lojistik ve kaynak yönetimi', style: ts(Fs.xs, c: C.stone500)),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: C.rose50,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: C.rose100),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Lu.radio, size: 12, color: C.rose600),
                const SizedBox(width: 6),
                Text(m.disasterLabel, style: ts(Fs.x11, w: w7, c: C.rose600)),
              ],
            ),
          ),
        ],
      ),
      Row(
        children: [
          Expanded(child: _Kpi('$critical', 'Açık ihtiyaç', C.rose600)),
          const SizedBox(width: 8),
          Expanded(child: _Kpi('${s.volunteers.length}', 'Gönüllü', C.sky600)),
          const SizedBox(width: 8),
          Expanded(child: _Kpi('$onWay', 'Eşleşen / yolda', C.amber600)),
          const SizedBox(width: 8),
          Expanded(child: _Kpi('$done', 'Teslim edilen', C.emerald600)),
        ],
      ),
      Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(999)),
        child: Row(
          children: [
            for (final t in const [
              ('priority', 'Öncelikli'),
              ('teams', 'Gönüllü ekipleri'),
              ('corridors', 'Koridor & ulaşım'),
            ])
              Expanded(
                child: Pressable(
                  onTap: () => setState(() => _tab = t.$1),
                  pressScale: null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: _tab == t.$1 ? C.stone900 : C.transparent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(t.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(Fs.xs, w: w7, c: _tab == t.$1 ? C.white : C.stone500)),
                  ),
                ),
              ),
          ],
        ),
      ),
      ...content,
    ]);
  }

  // ---------------------------------------------------------------- öncelikli eşleştirmeler

  List<Widget> _priority(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final list = s.adminRequests
        .where((r) => _showDone || r.statusIndex < 3)
        .where((r) => requestInCategory(r, m.needCategory))
        .toList();
    if (_byScore) {
      list.sort((a, b) => priorityOf(b).value.compareTo(priorityOf(a).value));
    } else {
      list.sort((a, b) => b.at.compareTo(a.at));
    }
    return [
      SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final c in needCategories.where((c) => c != 'Erişilebilir ulaşım')) ...[
              MapChip(label: c, active: m.needCategory == c, onTap: () => m.setNeedCategory(c)),
              const SizedBox(width: 8),
            ],
          ],
        ),
      ),
      Row(
        children: [
          MapChip(
            label: _byScore ? 'Öncelik skoruna göre' : 'En yeni önce',
            icon: Lu.filter,
            active: false,
            onTap: () => setState(() => _byScore = !_byScore),
          ),
          const SizedBox(width: 8),
          MapChip(
            label: 'Teslim edilenler',
            icon: Lu.checkCircle2,
            active: _showDone,
            color: C.emerald600,
            onTap: () => setState(() => _showDone = !_showDone),
          ),
        ],
      ),
      Text(
        'Skor = ihtiyaç türü (en fazla 40) + kişi sayısı (25) + engelli/yaşlı/hasta (10) + bekleme süresi (25).',
        style: ts(Fs.x11, c: C.stone400),
      ),
      if (list.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: whiteCard(22, Sh.card),
          child: Text('Bu süzgece uyan açık ihtiyaç talebi yok.', style: ts(Fs.xs, c: C.stone500)),
        ),
      for (var i = 0; i < list.length; i++)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: whiteCard(22, Sh.card),
          child: RequestDetail(request: list[i], rank: i + 1, onShowMap: widget.onOpenMap),
        ),
      SmallBtn(
        label: 'Toplanma alanı / kaynak noktası ekle',
        icon: Lu.plus,
        bg: C.emerald600,
        fg: C.white,
        vertical: 14,
        expand: true,
        onTap: () {
          m.setMode('addPlace');
          widget.onOpenMap();
        },
      ),
    ];
  }

  // ---------------------------------------------------------------- gönüllü ekipleri

  List<Widget> _teams(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    return [
      SectionLabel('Onaylı gönüllüler (${s.volunteers.length})', bottom: 0),
      if (s.volunteers.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: whiteCard(22, Sh.card),
          child: Text('Henüz onaylı gönüllü yok. Gönüllüler sekmesinden başvuruları onaylayabilirsin.',
              style: ts(Fs.xs, c: C.stone500)),
        ),
      for (final v in s.volunteers)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: whiteCard(22, Sh.card),
          child: _VolunteerRow(volunteer: v, onOpenMap: widget.onOpenMap),
        ),
      SectionLabel('Lojistik araçları (${m.vehicles.length})', bottom: 0),
      if (m.vehicles.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: whiteCard(22, Sh.card),
          child: Text('Henüz araç sağlanmadı. Vatandaşlar "Erişilebilir ulaşım" ekranından araç ekleyebilir.',
              style: ts(Fs.xs, c: C.stone500)),
        ),
      for (final v in m.vehicles)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: whiteCard(22, Sh.card),
          child: VehicleDetail(vehicle: v, admin: true),
        ),
    ];
  }

  // ---------------------------------------------------------------- koridor ve ulaşım

  List<Widget> _corridors(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final open = m.allTransports.where((t) => t.open).toList()
      ..sort((a, b) => (b.wheelchair > 0 ? 1 : 0).compareTo(a.wheelchair > 0 ? 1 : 0));
    final waiting = open.where((t) => t.status == 0).fold<int>(0, (sum, t) => sum + t.people);
    return [
      SectionLabel('Nakil talepleri (${open.length} açık • $waiting kişi bekliyor)', bottom: 0),
      if (open.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: whiteCard(22, Sh.card),
          child: Text('Bekleyen nakil talebi yok.', style: ts(Fs.xs, c: C.stone500)),
        ),
      for (final t in open)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: whiteCard(22, Sh.card),
          child: _TransportAdminRow(transport: t, onOpenMap: widget.onOpenMap),
        ),
      SectionLabel('Koridorlar (${m.corridors.length})', bottom: 0),
      for (final c in m.corridors)
        Container(
          padding: const EdgeInsets.all(14),
          decoration: whiteCard(22, Sh.card),
          child: CorridorDetail(corridor: c, admin: true),
        ),
      SmallBtn(
        label: 'Haritadan yeni koridor oluştur',
        icon: Lu.route,
        bg: C.stone900,
        fg: C.white,
        vertical: 14,
        expand: true,
        onTap: () {
          m.setMode('addCorridor');
          widget.onOpenMap();
        },
      ),
    ];
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.value, this.label, this.color);

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      decoration: whiteCard(18, Sh.card),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: ts(Fs.x2l, w: w7, c: color)),
          Text(label, maxLines: 2, style: ts(Fs.x11, w: w5, c: color)),
        ],
      ),
    );
  }
}

class _VolunteerRow extends StatelessWidget {
  const _VolunteerRow({required this.volunteer, required this.onOpenMap});

  final VolunteerProfile volunteer;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final v = volunteer;
    final at = m.volunteerLocAt[v.uid];
    final point = m.volunteerPoints[v.uid];
    final tasks = s.adminRequests.where((r) => r.matchedUid == v.uid && r.statusIndex < 3).length;
    return VStack(gap: 8, children: [
      Row(
        children: [
          InitialsAvatar(HzState.initialsOf(v.name), size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(v.name, style: ts(Fs.sm, w: w7)),
                Text(v.skills.isEmpty ? (v.role.isEmpty ? 'Gönüllü' : v.role) : v.skills.join(', '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          StatusPill(tasks == 0 ? 'Müsait' : '$tasks görev',
              fg: tasks == 0 ? C.emerald700 : C.amber700, bg: tasks == 0 ? C.emerald50 : C.amber50),
        ],
      ),
      IconLine(Lu.locateFixed, at == null ? 'Konum paylaşmadı' : 'Konum ${hzAgoText(at)} güncellendi'),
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
          if (point != null)
            SmallBtn(
              label: 'Haritada',
              icon: Lu.map,
              onTap: () {
                m.setMode('browse');
                m.select('volunteer', v.uid);
                m.fitTo([point]);
                onOpenMap();
              },
            ),
        ],
      ),
    ]);
  }
}

class _TransportAdminRow extends StatelessWidget {
  const _TransportAdminRow({required this.transport, required this.onOpenMap});

  final TransportRequest transport;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final t = transport;
    final corridor = m.corridorById(t.corridorId);
    return VStack(gap: 8, children: [
      Row(
        children: [
          Expanded(child: Text('${t.person} • ${t.people} kişi', style: ts(Fs.sm, w: w7))),
          StatusPill(transportStatuses[t.status.clamp(0, 3)],
              fg: t.status == 1 ? C.sky600 : C.amber700, bg: t.status == 1 ? C.sky50 : C.amber50),
        ],
      ),
      IconLine(Lu.mapPin, 'Nereden: ${t.fromName} • ${hzAgoText(t.at)}'),
      if (t.toName.isNotEmpty) IconLine(Lu.flag, 'Nereye: ${t.toName}'),
      if (corridor != null) IconLine(Lu.route, 'Koridor: ${corridor.name}'),
      if (t.wheelchair > 0)
        IconLine(Lu.accessibility, '${t.wheelchair} tekerlekli sandalye kullanıcısı — engelsiz araç gerekli',
            color: C.rose600, textColor: C.rose700, bold: true),
      if (t.note.isNotEmpty) IconLine(Lu.info, t.note),
      if (t.status == 1) IconLine(Lu.truck, 'Araç: ${t.driverName}', color: C.sky600),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (t.status == 0)
            SmallBtn(
              label: 'Araç ata',
              icon: Lu.truck,
              bg: C.emerald600,
              fg: C.white,
              onTap: () => _pickVehicle(context, t),
            ),
          if (t.status == 1) SmallBtn(label: 'Tamamlandı', icon: Lu.checkCircle2, onTap: () => m.finishTransport(t)),
          if (t.phone.isNotEmpty) SmallBtn(label: 'Ara', icon: Lu.phone, onTap: () => s.dial(t.phone)),
          if (t.from != null)
            SmallBtn(
              label: 'Haritada rota',
              icon: Lu.route,
              onTap: () {
                final v = m.vehicleById(t.vehicleId);
                m.startRoute(
                  to: t.to ?? t.from,
                  toName: t.to != null ? t.toName : t.fromName,
                  from: t.to != null ? t.from : v?.point,
                  fromName: t.to != null ? t.fromName : (v?.type ?? ''),
                );
                onOpenMap();
              },
            ),
        ],
      ),
    ]);
  }

  static void _pickVehicle(BuildContext context, TransportRequest t) {
    showHzSheet<void>(
      context,
      title: 'Araç seç',
      builder: (ctx) {
        final m = hzOf(ctx).map;
        final list = m.vehicleCandidates(t);
        if (list.isEmpty) {
          return Text('Hazır araç yok. Araç sahipleri "Lojistik aracı sağla" ile ekler.',
              style: ts(Fs.xs, c: C.stone500));
        }
        return VStack(gap: 8, children: [
          Text(
            t.wheelchair > 0
                ? 'Engelsiz araçlar önce, sonra kapasitesi yeten ve en yakın olanlar.'
                : 'Kapasitesi yeten ve en yakın olanlar önce.',
            style: ts(Fs.xs, c: C.stone500),
          ),
          for (final c in list)
            Pressable(
              onTap: () {
                m.assignTransport(t, c.vehicle);
                Navigator.of(ctx).pop();
              },
              pressScale: 0.98,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    Icon(c.vehicle.accessible ? Lu.accessibility : Lu.truck, size: 20, color: C.indigo600),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${c.vehicle.type} • ${c.vehicle.ownerName}', style: ts(Fs.sm, w: w7)),
                          Text(
                            [
                              '${c.vehicle.capacity} kişilik',
                              if (c.vehicle.accessible) 'engelsiz',
                              if (c.meters != null) distanceText(c.meters!) else 'konum yok',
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
}

/// "5 dk önce" (hz_firebase.hzAgo ile aynı, burada içe aktarma döngüsü olmasın diye).
String hzAgoText(DateTime t) {
  final d = DateTime.now().difference(t);
  if (d.inMinutes < 1) return 'şimdi';
  if (d.inMinutes < 60) return '${d.inMinutes} dk önce';
  if (d.inHours < 24) return '${d.inHours} sa önce';
  return '${d.inDays} gün önce';
}

// ============================================================================
// YIKILAN BİNA BİLDİRİMLERİ (yetkili)
// ============================================================================

/// Aynı yerden gelen "bina yıkıldı" bildirimleri: çok bildirilen üstte,
/// eşik ayarlanabilir, onay her zaman elle verilir.
class CollapseBoard extends StatefulWidget {
  const CollapseBoard({super.key, required this.onOpenMap});

  final VoidCallback onOpenMap;

  @override
  State<CollapseBoard> createState() => _CollapseBoardState();
}

class _CollapseBoardState extends State<CollapseBoard> {
  /// 0 bekleyen, 1 onaylanan, 2 reddedilen, 3 tümü
  int _filter = 0;
  int? _threshold;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final m = s.map;
    final saved = m.collapseThreshold;
    final threshold = _threshold ?? saved;
    final all = m.collapseClusters;
    final list = all.where((c) {
      switch (_filter) {
        case 0:
          return !c.approved && !c.rejected;
        case 1:
          return c.approved;
        case 2:
          return c.rejected;
        default:
          return true;
      }
    }).toList();

    return VStack(gap: 14, children: [
      Text(
        'Vatandaşların "Bina yıkıldı / enkaz" bildirimleri 50 m içinde gruplanır. Aynı binayı eşik sayısı kadar '
        'farklı kişi bildirince haritada herkese görünür ve rotalar oradan kaçınır. AFAD onayı her zaman elle verilir.',
        style: ts(Fs.xs, c: C.stone500, h: 1.5),
      ),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: whiteCard(22, Sh.card),
        child: VStack(gap: 10, children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Haritaya düşme eşiği', style: ts(Fs.sm, w: w7)),
                    Text('Kayıtlı: $saved kişi', style: ts(Fs.xs, c: C.stone500)),
                  ],
                ),
              ),
              CountStepper(value: threshold, min: 1, onChanged: (v) => setState(() => _threshold = v.clamp(1, 500))),
            ],
          ),
          if (threshold != saved)
            SmallBtn(
              label: 'Eşiği $threshold kişi olarak kaydet',
              icon: Lu.check,
              bg: C.stone900,
              fg: C.white,
              expand: true,
              onTap: () async {
                await m.setCollapseThreshold(threshold);
                if (mounted) setState(() => _threshold = null);
              },
            ),
        ]),
      ),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final f in const [(0, 'Bekleyen'), (1, 'Onaylanan'), (2, 'Reddedilen'), (3, 'Tümü')])
            MapChip(
              label: '${f.$2} (${_count(all, f.$1)})',
              active: _filter == f.$1,
              onTap: () => setState(() => _filter = f.$1),
            ),
        ],
      ),
      if (list.isEmpty)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: whiteCard(22, Sh.card),
          child: Text('Bu grupta bildirim yok.', style: ts(Fs.xs, c: C.stone500)),
        ),
      for (var i = 0; i < list.length; i++) _clusterCard(context, list[i], i + 1, saved),
    ]);
  }

  static int _count(List<CollapseCluster> all, int f) => switch (f) {
        0 => all.where((c) => !c.approved && !c.rejected).length,
        1 => all.where((c) => c.approved).length,
        2 => all.where((c) => c.rejected).length,
        _ => all.length,
      };

  Widget _clusterCard(BuildContext context, CollapseCluster c, int rank, int threshold) {
    final m = hzOf(context).map;
    final public = m.isClusterPublic(c);
    final (String label, Color fg, Color bg) = c.approved
        ? ('Onaylandı', C.white, C.rose700)
        : c.rejected
            ? ('Reddedildi', C.stone600, C.stone100)
            : public
                ? ('Haritada • onay bekliyor', C.rose700, C.rose50)
                : ('Eşik bekleniyor', C.amber700, C.amber50);
    final notes = c.notes;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(22, Sh.card),
      child: VStack(gap: 10, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(14)),
              child: const Icon(Lu.building2, size: 20, color: C.rose700),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$rank. ${c.address}', style: ts(Fs.sm, w: w7)),
                  Text('İlk: ${hzAgoText(c.first.at)} • Son: ${hzAgoText(c.lastAt)} • ${c.incidents.length} bildirim',
                      style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            StatusPill(label, fg: fg, bg: bg),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: ThinBar(
                value: (c.count / threshold).clamp(0.0, 1.0),
                track: C.stone100,
                fill: public ? C.rose600 : C.amber500,
              ),
            ),
            const SizedBox(width: 10),
            Text('${c.count}/$threshold kişi', style: ts(Fs.xs, w: w7, c: public ? C.rose700 : C.amber700)),
          ],
        ),
        for (final n in notes.take(3)) IconLine(Lu.messageSquare, n),
        if (notes.length > 3) Text('+${notes.length - 3} not daha', style: ts(Fs.x11, c: C.stone400)),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (!c.approved)
              SmallBtn(
                label: 'Onayla',
                icon: Lu.check,
                bg: C.rose600,
                fg: C.white,
                onTap: () => m.setClusterStatus(c, 1),
              ),
            if (!c.rejected)
              SmallBtn(label: 'Reddet', icon: Lu.circleX, onTap: () => m.setClusterStatus(c, 2)),
            if (c.approved || c.rejected)
              SmallBtn(label: 'İncelemeye geri al', icon: Lu.refreshCw, onTap: () => m.setClusterStatus(c, 0)),
            SmallBtn(
              label: 'Haritada',
              icon: Lu.map,
              onTap: () {
                m.setMode('browse');
                m.select('incident', c.id);
                m.fitTo([c.center]);
                widget.onOpenMap();
              },
            ),
          ],
        ),
      ]),
    );
  }
}
