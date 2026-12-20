import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'hz_app.dart';
import 'hz_data.dart';
import 'hz_firebase.dart';
import 'hz_map_data.dart';
import 'hz_map_page.dart';
import 'hz_map_view.dart';
import 'hz_match.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_subscreens.dart';
import 'hz_widgets.dart';

// Yetkili (AFAD koordinasyon) paneli. Yalnızca Firestore'da
// users/{uid}.isAdmin = true olan hesaplarla açılır; kurallar da yetkisiz
// yazmaları reddeder. Tüm veriler canlıdır.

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

/// Panelin gezinme durumu (sekme, filtre, açık ayrıntı).
class _Nav extends InheritedWidget {
  const _Nav({required this.state, required super.child});

  final _AdminBodyState state;

  static _AdminBodyState of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_Nav>()!.state;

  @override
  bool updateShouldNotify(_Nav old) => true;
}

class _AdminBody extends StatefulWidget {
  const _AdminBody();

  @override
  State<_AdminBody> createState() => _AdminBodyState();
}

class _AdminBodyState extends State<_AdminBody> {
  String tab = 'overview';
  String reportFilter = 'Açık';
  String requestFilter = 'Açık';
  String volunteerFilter = 'Bekleyen';
  String? openReportId;
  bool messagesOpen = false;

  void go(String t, {String? reportFilter}) => setState(() {
        tab = t;
        if (reportFilter != null) this.reportFilter = reportFilter;
      });

  void set(VoidCallback f) => setState(f);

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final Widget page = switch (tab) {
      'reports' => const _ReportsPage(),
      'requests' => const _RequestsPage(),
      'match' => const _MatchPage(),
      'collapse' => const _CollapsePage(),
      'volunteers' => const _VolunteersPage(),
      'announce' => const _AnnouncePage(),
      _ => const _OverviewPage(),
    };
    EmergencyReport? openReport;
    for (final r in s.reports) {
      if (r.id == openReportId) openReport = r;
    }

    return _Nav(
      state: this,
      child: DefaultTextStyle(
        style: ts(Fs.sm),
        child: Material(
          color: C.frameBg,
          child: Stack(
            children: [
              if (s.openDmId != null)
                const Positioned.fill(child: DmChatView())
              else
                Column(
                  children: [
                    Expanded(
                      child: HzFadeIn(
                        key: ValueKey(tab),
                        // Harita kendi içinde kayar; kaydırma alanına konmaz.
                        child: tab == 'map' ? const MapPage(admin: true) : ScrollFrame(child: page),
                      ),
                    ),
                    _AdminNav(
                      current: tab,
                      onSelect: (t) => setState(() => tab = t),
                      badges: {
                        'reports': s.openUrgentCount,
                        'requests': s.openRequests,
                        'match': s.adminRequests.where((r) => r.statusIndex < 2 && r.matchedUid.isEmpty).length +
                            s.map.allTransports.where((t) => t.status == 0).length,
                        'map': s.newHazards,
                        'collapse': s.map.pendingCollapseCount,
                        'volunteers': s.pendingApplications,
                      },
                    ),
                  ],
                ),
              if (s.openDmId == null && openReport != null) _ReportSheet(report: openReport),
              if (s.openDmId == null && messagesOpen) const _MessagesSheet(),
              if (s.toastMsg != null) const HzToast(),
            ],
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// ORTAK PARÇALAR
// ============================================================================

/// Panel sayfası: başlık (mesajlar + çıkış) ve içerik.
class _AdminPage extends StatelessWidget {
  const _AdminPage({required this.title, required this.children, this.subtitle});

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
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
                    if (subtitle != null) Text(subtitle!, style: ts(Fs.xs, c: C.stone500)),
                  ],
                ),
              ),
              _CircleButton(
                icon: Lu.messageSquare,
                badge: s.dmUnread,
                onTap: () => nav.set(() => nav.messagesOpen = true),
              ),
              const SizedBox(width: 8),
              _CircleButton(
                icon: Lu.logOut,
                onTap: () async {
                  await s.signOut();
                  if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                },
              ),
            ],
          ),
        ),
        ...children.map((c) => Padding(padding: const EdgeInsets.symmetric(horizontal: 20), child: c)),
      ],
    );
  }
}

class _CircleButton extends StatelessWidget {
  const _CircleButton({required this.icon, required this.onTap, this.badge = 0});

  final IconData icon;
  final VoidCallback onTap;
  final int badge;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.95,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.round),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Center(child: Icon(icon, size: 17, color: C.stone700)),
            if (badge > 0)
              Positioned(
                top: -4,
                right: -4,
                child: _Badge(badge),
              ),
          ],
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.count);

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 20),
      height: 20,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: C.rose500,
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: C.white, width: 2),
      ),
      child: Text('$count', style: ts(Fs.x10, w: w7, c: C.white, h: 1)),
    );
  }
}

