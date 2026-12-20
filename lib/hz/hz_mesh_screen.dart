import 'package:flutter/material.dart';

import 'hz_geo.dart';
import 'hz_map_view.dart';
import 'hz_mesh.dart';
import 'hz_style.dart';
import 'hz_widgets.dart';

// İnternetsiz (Bluetooth) mesajlaşma ekranı.

class MeshScreen extends StatefulWidget {
  const MeshScreen({super.key});

  @override
  State<MeshScreen> createState() => _MeshScreenState();
}

class _MeshScreenState extends State<MeshScreen> {
  final ScrollController _scroll = ScrollController();
  int _lastCount = 0;

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _scrollToEnd(int count) {
    if (count == _lastCount) return;
    _lastCount = count;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final mesh = s.mesh;
    _scrollToEnd(mesh.messages.length);
    final peers = mesh.peers.values.toList()..sort((a, b) => (b.connected ? 1 : 0).compareTo(a.connected ? 1 : 0));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubHeader(title: 'Bluetooth mesajlaşma', onBack: () => s.setSubScreen(null)),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: whiteCard(22, Sh.card),
                child: VStack(gap: 10, children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: mesh.active ? C.sky50 : C.stone100,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Lu.radio, size: 20, color: mesh.active ? C.sky600 : C.stone500),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              mesh.active ? 'Yakındaki telefonlar aranıyor' : 'İnternetsiz mesajlaşma kapalı',
                              style: ts(Fs.sm, w: w7),
                            ),
                            Text(
                              mesh.active
                                  ? '${mesh.connectedCount} bağlı • ${mesh.peers.length} bulundu'
                                  : 'Şebeke ve internet yokken çalışır',
                              style: ts(Fs.xs, c: C.stone500),
                            ),
                          ],
                        ),
                      ),
                      if (mesh.active) const PulseDot(color: C.sky600),
                    ],
                  ),
                  Text(
                    'Bluetooth ve Wi-Fi ile yakındaki (yaklaşık 50–100 m) Akım kullanıcılarını bulur. '
                    'Mesajın, bağlı telefonlar üzerinden en fazla 3 kez aktarılarak daha uzağa ulaşır. '
                    'Bluetooth, konum ve Wi-Fi açık olmalı.',
                    style: ts(Fs.xs, c: C.stone500, h: 1.5),
                  ),
                  if (!HzMesh.supported)
                    const IconLine(Lu.info, 'Bu özellik yalnızca Android uygulamasında çalışır.', color: C.amber600),
                  if (mesh.error != null)
                    IconLine(Lu.circleAlert, mesh.error!, color: C.rose600, textColor: C.rose700, bold: true),
                  SmallBtn(
                    label: mesh.active ? 'Durdur' : 'Bluetooth\'u başlat',
                    icon: mesh.active ? Lu.circleX : Lu.radio,
                    bg: mesh.active ? C.stone100 : C.sky600,
                    fg: mesh.active ? C.stone800 : C.white,
                    vertical: 14,
                    expand: true,
                    busy: mesh.starting,
                    onTap: mesh.active ? mesh.stop : mesh.start,
                  ),
                ]),
              ),
              if (peers.isNotEmpty) ...[
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final p in peers)
                      MapChip(
                        label: p.connected ? p.name : (p.connecting ? '${p.name} • bağlanıyor' : '${p.name} • bağlan'),
                        icon: p.connected ? Lu.checkCircle2 : Lu.users,
                        color: C.sky600,
                        active: p.connected,
                        onTap: () => mesh.connect(p.id),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final q in const [
                    'Güvendeyim',
                    'Yardım lazım',
                    'Enkaz altında biri var',
                    'Su ve ilaç lazım',
                  ])
                    SmallBtn(label: q, bg: C.white, border: C.stone200, onTap: () => mesh.send(q)),
                  MapChip(
                    label: mesh.shareLocation ? 'Konumum ekleniyor' : 'Konum eklenmiyor',
                    icon: Lu.locateFixed,
                    color: C.emerald600,
                    active: mesh.shareLocation,
                    onTap: () {
                      mesh.toggleShareLocation();
                      if (mesh.shareLocation && s.map.myPoint == null) s.map.locate(fit: false);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (mesh.messages.isEmpty)
                Text('Henüz mesaj yok.', textAlign: TextAlign.center, style: ts(Fs.xs, c: C.stone400)),
              for (final m in mesh.messages) _Bubble(message: m),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: C.white,
            border: Border(top: BorderSide(color: C.stone100)),
          ),
          child: Row(
            children: [
              Expanded(
                child: MapTextField(
                  controller: mesh.draft,
                  hint: 'Yakındakilere mesaj yaz',
                  onSubmitted: (_) => mesh.send(),
                ),
              ),
              const SizedBox(width: 8),
              SmallBtn(label: 'Gönder', icon: Lu.send, bg: C.sky600, fg: C.white, vertical: 13, onTap: mesh.send),
            ],
          ),
        ),
      ],
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message});

  final MeshMessage message;

  @override
  Widget build(BuildContext context) {
    final m = message;
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(m.at.hour)}:${two(m.at.minute)}';
    return Align(
      alignment: m.mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: const BoxConstraints(maxWidth: 300),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: m.mine ? C.sky600 : C.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: m.mine ? null : Sh.card12Light,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!m.mine) Text(m.from, style: ts(Fs.x11, w: w7, c: C.sky600)),
            Text(m.text, style: ts(Fs.sm, c: m.mine ? C.white : C.stone800)),
            if (m.point != null)
              Text('Konum: ${coordText(m.point!)}', style: ts(Fs.x11, c: m.mine ? op(C.white, 80) : C.stone500)),
            Text(
              '$time${m.hops > 0 ? ' • ${m.hops} telefon üzerinden' : ''}',
              style: ts(Fs.x10, c: m.mine ? op(C.white, 70) : C.stone400),
            ),
          ],
        ),
      ),
    );
  }
}
