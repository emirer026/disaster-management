import 'package:flutter/material.dart';

import 'hz_app.dart';
import 'hz_data.dart';
import 'hz_firebase.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_subscreens.dart';
import 'hz_widgets.dart';

// Yetkili (AFAD koordinasyon) paneli. Vatandaş uygulamasıyla aynı durumu
// paylaşır: gönderilen acil bildirimler, ihtiyaç talepleri, gönüllü başvuruları
// ve tehlike bildirimleri burada görünür; duyurular vatandaşın Mesajlar
// sekmesine düşer.
//
// Panel yalnızca Firestore'da users/{uid}.isAdmin = true olan hesaplarla açılır;
// Firestore kuralları da yetkili olmayan yazmaları reddeder.

class AdminApp extends StatefulWidget {
  const AdminApp({super.key});

  @override
  State<AdminApp> createState() => _AdminAppState();
}

class _AdminAppState extends State<AdminApp> {
  @override
  void initState() {
    super.initState();
    final user = HzFirebase.user;
    if (user != null) hzState.attach(user, admin: true);
  }

  @override
  Widget build(BuildContext context) {
    return HzScope(
      notifier: hzState,
      child: Theme(
        data: hzTheme(),
        child: const Scaffold(body: HzFrame(child: _AdminBody())),
      ),
    );
  }
}

class _AdminBody extends StatefulWidget {
  const _AdminBody();

  @override
  State<_AdminBody> createState() => _AdminBodyState();
}

class _AdminBodyState extends State<_AdminBody> {
  String _tab = 'reports';

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final Widget page = switch (_tab) {
      'requests' => const _RequestsPage(),
      'volunteers' => const _VolunteersPage(),
      'announce' => const _AnnouncePage(),
      _ => const _ReportsPage(),
    };
    return DefaultTextStyle(
      style: ts(Fs.sm),
      child: Material(
        color: C.frameBg,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: HzFadeIn(key: ValueKey(_tab), child: ScrollFrame(child: page))),
                _AdminNav(
                  current: _tab,
                  onSelect: (t) => setState(() => _tab = t),
                  badges: {
                    'reports': s.newUrgentCount,
                    'requests': s.openRequests,
                    'volunteers': s.pendingApplications,
                    'announce': s.newHazards,
                  },
                ),
              ],
            ),
            if (s.toastMsg != null) const HzToast(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- ortak

/// Panel sayfası: başlık + içerik.
class _AdminPage extends StatelessWidget {
  const _AdminPage({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return VStack(
      gap: 20,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Lu.shieldCheck, size: 14, color: C.emerald600),
                        const SizedBox(width: 6),
                        Text('AFAD Koordinasyon • Sakarya', style: ts(Fs.xs, w: w6, c: C.emerald600)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(title, style: ts(Fs.xl, w: w7, ls: tight(Fs.xl))),
                  ],
                ),
              ),
              Pressable(
                onTap: () async {
                  await hzOf(context).signOut();
                  if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                },
                pressScale: 0.95,
                child: Pill(
                  color: C.white,
                  shadow: Sh.round,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Lu.logOut, size: 14, color: C.stone700),
                      const SizedBox(width: 6),
                      Text('Çıkış', style: ts(Fs.xs, w: w7, c: C.stone700)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        ...children.map((c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: c)),
      ],
    );
  }
}

/// Üstte sayı kutucukları (ör. 2 Yeni • 1 Yolda • 3 Güvende).
class _StatRow extends StatelessWidget {
  const _StatRow(this.items);

  final List<(String, int, Color, Color)> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: whiteCard(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${items[i].$2}', style: ts(Fs.x2l, w: w7, c: items[i].$3)),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(color: items[i].$4, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(items[i].$1,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.x11, w: w6, c: C.stone500)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Küçük eylem düğmesi.
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onTap,
    required this.bg,
    required this.fg,
    this.icon,
    this.expand = true,
  });

  final String label;
  final VoidCallback onTap;
  final Color bg;
  final Color fg;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final btn = Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 6),
            ],
            Text(label, style: ts(Fs.xs, w: w6, c: fg)),
          ],
        ),
      ),
    );
    return expand ? Expanded(child: btn) : btn;
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: whiteCard(24),
      child: Text(text, textAlign: TextAlign.center, style: ts(Fs.sm, c: C.stone500)),
    );
  }
}

// ---------------------------------------------------------------- acil bildirimler

class _ReportsPage extends StatefulWidget {
  const _ReportsPage();