/// Küçük eylem düğmesi.
class _Act extends StatelessWidget {
  const _Act(this.label, {required this.onTap, this.icon, this.bg = C.stone900, this.fg = C.white});

  final String label;
  final VoidCallback onTap;
  final IconData? icon;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 14, color: fg),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, w: w6, c: fg)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kişiyi ara / kişiye mesaj gönder.
class _ContactButtons extends StatelessWidget {
  const _ContactButtons({required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    if (phone.isEmpty) return const SizedBox.shrink();
    final s = hzOf(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _MiniRound(icon: Lu.phone, bg: C.emerald50, fg: C.emerald700, onTap: () => s.dial(phone)),
        const SizedBox(width: 6),
        _MiniRound(icon: Lu.messageSquare, bg: C.stone100, fg: C.stone700, onTap: () => _messageTo(s, phone)),
      ],
    );
  }
}

Future<void> _messageTo(HzState s, String phone) async {
  final error = await s.startDmByPhone(phone);
  if (error != null) s.showToast(error);
}

class _MiniRound extends StatelessWidget {
  const _MiniRound({required this.icon, required this.bg, required this.fg, required this.onTap});

  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.9,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 15, color: fg),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty(this.text, {this.icon = Lu.inbox});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: whiteCard(24),
      child: Column(
        children: [
          Icon(icon, size: 28, color: C.stone300),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center, style: ts(Fs.sm, c: C.stone500)),
        ],
      ),
    );
  }
}

/// Sayılı filtre hapları.
class _Filters extends StatelessWidget {
  const _Filters({required this.items, required this.current, required this.onSelect});

  final List<(String, int?)> items;
  final String current;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 8),
            FilterPill(
              label: items[i].$2 == null ? items[i].$1 : '${items[i].$1} ${items[i].$2}',
              active: current == items[i].$1,
              onTap: () => onSelect(items[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}

(String, Color, Color) _reportBadge(EmergencyReport r) {
  if (!r.urgent) return ('Güvende', C.emerald50, C.emerald700);
  return switch (r.status) {
    0 => ('Açık', C.rose50, C.rose600),
    1 => ('Yönlendirildi', C.amber50, C.amber700),
    _ => ('Çözüldü', C.stone100, C.stone600),
  };
}

// ============================================================================
// ÖZET
// ============================================================================

class _OverviewPage extends StatelessWidget {
  const _OverviewPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final demand = s.supplyDemand;
    final skillCounts = <String, int>{};
    for (final v in s.volunteers) {
      for (final sk in v.skills) {
        skillCounts[sk] = (skillCounts[sk] ?? 0) + 1;
      }
    }

    return _AdminPage(
      title: 'Özet',
      children: [
        // Durum kartı
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: C.stone900,
            borderRadius: BorderRadius.circular(26),
            boxShadow: Sh.hero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PulseDot(color: C.emerald500),
                  const SizedBox(width: 8),
                  Text('Canlı • ${HzState.nowClock()} itibarıyla', style: ts(Fs.xs, w: w6, c: C.stone300)),
                ],
              ),
              const SizedBox(height: 10),
              Text('Merhaba ${s.firstName}', style: ts(Fs.xl, w: w7, c: C.white)),
              const SizedBox(height: 4),
              Text(
                s.openUrgentCount == 0
                    ? 'Şu an yanıt bekleyen acil bildirim yok.'
                    : '${s.openUrgentCount} acil bildirim yanıt bekliyor.',
                style: ts(Fs.sm, c: s.openUrgentCount == 0 ? C.emerald200 : C.rose400),
              ),
              if (s.openUrgentCount > 0) ...[
                const SizedBox(height: 14),
                _Act('Bildirimlere git',
                    icon: Lu.siren,
                    bg: C.rose600,
                    onTap: () => nav.go('reports', reportFilter: 'Açık')),
              ],
            ],
          ),
        ),

        // Sayılar
        TwoColGrid(children: [
          _Kpi(Lu.siren, 'Açık acil bildirim', s.openUrgentCount, C.rose50, C.rose600,
              () => nav.go('reports', reportFilter: 'Açık')),
          _Kpi(Lu.truck, 'Yönlendirildi', s.onTheWayCount, C.amber50, C.amber600,
              () => nav.go('reports', reportFilter: 'Yolda')),
          _Kpi(Lu.checkCircle2, 'Güvende bildiren', s.safeCount, C.emerald50, C.emerald600,
              () => nav.go('reports', reportFilter: 'Güvende')),
          _Kpi(Lu.package, 'Açık ihtiyaç talebi', s.openRequests, C.sky50, C.sky600, () => nav.go('requests')),
          _Kpi(Lu.userCheck, 'Gönüllü başvurusu', s.pendingApplications, C.violet50, C.violet600,
              () => nav.go('volunteers')),
          _Kpi(Lu.alertTriangle, 'Yeni tehlike', s.newHazards, C.orange50, C.orange600, () => nav.go('map')),
        ]),

        // Malzeme ihtiyacı
        Container(
          padding: const EdgeInsets.all(18),
          decoration: whiteCard(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Lu.package, size: 16, color: C.emerald600),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Malzeme ihtiyacı', style: ts(Fs.sm, w: w7))),
                  Text('açık talepler', style: ts(Fs.x11, c: C.stone400)),
                ],
              ),
              const SizedBox(height: 14),
              if (demand.isEmpty)
                Text('Açık talep yok.', style: ts(Fs.xs, c: C.stone500))
              else
                VStack(gap: 10, children: [
                  for (final e in demand.take(6))
                    Row(
                      children: [
                        SizedBox(width: 96, child: Text(e.key, style: ts(Fs.xs, w: w6, c: C.stone700))),
                        Expanded(
                          child: ThinBar(
                            value: e.value / demand.first.value,
                            track: C.stone100,
                            fill: C.emerald500,
                            height: 8,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 32,
                          child: Text('${e.value}', textAlign: TextAlign.end, style: ts(Fs.xs, w: w7)),
                        ),
                      ],
                    ),
                ]),
            ],
          ),
        ),

        // Gönüllü gücü
        Container(
          padding: const EdgeInsets.all(18),
          decoration: whiteCard(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Icon(Lu.users, size: 16, color: C.amber600),
                  const SizedBox(width: 8),
                  Expanded(child: Text('Gönüllü gücü', style: ts(Fs.sm, w: w7))),
                  Text('${s.volunteers.length} onaylı', style: ts(Fs.x11, w: w6, c: C.stone500)),
                ],
              ),
              const SizedBox(height: 12),
              if (skillCounts.isEmpty)
                Text('Henüz onaylı gönüllü yok.', style: ts(Fs.xs, c: C.stone500))
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final e in skillCounts.entries)
                      Pill(
                        color: C.amber50,
                        child: Text('${e.key} • ${e.value}', style: ts(Fs.x11, w: w7, c: C.amber700)),
                      ),
                  ],
                ),
            ],
          ),
        ),

        // Son hareketler
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Son hareketler'),
            _ActivityFeed(),
          ],
        ),
      ],
    );
  }
}

