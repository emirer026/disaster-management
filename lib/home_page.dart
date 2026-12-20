import 'package:flutter/material.dart';

import 'app_header.dart';
import 'app_state.dart';
import 'bag.dart';
import 'models.dart';
import 'report_widgets.dart';
import 'modules.dart';
import 'screens/messages_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/quake_bag_screen.dart';
import 'screens/status_screen.dart';
import 'screens/volunteer_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Her bölümün rengi.
Color phaseColor(Phase phase) => switch (phase) {
      Phase.before => AppColors.before,
      Phase.during => AppColors.during,
      Phase.after => AppColors.after,
    };

// Zemin ve yüzeyler her bölümde aynı: renk yalnızca bölüm seçicide,
// kart şeridinde ve piktogramlarda anlam taşır.
Color _cardColor(Phase _) => AppColors.surface;
Color _cardBorder(Phase _) => AppColors.hairline;


String _phaseHint(Phase phase) => switch (phase) {
      Phase.before => 'Afet gelmeden hazırlıklı ol',
      Phase.during => 'Sakin ol, önce kendini güvene al',
      Phase.after => 'Toparlanma, yardım ve destek',
    };

/// Tamamlanma durumu takip edilen uygulamalar. Takip edilmiyorsa null.
bool? _isDone(String id, AppState s) => switch (id) {
      'profile' => s.family.isNotEmpty || s.pets.isNotEmpty || s.medicines.isNotEmpty,
      'simulation' => s.completedPrep.contains('simulation'),
      'quake_bag' => bagProgress(s).complete,
      _ => null,
    };

/// Kartın altında görünen kısa bilgi.
String? _moduleNote(String id, AppState s) => switch (id) {
      'profile' => s.family.isEmpty ? null : '${s.family.length} aile üyesi',
      'quake_bag' => _bagNote(s),
      'needs' => s.needs.isEmpty ? null : '${s.needs.length} aktif talep',
      'hazards' => s.hazards.isEmpty ? null : '${s.hazards.length} aktif işaret',
      'flood_report' => s.floodReports.isEmpty ? null : '${s.floodReports.length} bildirim',
      _ => null,
    };

String? _bagNote(AppState s) {
  final p = bagProgress(s);
  if (p.expired > 0) return '${p.expired} ürünün tarihi geçti';
  if (p.expiringSoon > 0) return '${p.expiringSoon} ürünün tarihi yaklaşıyor';
  return null;
}

void _open(BuildContext context, WidgetBuilder builder) {
  Navigator.of(context).push(MaterialPageRoute(builder: builder));
}