  @override
  State<_ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<_ReportsPage> {
  String _filter = 'Tümü';

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final all = s.reports;
    final shown = switch (_filter) {
      'Acil' => all.where((r) => r.urgent && r.status < 2).toList(),
      'Güvende' => all.where((r) => !r.urgent).toList(),
      'Çözüldü' => all.where((r) => r.urgent && r.status == 2).toList(),
      _ => all,
    };

    return _AdminPage(
      title: 'Acil Bildirimler',
      children: [
        _StatRow([
          ('Yeni', all.where((r) => r.urgent && r.status == 0).length, C.rose600, C.rose500),
          ('Ekip yolda', all.where((r) => r.urgent && r.status == 1).length, C.amber600, C.amber500),
          ('Güvende', all.where((r) => !r.urgent).length, C.emerald600, C.emerald500),
        ]),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final f in const ['Tümü', 'Acil', 'Güvende', 'Çözüldü']) ...[
                if (f != 'Tümü') const SizedBox(width: 8),
                FilterPill(label: f, active: _filter == f, onTap: () => setState(() => _filter = f)),
              ],
            ],
          ),
        ),
        if (shown.isEmpty) const _EmptyCard('Bu filtrede bildirim yok.'),
        for (final r in shown) _ReportCard(report: r),
      ],
    );
  }
}

class _ReportCard extends StatelessWidget {
  const _ReportCard({required this.report});