class _Kpi extends StatelessWidget {
  const _Kpi(this.icon, this.label, this.value, this.bg, this.fg, this.onTap);

  final IconData icon;
  final String label;
  final int value;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverGroup(
      child: Pressable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: whiteCard(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, size: 18, color: fg),
                  ),
                  const Spacer(),
                  const Icon(Lu.chevronRight, size: 14, color: C.stone300),
                ],
              ),
              const SizedBox(height: 12),
              Text('$value', style: ts(26, w: w7, c: value > 0 ? fg : C.stone400, h: 1.1)),
              const SizedBox(height: 2),
              Text(label, style: ts(Fs.x11, w: w6, c: C.stone500)),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityFeed extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final items = <(DateTime, IconData, Color, Color, String, String, VoidCallback)>[
      for (final r in s.reports.take(20))
        (
          r.at,
          r.icon,
          r.urgent ? C.rose50 : C.emerald50,
          r.urgent ? C.rose600 : C.emerald600,
          r.urgent ? '${r.person}: ${r.title}' : '${r.person} güvende',
          hzAgo(r.at),
          () => nav.set(() => nav.openReportId = r.id),
        ),
      for (final q in s.adminRequests.take(10))
        (
          q.at,
          Lu.package,
          C.sky50,
          C.sky600,
          '${q.person.isEmpty ? 'Vatandaş' : q.person}: ${q.items}',
          hzAgo(q.at),
          () => nav.go('requests'),
        ),
      for (final a in s.applications.take(10))
        (
          a.createdAt,
          Lu.userCheck,
          C.violet50,
          C.violet600,
          '${a.name} gönüllü başvurusu',
          hzAgo(a.createdAt),
          () => nav.go('volunteers'),
        ),
    ]..sort((a, b) => b.$1.compareTo(a.$1));

    if (items.isEmpty) return const _Empty('Henüz hareket yok. Vatandaşlar bildirim gönderdikçe burada görünür.');
    return DividedCard(children: [
      for (final it in items.take(8))
        Pressable(
          onTap: it.$7,
          pressScale: null,
          hoverColor: op(C.stone50, 70),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: it.$3, borderRadius: BorderRadius.circular(12)),
                  child: Icon(it.$2, size: 16, color: it.$4),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(it.$5, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, w: w6)),
                ),
                const SizedBox(width: 8),
                Text(it.$6, style: ts(Fs.x11, c: C.stone400)),
              ],
            ),
          ),
        ),
    ]);
  }
}

// ============================================================================
// BİLDİRİMLER
// ============================================================================