/// Ana ekran: üstte afet türü, ortada seçili bölümün uygulamaları,
/// altta Önce / Anında / Sonra / Mesajlar / Profil menüsü.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  /// 0-2: Önce, Anında, Sonra. 3: Mesajlar. 4: Profil.
  late int _tab = appState.phase.index;

  @override
  void initState() {
    super.initState();
    // Gerçek konumu al ve çevredeki yerleri yükle.
    // Çizim bittikten sonra başlat (çizim sırasında durum değişmesin).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (appState.places.isEmpty && !appState.placesLoading && !appState.locating) {
        appState.refreshLocation();
      }
    });
  }

  void _select(int tab) {
    if (tab < Phase.values.length) appState.setPhase(Phase.values[tab]);
    setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final phaseTab = _tab < Phase.values.length;
    final Widget body;
    if (_tab == 3) {
      body = const MessagesScreen();
    } else if (_tab == 4) {
      body = const ProfileScreen();
    } else {
      final phase = Phase.values[_tab];
      body = SafeArea(
        bottom: false,
        child: Column(
          children: [
            const AppHeader(),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.lg, 0),
              child: _DisasterSelector(current: state.disaster, onSelect: state.setDisaster),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xs),
              child: _Greeting(onProfile: () => _select(4)),
            ),
            if (state.syncError != null) _SyncBanner(message: state.syncError!),
            Expanded(child: _PhasePage(key: ValueKey(phase), phase: phase)),
          ],
        ),
      );
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      body: body,
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (phaseTab) const _EmergencyButton(),
          _BottomNav(
            current: _tab,
            unread: unreadMessageCount(state),
            onSelect: _select,
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alt menü
// ---------------------------------------------------------------------------

class _NavItem {
  const _NavItem(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;
}

const List<_NavItem> _navItems = [
  _NavItem('Önce', Icons.shield_outlined, AppColors.before),
  _NavItem('Anında', Icons.monitor_heart_outlined, AppColors.during),
  _NavItem('Sonra', Icons.medical_services_outlined, AppColors.after),
  _NavItem('Mesajlar', Icons.chat_bubble_outline, AppColors.primary),
  _NavItem('Profil', Icons.person_outline, AppColors.primary),
];

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.current, required this.unread, required this.onSelect});

  final int current;
  final int unread;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.hairline)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: [
              for (var i = 0; i < _navItems.length; i++)
                Expanded(child: _navButton(_navItems[i], i)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navButton(_NavItem item, int index) {
    final selected = index == current;
    final color = selected ? item.color : AppColors.muted;
    Widget icon = Icon(item.icon, color: color, size: 24);
    if (index == 3 && unread > 0) {
      icon = Badge(
        backgroundColor: AppColors.emergency,
        label: Text('$unread'),
        child: icon,
      );
    }
    return Semantics(
      button: true,
      selected: selected,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onSelect(index),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 3,
              margin: const EdgeInsets.symmetric(horizontal: AppSpace.lg),
              decoration: BoxDecoration(
                color: selected ? item.color : Colors.transparent,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(2)),
              ),
            ),
            const Spacer(),
            icon,
            const SizedBox(height: AppSpace.xs),
            Text(
              item.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: color,
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Üst kısım
// ---------------------------------------------------------------------------

/// Deprem / Sel / Yangın seçici.
class _DisasterSelector extends StatelessWidget {
  const _DisasterSelector({required this.current, required this.onSelect});

  final Disaster current;
  final ValueChanged<Disaster> onSelect;

  @override
  Widget build(BuildContext context) {
    final phase = appState.phase;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _cardColor(phase),
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: _cardBorder(phase)),
      ),
      child: Row(
        children: [
          for (final d in Disaster.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: d == current,
                child: Material(
                  color: d == current ? AppColors.surfaceHigh : Colors.transparent,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    side: BorderSide(
                      color: d == current ? AppColors.border : Colors.transparent,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.sm + 2),
                    onTap: () => onSelect(d),
                    child: SizedBox(
                      height: 40,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(d.icon,
                              size: 17, color: d == current ? AppColors.text : AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            d.label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: d == current ? FontWeight.w800 : FontWeight.w600,
                              color: d == current ? AppColors.text : AppColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Profil resmi, selamlama ve bildirim zili.
class _Greeting extends StatelessWidget {
  const _Greeting({required this.onProfile});

  final VoidCallback onProfile;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final name = state.user?['username'];
    final initial = (name == null || name.isEmpty) ? '?' : name.characters.first.toUpperCase();
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Profilim',
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onProfile,
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.soft(phaseColor(state.phase)),
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: Text(initial,
                  style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name == null ? 'Hoş geldin' : 'Merhaba $name',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              Text(
                _phaseHint(state.phase),
                style: const TextStyle(fontSize: 14, color: AppColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Veritabanına kaydedilemeyen bir şey olunca görünen uyarı.
class _SyncBanner extends StatelessWidget {
  const _SyncBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
        decoration: BoxDecoration(
          color: AppColors.warningSoft,
          borderRadius: BorderRadius.circular(AppRadius.sm + 2),
          border: Border.all(color: AppColors.warning.withAlpha(120)),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off, color: AppColors.warning, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(message,
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ),
            TextButton(onPressed: appState.loadFromServer, child: const Text('Yenile')),
            IconButton(
              tooltip: 'Kapat',
              onPressed: appState.clearSyncError,
              icon: const Icon(Icons.close, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bölüm sayfası
// ---------------------------------------------------------------------------

class _PhasePage extends StatelessWidget {
  const _PhasePage({super.key, required this.phase});

  final Phase phase;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final modules = appModules
        .where((m) => m.phases.contains(phase) && m.disasters.contains(state.disaster))
        // Gönüllü kartı Sonra bölümünün üstünde ayrıca gösteriliyor.
        .where((m) => m.id != 'volunteer')
        .toList();
    final tracked = modules.where((m) => _isDone(m.id, state) != null).toList();
    final alerts = expiryAlerts(state);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      children: [
        if (phase == Phase.during) ...[
          const DuringPanel(),
          if (modules.isNotEmpty) const SectionTitle('Bu afete özel'),
        ],
        if (phase == Phase.before && alerts.isNotEmpty) ...[
          _AlertCard(alerts: alerts),
          const SizedBox(height: 10),
        ],
        if (phase == Phase.before && tracked.isNotEmpty) ...[
          _ProgressCard(tasks: [
            for (final m in tracked) (title: m.title, done: _isDone(m.id, state) == true),
          ]),
          const SizedBox(height: 10),
        ],
        if (phase == Phase.after) ...[
          const _VolunteerCard(),
          const SizedBox(height: 10),
        ],
        for (final m in modules) ...[
          _ModuleTile(
            module: m,
            phase: phase,
            done: _isDone(m.id, state),
            note: _moduleNote(m.id, state),
          ),
          const SizedBox(height: 10),
        ],
        if (modules.isEmpty && phase != Phase.during)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text('Bu bölümde bu afet için henüz uygulama yok.',
                style: TextStyle(color: AppColors.muted)),
          ),
      ],
    );
  }
}


/// Bölüm rengine çalan, koyu kart.
class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.phase,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpace.md + 2),
  });

  final Phase phase;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SignCard(
      accent: phaseColor(phase),
      onTap: onTap,
      padding: padding,
      child: child,
    );
  }
}

/// Uygulama satırı: solda ikon, ortada başlık ve açıklama, sağda durum.
class _ModuleTile extends StatelessWidget {
  const _ModuleTile({
    required this.module,
    required this.phase,
    required this.done,
    required this.note,
  });

  final AppModule module;
  final Phase phase;

  /// true: tamamlandı, false: yapılacak, null: takip edilmiyor.
  final bool? done;
  final String? note;

  @override
  Widget build(BuildContext context) {
    final note = this.note;
    final color = phaseColor(phase);
    final bag = module.id == 'quake_bag' ? bagProgress(AppScope.of(context)) : null;
    return _PhaseCard(
      phase: phase,
      onTap: () => _open(context, module.builder),
      child: Row(
        children: [
          SignIcon(module.icon, color: AppColors.icon, size: 40),
          const SizedBox(width: AppSpace.md + 2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(module.title,
                    style: const TextStyle(fontSize: 17.5, fontWeight: FontWeight.w700, height: 1.15)),
                const SizedBox(height: 2),
                Text(module.subtitle,
                    style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.3)),
                if (bag != null && bag.total > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(2),
                          child: LinearProgressIndicator(
                            value: bag.ratio,
                            minHeight: 4,
                            color: color,
                            backgroundColor: AppColors.track,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text('${bag.packed}/${bag.total}',
                          style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                    ],
                  ),
                ],
                if (note != null) ...[
                  const SizedBox(height: 6),
                  Tag(note, color: AppColors.textSecondary, background: AppColors.track),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (done == true)
            const Icon(Icons.check_circle, color: AppColors.safe, size: 24)
          else
            const Icon(Icons.chevron_right, color: AppColors.faint),
        ],
      ),
    );
  }
}

/// Önce bölümündeki hazırlık durumu: her görev bir bölme.
/// Hangi görevin kaldığı adıyla görünür; sadece yüzde değil.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.tasks});

  final List<({String title, bool done})> tasks;

  @override
  Widget build(BuildContext context) {
    final done = tasks.where((t) => t.done).length;
    final total = tasks.length;
    final left = tasks.where((t) => !t.done).map((t) => t.title).toList();
    return _PhaseCard(
      phase: Phase.before,
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Expanded(
                child: Text('Hazırlık',
                    style: TextStyle(fontSize: 14, color: AppColors.muted, fontWeight: FontWeight.w600)),
              ),
              Text('$done',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w800, height: 1, color: AppColors.text)),
              Text(' / $total',
                  style: const TextStyle(fontSize: 18, color: AppColors.muted, height: 1.2)),
            ],
          ),
          const SizedBox(height: AppSpace.md),
          Row(
            children: [
              for (var i = 0; i < total; i++) ...[
                if (i > 0) const SizedBox(width: AppSpace.xs),
                Expanded(
                  child: Container(
                    height: 6,
                    decoration: BoxDecoration(
                      color: tasks[i].done ? AppColors.primary : AppColors.track,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppSpace.sm + 2),
          Text(
            left.isEmpty ? 'Hepsi tamam. Ayda bir çantanı kontrol et.' : 'Sırada: ${left.join(', ')}',
            style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Anında
// ---------------------------------------------------------------------------

// ---------------------------------------------------------------------------
// Sonra
// ---------------------------------------------------------------------------

/// Gönüllü müdahaleci durumu ve müsaitlik anahtarı.
class _VolunteerCard extends StatelessWidget {
  const _VolunteerCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final verified = state.volunteerCerts.values.where((c) => c == CertStatus.verified).length;
    if (!state.isVolunteer) {
      return _PhaseCard(
        phase: Phase.after,
        onTap: () => _open(context, (_) => const VolunteerScreen()),
        child: Row(
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.safe.withAlpha(40),
                borderRadius: BorderRadius.circular(AppRadius.sm + 2),
              ),
              child: const Icon(Icons.volunteer_activism, color: AppColors.safe, size: 26),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gönüllü müdahaleci ol',
                      style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                  SizedBox(height: 2),
                  Text('Eğitimliysen yakınındakilere yardım et',
                      style: TextStyle(fontSize: 13.5, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      );
    }
    final available = state.volunteerAvailable;
    return _PhaseCard(
      phase: Phase.after,
      onTap: () => _open(context, (_) => const VolunteerScreen()),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Gönüllü müdahaleciyim',
                    style: TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
              ),
              Switch(
                value: available,
                onChanged: state.setVolunteerAvailable,
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Tag(
                available ? 'Müsait · çağrılara açık' : 'Şu an müsait değil',
                color: available ? AppColors.safe : AppColors.muted,
                background: available ? AppColors.safeSoft : AppColors.track,
              ),
              if (verified > 0)
                Tag('$verified belge doğrulandı',
                    color: AppColors.warning, background: AppColors.warningSoft),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bildirimler
// ---------------------------------------------------------------------------

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alerts});

  final List<ExpiryAlert> alerts;

  @override
  Widget build(BuildContext context) {
    final anyExpired = alerts.any((a) => a.expired);
    final color = anyExpired ? AppColors.emergency : AppColors.warning;
    return Material(
      color: anyExpired ? AppColors.emergencySoft : AppColors.warningSoft,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: color.withAlpha(110)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: () => _open(context, (_) => const QuakeBagScreen()),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(Icons.notifications_active, color: color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(alerts.first.message,
                        style: TextStyle(fontWeight: FontWeight.w800, color: color)),
                    if (alerts.length > 1)
                      Text('ve ${alerts.length - 1} ürün daha',
                          style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// Alttaki büyük acil durum düğmesi. Sonra bölümünde turuncu.
class _EmergencyButton extends StatelessWidget {
  const _EmergencyButton();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.background,
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.sm),
      child: Material(
        color: AppColors.emergencySoft,
        shape: const StadiumBorder(side: BorderSide(color: AppColors.emergencyBorder)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => _open(context, (_) => const StatusScreen()),
          child: const SizedBox(
            height: 52,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, color: AppColors.emergency, size: 24),
                SizedBox(width: AppSpace.sm),
                Text(
                  'Acil durum',
                  style: TextStyle(
                    color: AppColors.emergency,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