  final EmergencyReport report;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final r = report;
    final safe = !r.urgent;
    final (String label, Color bg, Color fg) = safe
        ? ('Güvende', C.emerald50, C.emerald700)
        : switch (r.status) {
            0 => ('Yeni', C.rose50, C.rose600),
            1 => ('Ekip yönlendirildi', C.amber50, C.amber700),
            _ => ('Çözüldü', C.stone100, C.stone600),
          };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(24),
      child: VStack(gap: 12, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: safe ? C.emerald50 : C.rose50,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(r.icon, size: 20, color: safe ? C.emerald600 : C.rose600),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(r.title, style: ts(Fs.sm, w: w7))),
                      const SizedBox(width: 8),
                      Text(r.time, style: ts(Fs.x11, c: C.stone400)),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text('${r.person} • ${r.detail}', style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(12)),
          child: Row(
            children: [
              const Icon(Lu.mapPin, size: 14, color: C.emerald600),
              const SizedBox(width: 6),
              Expanded(child: Text(r.location, style: ts(Fs.xs, c: C.stone600))),
            ],
          ),
        ),
        Row(
          children: [
            Pill(color: bg, child: Text(label, style: ts(Fs.x11, w: w7, c: fg))),
            const Spacer(),
            if (!safe && r.status == 0)
              _ActionButton(
                label: 'Ekip yönlendir',
                icon: Lu.truck,
                bg: C.stone900,
                fg: C.white,
                expand: false,
                onTap: () => s.setReportStatus(r, 1, '${r.person} için ekip yönlendirildi.'),
              ),
            if (!safe && r.status == 1)
              _ActionButton(
                label: 'Çözüldü',
                icon: Lu.check,
                bg: C.emerald600,
                fg: C.white,
                expand: false,
                onTap: () => s.setReportStatus(r, 2, '${r.person} bildirimi çözüldü olarak kapatıldı.'),
              ),
          ],
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- ihtiyaç talepleri

class _RequestsPage extends StatelessWidget {
  const _RequestsPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final reqs = s.adminRequests;
    int count(int i) => reqs.where((r) => r.statusIndex == i).length;

    return _AdminPage(
      title: 'İhtiyaç Talepleri',
      children: [
        _StatRow([
          ('Alındı', count(0), C.sky600, C.sky600),
          ('Hazırlanıyor', count(1) + count(2), C.amber600, C.amber500),
          ('Teslim', count(3), C.emerald600, C.emerald500),
        ]),
        if (reqs.isEmpty) const _EmptyCard('Henüz talep yok.'),
        for (final req in reqs)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: whiteCard(24),
            child: VStack(gap: 12, children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Pill(
                    color: C.emerald50,
                    child: Text(requestStages[req.statusIndex], style: ts(Fs.xs, w: w7, c: C.emerald700)),
                  ),
                  Text('${req.id} • ${req.time}', style: ts(Fs.xs, c: C.stone400)),
                ],
              ),
              Text(req.items, style: ts(Fs.sm, w: w6, c: C.stone800)),
              Row(
                children: [
                  const Icon(Lu.mapPin, size: 14, color: C.emerald600),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${req.person.isEmpty ? 'Vatandaş' : req.person} • Millet Bahçesi Toplanma Alanı',
                      style: ts(Fs.xs, c: C.stone500),
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  for (var i = 0; i < requestStages.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Container(
                        height: 6,
                        decoration: BoxDecoration(
                          color: i <= req.statusIndex ? C.emerald500 : C.stone100,
                          borderRadius: BorderRadius.circular(99),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              if (req.statusIndex < requestStages.length - 1)
                Row(
                  children: [
                    _ActionButton(
                      label: '${requestStages[req.statusIndex + 1]} olarak işaretle',
                      icon: req.statusIndex + 1 == 3 ? Lu.check : Lu.truck,
                      bg: req.statusIndex + 1 == 3 ? C.emerald600 : C.stone900,
                      fg: C.white,
                      onTap: () {
                        s.advanceRequest(req);
                        s.showToast('${req.id}: ${requestStages[req.statusIndex]}');
                      },
                    ),
                  ],
                ),
            ]),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------- gönüllü başvuruları

class _VolunteersPage extends StatelessWidget {
  const _VolunteersPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final apps = s.applications;

    return _AdminPage(
      title: 'Gönüllü Başvuruları',
      children: [
        _StatRow([
          ('Bekliyor', apps.where((a) => a.status == 0).length, C.amber600, C.amber500),
          ('Onaylı', apps.where((a) => a.status == 1).length, C.emerald600, C.emerald500),
          ('Reddedilen', apps.where((a) => a.status == 2).length, C.stone600, C.stone400),
        ]),
        if (apps.isEmpty) const _EmptyCard('Henüz başvuru yok.'),
        for (final a in apps) _ApplicationCard(app: a),
      ],
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({required this.app});

  final VolunteerApplication app;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final a = app;
    final initials = a.name.split(' ').where((p) => p.isNotEmpty).take(2).map((p) => p[0]).join();
    final (Color bg, Color fg) = switch (a.status) {
      0 => (C.amber50, C.amber700),
      1 => (C.emerald50, C.emerald700),
      _ => (C.stone100, C.stone600),
    };

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(24),
      child: VStack(gap: 12, children: [
        Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(color: C.emerald50, borderRadius: BorderRadius.circular(16)),
              child: Text(initials, style: ts(Fs.sm, w: w7, c: C.emerald700)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.name, style: ts(Fs.sm, w: w7)),
                  Text(a.role, style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            Pill(color: bg, child: Text(applicationStatuses[a.status], style: ts(Fs.x11, w: w7, c: fg))),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final sk in a.skills)
              Pill(
                color: C.stone100,
                child: Text(sk, style: ts(Fs.x11, w: w6, c: C.stone700)),
              ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: a.document == null ? C.amber50 : C.stone50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(a.document == null ? Lu.alertTriangle : Lu.fileText,
                  size: 14, color: a.document == null ? C.amber600 : C.stone600),
              const SizedBox(width: 6),
              Expanded(
                child: Text(a.document ?? 'Eğitim belgesi yüklenmemiş',
                    style: ts(Fs.xs, c: a.document == null ? C.amber700 : C.stone600)),
              ),
              Text(a.time, style: ts(Fs.x11, c: C.stone400)),
            ],
          ),
        ),
        if (a.status == 0)
          Row(
            children: [
              _ActionButton(
                label: 'Onayla',
                icon: Lu.userCheck,
                bg: C.emerald600,
                fg: C.white,
                onTap: () => s.setApplicationStatus(a, 1),
              ),
              const SizedBox(width: 10),
              _ActionButton(
                label: 'Reddet',
                icon: Lu.circleX,
                bg: C.stone100,
                fg: C.stone600,
                onTap: () => s.setApplicationStatus(a, 2),
              ),
            ],
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- duyuru ve tehlikeler

class _AnnouncePage extends StatefulWidget {
  const _AnnouncePage();

  @override
  State<_AnnouncePage> createState() => _AnnouncePageState();
}

class _AnnouncePageState extends State<_AnnouncePage> {
  final _draft = TextEditingController();

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final afad = s.conversations.firstWhere((c) => c.id == 'c2');
    final sent = afad.messages.reversed.toList();

    return _AdminPage(
      title: 'Duyuru ve Tehlikeler',
      children: [
        // Duyuru yaz
        Container(
          padding: const EdgeInsets.all(16),
          decoration: whiteCard(24),
          child: VStack(gap: 12, children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(16)),
                  child: const Icon(Lu.megaphone, size: 20, color: C.rose600),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bölge duyurusu', style: ts(Fs.sm, w: w7)),
                      Text('Sakarya / Adapazarı kanalındaki herkese gider', style: ts(Fs.xs, c: C.stone500)),
                    ],
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
              child: HzField(
                controller: _draft,
                hint: 'Örneğin: "Kent Park\'ta sıcak yemek dağıtımı 21:00\'de başlıyor."',
                minLines: 3,
                maxLines: 5,
              ),
            ),
            BigButton(
              label: 'Duyuruyu gönder',
              icon: Lu.send,
              onTap: () async {
                if (await s.sendAnnouncement(_draft.text)) _draft.clear();
              },
              color: C.stone900,
              radius: 12,
              vertical: 12,
            ),
          ]),
        ),

        // Gönderilenler
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Gönderilen duyurular'),
            DividedCard(children: [
              for (final m in sent.take(4))
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: Icon(Lu.clock, size: 14, color: C.stone400),
                      ),
                      const SizedBox(width: 8),
                      Text(m.time, style: ts(Fs.xs, w: w6, c: C.stone500)),
                      const SizedBox(width: 12),
                      Expanded(child: Text(m.text, style: ts(Fs.xs, c: C.stone700, h: 1.625))),
                    ],
                  ),
                ),
            ]),
          ],
        ),

        // Tehlike bildirimleri
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Tehlike bildirimleri'),
            DividedCard(children: [
              for (final h in s.hazards) _HazardRow(hazard: h),
            ]),
          ],
        ),
      ],
    );
  }
}