class _ReportsPage extends StatelessWidget {
  const _ReportsPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final all = s.reports;
    List<EmergencyReport> pick(String f) => switch (f) {
          'Açık' => all.where((r) => r.urgent && r.status == 0).toList(),
          'Yolda' => all.where((r) => r.urgent && r.status == 1).toList(),
          'Güvende' => all.where((r) => !r.urgent).toList(),
          'Çözüldü' => all.where((r) => r.urgent && r.status == 2).toList(),
          _ => all,
        };
    final shown = pick(nav.reportFilter);

    return _AdminPage(
      title: 'Acil Bildirimler',
      subtitle: 'Vatandaşlardan gelen çağrılar, canlı',
      children: [
        _Filters(
          items: [
            for (final f in const ['Açık', 'Yolda', 'Güvende', 'Çözüldü', 'Tümü']) (f, pick(f).length),
          ],
          current: nav.reportFilter,
          onSelect: (f) => nav.set(() => nav.reportFilter = f),
        ),
        if (shown.isEmpty) _Empty('Bu filtrede bildirim yok.', icon: Lu.checkCircle2),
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
    final nav = _Nav.of(context);
    final r = report;
    final (label, bg, fg) = _reportBadge(r);
    final safe = !r.urgent;

    return Pressable(
      onTap: () => nav.set(() => nav.openReportId = r.id),
      pressScale: 0.99,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: C.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: Sh.card,
          border: r.urgent && r.status == 0 ? Border.all(color: op(C.rose400, 40), width: 1.5) : null,
        ),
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
                        Text(hzAgo(r.at), style: ts(Fs.x11, c: C.stone400)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text('${r.person} • ${r.detail}', style: ts(Fs.xs, c: C.stone500)),
                  ],
                ),
              ),
            ],
          ),
          if (r.note.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(color: C.amber50, borderRadius: BorderRadius.circular(12)),
              child: Text('“${r.note}”', style: ts(Fs.xs, w: w5, c: C.amber950)),
            ),
          Row(
            children: [
              Pill(color: bg, child: Text(label, style: ts(Fs.x11, w: w7, c: fg))),
              if (r.assignedName.isNotEmpty) ...[
                const SizedBox(width: 6),
                Flexible(
                  child: Text('→ ${r.assignedName}',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.x11, w: w6, c: C.stone600)),
                ),
              ],
              const Spacer(),
              _ContactButtons(phone: r.phone),
            ],
          ),
        ]),
      ),
    );
  }
}

/// Bildirim ayrıntısı: kişi, konum, not, durum ve gönüllü atama.
class _ReportSheet extends StatelessWidget {
  const _ReportSheet({required this.report});

  final EmergencyReport report;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final r = report;
    final (label, bg, fg) = _reportBadge(r);
    void close() => nav.set(() => nav.openReportId = null);

    final skill = r.kind == 'help' ? r.sub.split('•').last.trim() : '';
    final candidates = s.volunteers.toList()
      ..sort((a, b) {
        int score(VolunteerProfile v) => v.skills.any((x) => x.toLowerCase() == skill.toLowerCase()) ? 0 : 1;
        return score(a).compareTo(score(b));
      });

    return Positioned.fill(
      child: HzFadeIn(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: ColoredBox(color: op(C.stone950, 40)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: C.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: Sh.x2l,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                  child: VStack(gap: 16, children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Pill(color: bg, child: Text(label, style: ts(Fs.x11, w: w7, c: fg))),
                                  const SizedBox(width: 8),
                                  Text('${r.time} • ${hzAgo(r.at)}', style: ts(Fs.x11, c: C.stone400)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(r.title, style: ts(Fs.lg, w: w7)),
                              Text(r.sub, style: ts(Fs.xs, c: C.stone500)),
                            ],
                          ),
                        ),
                        Pressable(
                          onTap: close,
                          pressScale: null,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                            child: const Icon(Lu.x, size: 16, color: C.stone600),
                          ),
                        ),
                      ],
                    ),

                    // Kişi
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
                      child: Row(
                        children: [
                          InitialsAvatar(HzState.initialsOf(r.person), size: 44, radius: 14),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(r.person.isEmpty ? 'Vatandaş' : r.person, style: ts(Fs.sm, w: w7)),
                                Text(r.phone.isEmpty ? 'Telefon yok' : formatPhone(r.phone),
                                    style: ts(Fs.xs, c: C.stone500)),
                              ],
                            ),
                          ),
                          _ContactButtons(phone: r.phone),
                        ],
                      ),
                    ),

                    TwoColGrid(children: [
                      _InfoBox(Lu.heart, 'Tıbbi', r.detail),
                      _InfoBox(Lu.mapPin, 'Konum', r.location.isEmpty ? 'Bilinmiyor' : r.location),
                    ]),
                    if (r.note.isNotEmpty) _InfoBox(Lu.fileText, 'Not', r.note),

                    // Durum çizelgesi
                    if (r.urgent)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: whiteCard(16, Sh.card12Light),
                        child: VStack(gap: 12, children: [
                          _Step('Bildirim alındı', r.time, true),
                          _Step(
                            r.assignedName.isEmpty ? 'Yönlendirme bekliyor' : 'Yönlendirildi: ${r.assignedName}',
                            r.assignedPhone.isEmpty ? '' : formatPhone(r.assignedPhone),
                            r.status >= 1,
                          ),
                          _Step('Çözüldü', '', r.status >= 2),
                        ]),
                      ),

                    // Eylemler
                    if (r.urgent && r.status == 0) ...[
                      BigButton(
                        label: 'AFAD ekibini yönlendir',
                        icon: Lu.truck,
                        onTap: () => s.assignReport(r),
                        color: C.stone900,
                        vertical: 14,
                      ),
                      SectionLabel(skill.isEmpty ? 'Ya da gönüllü ata' : 'Ya da gönüllü ata ($skill önce)', bottom: 0),
                      if (candidates.isEmpty)
                        Text('Onaylı gönüllü yok.', style: ts(Fs.xs, c: C.stone500))
                      else
                        DividedCard(children: [
                          for (final v in candidates.take(6))
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                              child: Row(
                                children: [
                                  InitialsAvatar(HzState.initialsOf(v.name), size: 36, radius: 12,
                                      bg: C.emerald50, fg: C.emerald700),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(v.name, style: ts(Fs.xs, w: w7)),
                                        Text(v.skills.join(' • '),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: ts(Fs.x11, c: C.stone500)),
                                      ],
                                    ),
                                  ),
                                  _Act('Ata', icon: Lu.userCheck, bg: C.emerald600, onTap: () => s.assignReport(r, volunteer: v)),
                                ],
                              ),
                            ),
                        ]),
                    ],
                    if (r.urgent && r.status == 1)
                      Row(
                        children: [
                          Expanded(
                            child: BigButton(
                              label: 'Çözüldü olarak kapat',
                              icon: Lu.check,
                              onTap: () => s.setReportStatus(r, 2, 'Bildirim çözüldü olarak kapatıldı.'),
                              color: C.emerald600,
                              vertical: 14,
                            ),
                          ),
                          const SizedBox(width: 10),
                          _Act('Geri al',
                              bg: C.stone100,
                              fg: C.stone600,
                              onTap: () => s.setReportStatus(r, 0, 'Bildirim yeniden açıldı.')),
                        ],
                      ),
                    if (r.urgent && r.status == 2)
                      BigButton(
                        label: 'Yeniden aç',
                        onTap: () => s.setReportStatus(r, 0, 'Bildirim yeniden açıldı.'),
                        color: C.stone100,
                        textColor: C.stone700,
                        vertical: 14,
                      ),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 12, color: C.stone400),
              const SizedBox(width: 4),
              Text(label, style: ts(Fs.x11, c: C.stone400)),
            ],
          ),
          const SizedBox(height: 4),
          Text(value, style: ts(Fs.xs, w: w6, c: C.stone800)),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.title, this.sub, this.done);

  final String title;
  final String sub;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? C.emerald500 : C.white,
            border: done ? null : Border.all(color: C.stone200, width: 2),
          ),
          child: done ? const Icon(Lu.check, size: 12, color: C.white) : null,
        ),
        const SizedBox(width: 12),
        Expanded(child: Text(title, style: ts(Fs.xs, w: w6, c: done ? C.stone800 : C.stone400))),
        if (sub.isNotEmpty) Text(sub, style: ts(Fs.x11, c: C.stone400)),
      ],
    );
  }
}

// ============================================================================
// İHTİYAÇ TALEPLERİ
// ============================================================================

class _RequestsPage extends StatelessWidget {
  const _RequestsPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final reqs = s.adminRequests;
    List<SupplyRequest> pick(String f) => switch (f) {
          'Açık' => reqs.where((r) => r.statusIndex < 3).toList(),
          'Teslim' => reqs.where((r) => r.statusIndex == 3).toList(),
          _ => reqs,
        };
    final shown = pick(nav.requestFilter);