class _HazardRow extends StatelessWidget {
  const _HazardRow({required this.hazard});

  final Hazard hazard;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final h = hazard;
    final closed = h.status == 2;
    final (Color bg, Color fg) = switch (h.status) {
      0 => (C.rose50, C.rose600),
      1 => (C.amber50, C.amber700),
      _ => (C.stone100, C.stone600),
    };

    return Opacity(
      opacity: closed ? 0.6 : 1,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: h.high ? C.rose50 : C.amber50,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Lu.alertTriangle, size: 20, color: h.high ? C.rose600 : C.amber600),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(h.title, style: ts(Fs.sm, w: w7))),
                          const SizedBox(width: 8),
                          Text(h.time, style: ts(Fs.x11, c: C.stone400)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text('${h.location} • ${h.distance}', style: ts(Fs.xs, c: C.stone500)),
                      const SizedBox(height: 8),
                      Pill(color: bg, child: Text(hazardStatuses[h.status], style: ts(Fs.x11, w: w7, c: fg))),
                    ],
                  ),
                ),
              ],
            ),
            if (!closed) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  if (h.status == 0) ...[
                    _ActionButton(
                      label: 'Doğrula',
                      icon: Lu.check,
                      bg: C.stone900,
                      fg: C.white,
                      onTap: () => s.setHazardStatus(h, 1),
                    ),
                    const SizedBox(width: 10),
                  ],
                  _ActionButton(
                    label: 'Kapat',
                    icon: Lu.circleX,
                    bg: C.stone100,
                    fg: C.stone600,
                    onTap: () => s.setHazardStatus(h, 2),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- alt menü

class _AdminNav extends StatelessWidget {
  const _AdminNav({required this.current, required this.onSelect, required this.badges});

  final String current;
  final ValueChanged<String> onSelect;
  final Map<String, int> badges;

  static const _items = [
    ('reports', 'Bildirimler', Lu.siren, C.rose600),
    ('requests', 'Talepler', Lu.package, C.emerald600),
    ('volunteers', 'Gönüllüler', Lu.users, C.amber600),
    ('announce', 'Duyuru', Lu.megaphone, C.stone900),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: op(C.white, 95),
        border: Border(top: BorderSide(color: op(C.stone200, 70))),
      ),
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              for (final it in _items)
                Expanded(
                  child: Pressable(
                    onTap: () => onSelect(it.$1),
                    pressScale: null,
                    child: Stack(
                      alignment: Alignment.topCenter,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 10, bottom: 6),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Icon(it.$3, size: 21, color: current == it.$1 ? it.$4 : C.stone400),
                                  if ((badges[it.$1] ?? 0) > 0)
                                    Positioned(
                                      top: -8,
                                      right: -12,
                                      child: Container(
                                        constraints: const BoxConstraints(minWidth: 21),
                                        height: 21,
                                        padding: const EdgeInsets.symmetric(horizontal: 4),
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: C.rose500,
                                          borderRadius: BorderRadius.circular(99),
                                          border: Border.all(color: C.white, width: 2),
                                        ),
                                        child: Text('${badges[it.$1]}',
                                            style: ts(Fs.x10, w: w7, c: C.white, h: 1)),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                it.$2,
                                style: ts(Fs.x11,
                                    w: current == it.$1 ? w7 : w5,
                                    c: current == it.$1 ? it.$4 : C.stone400,
                                    ls: tight(Fs.x11)),
                              ),
                            ],
                          ),
                        ),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: current == it.$1 ? 1 : 0,
                          child: Container(
                            width: 40,
                            height: 2.5,
                            decoration: BoxDecoration(color: it.$4, borderRadius: BorderRadius.circular(99)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            width: 112,
            height: 4,
            decoration: BoxDecoration(color: op(C.stone200, 90), borderRadius: BorderRadius.circular(99)),
          ),
        ],
      ),
    );
  }
}