    return _AdminPage(
      title: 'İhtiyaç Talepleri',
      subtitle: 'Millet Bahçesi Toplanma Alanı lojistiği',
      children: [
        _Filters(
          items: [for (final f in const ['Açık', 'Teslim', 'Tümü']) (f, pick(f).length)],
          current: nav.requestFilter,
          onSelect: (f) => nav.set(() => nav.requestFilter = f),
        ),
        if (shown.isEmpty) const _Empty('Bu filtrede talep yok.', icon: Lu.package),
        for (final req in shown) _RequestCard(req: req),
      ],
    );
  }
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.req});

  final SupplyRequest req;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final next = req.statusIndex + 1;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(24),
      child: VStack(gap: 12, children: [
        Row(
          children: [
            Pill(
              color: req.statusIndex == 3 ? C.emerald50 : C.sky50,
              child: Text(requestStages[req.statusIndex],
                  style: ts(Fs.xs, w: w7, c: req.statusIndex == 3 ? C.emerald700 : C.sky600)),
            ),
            const SizedBox(width: 8),
            Text('${req.id} • ${hzAgo(req.at)}', style: ts(Fs.xs, c: C.stone400)),
            const Spacer(),
            _ContactButtons(phone: req.phone),
          ],
        ),
        Row(
          children: [
            InitialsAvatar(HzState.initialsOf(req.person), size: 32, radius: 10, bg: C.stone100, fg: C.stone700),
            const SizedBox(width: 10),
            Expanded(
              child: Text(req.person.isEmpty ? 'Vatandaş' : req.person, style: ts(Fs.sm, w: w7)),
            ),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (req.counts.isEmpty)
              Text(req.items, style: ts(Fs.xs, c: C.stone700))
            else
              for (final e in req.counts.entries)
                Pill(
                  color: C.stone100,
                  child: Text('${e.key} × ${e.value}', style: ts(Fs.x11, w: w7, c: C.stone700)),
                ),
          ],
        ),
        Row(
          children: [
            for (var i = 0; i < requestStages.length; i++) ...[
              if (i > 0) const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= req.statusIndex ? C.emerald500 : C.stone100,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(requestStages[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(Fs.x10, w: w6, c: i <= req.statusIndex ? C.emerald700 : C.stone400)),
                  ],
                ),
              ),
            ],
          ],
        ),
        if (req.statusIndex < 3)
          Row(
            children: [
              Expanded(
                child: _Act(
                  '${requestStages[next]} olarak işaretle',
                  icon: next == 3 ? Lu.check : Lu.truck,
                  bg: next == 3 ? C.emerald600 : C.stone900,
                  onTap: () => s.setRequestStatus(req, next),
                ),
              ),
              if (req.statusIndex > 0) ...[
                const SizedBox(width: 8),
                _Act('Geri al', bg: C.stone100, fg: C.stone600, onTap: () => s.setRequestStatus(req, req.statusIndex - 1)),
              ],
            ],
          ),
      ]),
    );
  }
}

// ============================================================================
// GÖNÜLLÜLER
// ============================================================================

class _VolunteersPage extends StatelessWidget {
  const _VolunteersPage();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    List<VolunteerApplication> pick(String f) => switch (f) {
          'Bekleyen' => s.applications.where((a) => a.status == 0).toList(),
          'Onaylı' => s.applications.where((a) => a.status == 1).toList(),
          _ => s.applications.where((a) => a.status == 2).toList(),
        };
    final shown = pick(nav.volunteerFilter);

    return _AdminPage(
      title: 'Gönüllüler',
      subtitle: 'Onaylananlar vatandaşlara görünür ve atanabilir',
      children: [
        _Filters(
          items: [for (final f in const ['Bekleyen', 'Onaylı', 'Reddedilen']) (f, pick(f).length)],
          current: nav.volunteerFilter,
          onSelect: (f) => nav.set(() => nav.volunteerFilter = f),
        ),
        if (shown.isEmpty) const _Empty('Bu listede kimse yok.', icon: Lu.users),
        for (final a in shown) _ApplicationCard(app: a),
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
    final (Color bg, Color fg) = switch (a.status) {
      0 => (C.amber50, C.amber700),
      1 => (C.emerald50, C.emerald700),
      _ => (C.stone100, C.stone600),
    };
    final hasDoc = a.docType.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: whiteCard(24),
      child: VStack(gap: 12, children: [
        Row(
          children: [
            InitialsAvatar(HzState.initialsOf(a.name), size: 44, radius: 16, bg: C.emerald50, fg: C.emerald700),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(a.name, style: ts(Fs.sm, w: w7)),
                  Text(a.phone.isEmpty ? a.role : formatPhone(a.phone), style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            _ContactButtons(phone: a.phone),
          ],
        ),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            Pill(color: bg, child: Text(applicationStatuses[a.status], style: ts(Fs.x11, w: w7, c: fg))),
            for (final sk in a.skills)
              Pill(color: C.stone100, child: Text(sk, style: ts(Fs.x11, w: w6, c: C.stone700))),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: hasDoc ? C.stone50 : C.amber50,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(hasDoc ? Lu.fileText : Lu.alertTriangle, size: 14, color: hasDoc ? C.stone600 : C.amber600),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  hasDoc
                      ? '${a.docType} belgesi${a.docNumber.isEmpty ? '' : ' • No: ${a.docNumber}'}'
                      : 'Eğitim belgesi bilgisi yok',
                  style: ts(Fs.xs, c: hasDoc ? C.stone600 : C.amber700),
                ),
              ),
              Text(hzAgo(a.createdAt), style: ts(Fs.x11, c: C.stone400)),
            ],
          ),
        ),
        Row(
          children: switch (a.status) {
            0 => [
                Expanded(child: _Act('Onayla', icon: Lu.userCheck, bg: C.emerald600, onTap: () => s.setApplicationStatus(a, 1))),
                const SizedBox(width: 8),
                Expanded(
                  child: _Act('Reddet',
                      icon: Lu.circleX, bg: C.stone100, fg: C.stone600, onTap: () => s.setApplicationStatus(a, 2)),
                ),
              ],
            1 => [
                Expanded(
                  child: _Act('Görevden al',
                      icon: Lu.circleX, bg: C.stone100, fg: C.stone600, onTap: () => s.setApplicationStatus(a, 2)),
                ),
              ],
            _ => [
                Expanded(
                  child: _Act('Yeniden değerlendir',
                      icon: Lu.clock, bg: C.stone100, fg: C.stone600, onTap: () => s.setApplicationStatus(a, 0)),
                ),
              ],
          },
        ),
      ]),
    );
  }
}

// ============================================================================
// DUYURU VE TEHLİKELER
// ============================================================================

class _AnnouncePage extends StatefulWidget {
  const _AnnouncePage();

  @override
  State<_AnnouncePage> createState() => _AnnouncePageState();
}

class _AnnouncePageState extends State<_AnnouncePage> {
  final _draft = TextEditingController();
  String _level = 'Bilgi';
  bool _sending = false;

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    setState(() => _sending = true);
    final ok = await hzOf(context).sendAnnouncement(_draft.text, level: _level);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (ok) _draft.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final nav = _Nav.of(context);
    final open = s.map.incidents.where((i) => i.status < 2 && !i.type.isOpenRoad && i.type.key != 'enkaz').toList();
    final closed = s.map.incidents.where((i) => i.status == 2).toList();

    return _AdminPage(
      title: 'Duyuru ve Tehlikeler',
      subtitle: 'Sakarya / Adapazarı kanalı',
      children: [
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
                      Text('Tüm kullanıcıların Mesajlar sekmesine düşer', style: ts(Fs.xs, c: C.stone500)),
                    ],
                  ),
                ),
              ],
            ),
            Row(
              children: [
                for (final l in announcementLevels) ...[
                  if (l != announcementLevels.first) const SizedBox(width: 8),
                  FilterPill(label: l, active: _level == l, onTap: () => setState(() => _level = l)),
                ],
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
              child: HzField(
                controller: _draft,
                hint: 'Örneğin: "Kent Park\'ta sıcak yemek dağıtımı 21:00\'de başlıyor."',
                minLines: 3,
                maxLines: 6,
              ),
            ),
            BigButton(
              label: _sending ? 'Gönderiliyor...' : 'Duyuruyu gönder',
              icon: Lu.send,
              onTap: _sending ? null : _send,
              color: _level == 'Acil' ? C.rose600 : C.stone900,
              radius: 12,
              vertical: 12,
            ),
          ]),
        ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel('Yayındaki duyurular (${s.announcements.length})'),
            if (s.announcements.isEmpty)
              const _Empty('Henüz duyuru yok.', icon: Lu.megaphone)
            else
              DividedCard(children: [
                for (final a in s.announcements.take(10))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Pill(
                                    color: a.level == 'Acil' ? C.rose50 : (a.level == 'Uyarı' ? C.amber50 : C.sky50),
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    child: Text(a.level,
                                        style: ts(Fs.x10,
                                            w: w7,
                                            c: a.level == 'Acil'
                                                ? C.rose600
                                                : (a.level == 'Uyarı' ? C.amber700 : C.sky600))),
                                  ),
                                  const SizedBox(width: 8),
                                  Text('${a.time} • ${hzAgo(a.at)}', style: ts(Fs.x11, c: C.stone400)),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(a.text, style: ts(Fs.xs, c: C.stone700, h: 1.625)),
                            ],
                          ),
                        ),
                        _MiniRound(icon: Lu.x, bg: C.stone100, fg: C.stone500, onTap: () => s.deleteAnnouncement(a)),
                      ],
                    ),
                  ),
              ]),
          ],
        ),

        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionLabel('Olay bildirimleri (${open.length} açık)'),
            if (open.isEmpty)
              const _Empty('Açık olay bildirimi yok.', icon: Lu.alertTriangle)
            else
              DividedCard(children: [
                for (final i in open.take(30))
                  _HazardRow(
                    incident: i,
                    onShowMap: () {
                      s.map.setMode('browse');
                      if (i.point != null) {
                        s.map.select('incident', i.id);
                        s.map.fitTo([i.point!]);
                      }
                      nav.go('map');
                    },
                  ),
              ]),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text('${closed.length} çözülmüş bildirim', style: ts(Fs.xs, c: C.stone400)),
                ),
                SmallBtn(
                  label: 'Durum özetini yayınla',
                  icon: Lu.megaphone,
                  onTap: () {
                    s.map.setMode('summary');
                    nav.go('map');
                  },
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _HazardRow extends StatelessWidget {
  const _HazardRow({required this.incident, required this.onShowMap});

  final Incident incident;
  final VoidCallback onShowMap;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final i = incident;
    final verified = i.status == 1;
    final cleared = s.map.isCleared(i);

    return Padding(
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
                decoration: BoxDecoration(color: i.type.bg, borderRadius: BorderRadius.circular(16)),
                child: Icon(i.type.icon, size: 20, color: i.type.color),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(i.type.label, style: ts(Fs.sm, w: w7))),
                        const SizedBox(width: 8),
                        Text(hzAgo(i.at), style: ts(Fs.x11, c: C.stone400)),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(i.place, style: ts(Fs.xs, c: C.stone500)),
                    if (i.note.isNotEmpty) Text(i.note, style: ts(Fs.xs, c: C.stone600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        Pill(
                          color: verified ? C.amber50 : C.rose50,
                          child: Text(incidentStatuses[i.status.clamp(0, 2)],
                              style: ts(Fs.x11, w: w7, c: verified ? C.amber700 : C.rose600)),
                        ),
                        if (i.confirmedBy.isNotEmpty)
                          Pill(
                            color: C.stone100,
                            child: Text('${i.confirmedBy.length} onay', style: ts(Fs.x11, w: w7, c: C.stone600)),
                          ),
                        if (cleared)
                          Pill(
                            color: C.emerald50,
                            child: Text('Yol açıldı', style: ts(Fs.x11, w: w7, c: C.emerald700)),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (!verified) ...[
                Expanded(child: _Act('Doğrula', icon: Lu.check, onTap: () => s.map.setIncidentStatus(i, 1))),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: _Act('Çözüldü',
                    icon: Lu.circleX, bg: C.stone100, fg: C.stone600, onTap: () => s.map.setIncidentStatus(i, 2)),
              ),
              if (i.point != null) ...[
                const SizedBox(width: 8),
                Expanded(child: _Act('Haritada', icon: Lu.map, bg: C.sky50, fg: C.sky600, onTap: onShowMap)),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// EŞLEŞTİRME PANOSU
// ============================================================================

class _MatchPage extends StatelessWidget {
  const _MatchPage();

  @override
  Widget build(BuildContext context) {
    final nav = _Nav.of(context);
    return _AdminPage(
      title: 'Eşleştirme Panosu',
      children: [MatchBoard(onOpenMap: () => nav.go('map'))],
    );
  }
}

// ============================================================================
// YIKILAN BİNA BİLDİRİMLERİ
// ============================================================================

class _CollapsePage extends StatelessWidget {
  const _CollapsePage();

  @override
  Widget build(BuildContext context) {
    final nav = _Nav.of(context);
    return _AdminPage(
      title: 'Yıkılan Bina Bildirimleri',
      children: [CollapseBoard(onOpenMap: () => nav.go('map'))],
    );
  }
}

// ============================================================================
// MESAJLAR (yetkili)
// ============================================================================

class _MessagesSheet extends StatelessWidget {
  const _MessagesSheet();

  @override
  Widget build(BuildContext context) {
    final nav = _Nav.of(context);
    void close() => nav.set(() => nav.messagesOpen = false);
    return Positioned.fill(
      child: HzFadeIn(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: close,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: ColoredBox(color: op(C.stone950, 40)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: C.frameBg,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: Sh.x2l,
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                  child: VStack(gap: 16, children: [
                    Row(
                      children: [
                        Expanded(child: Text('Mesajlar', style: ts(Fs.lg, w: w7))),
                        const NewMessageButton(),
                        const SizedBox(width: 8),
                        Pressable(
                          onTap: close,
                          pressScale: null,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                            child: const Icon(Lu.x, size: 16, color: C.stone600),
                          ),
                        ),
                      ],
                    ),
                    Text('Bildirim gönderenlerle ve gönüllülerle telefon numarası üzerinden yazış.',
                        style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                    const ConversationList(showAfad: false),
                  ]),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// ALT MENÜ
// ============================================================================

class _AdminNav extends StatelessWidget {
  const _AdminNav({required this.current, required this.onSelect, required this.badges});

  final String current;
  final ValueChanged<String> onSelect;
  final Map<String, int> badges;

  static const _items = [
    ('overview', 'Özet', Lu.activity, C.stone900),
    ('reports', 'Bildirim', Lu.siren, C.rose600),
    ('requests', 'Talep', Lu.package, C.sky600),
    ('match', 'Eşleştir', Lu.userCheck, C.teal600),
    ('map', 'Harita', Lu.map, C.indigo600),
    ('collapse', 'Yıkım', Lu.building2, C.rose700),
    ('volunteers', 'Gönüllü', Lu.users, C.emerald600),
    ('announce', 'Duyuru', Lu.megaphone, C.amber600),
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
                                    Positioned(top: -8, right: -12, child: _Badge(badges[it.$1]!)),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                it.$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
