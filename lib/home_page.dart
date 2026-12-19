import 'package:flutter/material.dart';

import 'app_state.dart';
import 'bag.dart';
import 'models.dart';
import 'modules.dart';
import 'screens/profile_screen.dart';
import 'screens/seasonal_screen.dart';
import 'screens/status_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Her bölümün rengi.
Color phaseColor(Phase phase) => switch (phase) {
      Phase.before => AppColors.before,
      Phase.during => AppColors.emergency,
      Phase.after => AppColors.after,
    };

/// Kart ikonlarının arkasındaki açık renk.
Color _phaseSoft(Phase phase) => switch (phase) {
      Phase.before => const Color(0xFFE2EDF2),
      Phase.during => AppColors.emergencySoft,
      Phase.after => AppColors.safeSoft,
    };

String _phaseHint(Phase phase) => switch (phase) {
      Phase.before => 'Afet gelmeden yapabileceklerin',
      Phase.during => 'Sakin ol, önce kendini güvene al',
      Phase.after => 'Toparlanma, yardım ve destek',
    };

/// Tamamlanma durumu takip edilen uygulamalar. Takip edilmiyorsa null.
bool? _isDone(String id, AppState s) => switch (id) {
      'seasonal' => s.seasonalDone.isNotEmpty,
      'profile' => s.family.isNotEmpty || s.pets.isNotEmpty || s.medicines.isNotEmpty,
      'simulation' => s.completedPrep.contains('simulation'),
      'quake_bag' => bagProgress(s).complete,
      'volunteer' => s.isVolunteer,
      _ => null,
    };

/// Kartın altında görünen kısa bilgi.
String? _moduleNote(String id, AppState s) => switch (id) {
      'seasonal' => '${Season.fromDate(DateTime.now()).label}: '
          '${Season.fromDate(DateTime.now()).headline}',
      'profile' => s.family.isEmpty ? null : '${s.family.length} aile üyesi',
      'quake_bag' => _bagNote(s),
      'needs' => s.needs.isEmpty ? null : '${s.needs.length} talep',
      'hazards' => s.hazards.isEmpty ? null : '${s.hazards.length} işaret',
      'triage' => s.triageResults.isEmpty ? null : '${s.triageResults.length} triaj gönderildi',
      'flood_report' => s.floodReports.isEmpty ? null : '${s.floodReports.length} bildirim',
      _ => null,
    };

String? _bagNote(AppState s) {
  final p = bagProgress(s);
  if (p.expired > 0) return '${p.expired} ürünün tarihi geçti';
  if (p.expiringSoon > 0) return '${p.expiringSoon} ürünün tarihi yaklaşıyor';
  if (p.packed == 0) return null;
  return '%${p.percent} hazır';
}

void _open(BuildContext context, WidgetBuilder builder) {
  Navigator.of(context).push(MaterialPageRoute(builder: builder));
}

/// Ana ekran: üstte Önce / Anında / Sonra, altında afet türü,
/// ortada o bölümün uygulamaları. Bölümler arasında kaydırarak da geçilir.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final PageController _pages = PageController(initialPage: appState.phase.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(Phase phase) {
    appState.setPhase(phase);
    _pages.animateToPage(
      phase.index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final name = state.user?['username'];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 0),
              child: _PhaseSelector(current: state.phase, onSelect: _goTo),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: _DisasterSelector(current: state.disaster, onSelect: state.setDisaster),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Hazır',
                            style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -0.5,
                                height: 1.1)),
                        Text(
                          name == null ? 'Hoş geldin' : 'Merhaba $name',
                          style: const TextStyle(fontSize: 15, color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Profilim',
                    iconSize: 34,
                    icon: const Icon(Icons.account_circle),
                    onPressed: () => _open(context, (_) => const ProfileScreen()),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: (i) => appState.setPhase(Phase.values[i]),
                children: [
                  for (final phase in Phase.values) _PhasePage(phase: phase),
                ],
              ),
            ),
          ],
        ),
      ),
      // Anında bölümünde büyük düğmeler zaten var, alttaki çubuk gizlenir.
      bottomNavigationBar: state.phase == Phase.during ? null : const _EmergencyBar(),
    );
  }
}

// ---------------------------------------------------------------------------
// Üst seçiciler
// ---------------------------------------------------------------------------

class _PhaseSelector extends StatelessWidget {
  const _PhaseSelector({required this.current, required this.onSelect});

  final Phase current;
  final ValueChanged<Phase> onSelect;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final phase in Phase.values)
          Expanded(
            flex: phase == current ? 19 : 10,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: Semantics(
                button: true,
                selected: phase == current,
                child: Material(
                  color: phase == current ? phaseColor(phase) : Colors.transparent,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: phase == current ? phaseColor(phase) : AppColors.text,
                      width: 2,
                    ),
                  ),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelect(phase),
                    child: SizedBox(
                      height: 48,
                      child: Center(
                        child: Text(
                          phase.label,
                          style: TextStyle(
                            fontSize: phase == current ? 18 : 15,
                            fontWeight: FontWeight.w800,
                            color: phase == current ? Colors.white : AppColors.text,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _DisasterSelector extends StatelessWidget {
  const _DisasterSelector({required this.current, required this.onSelect});

  final Disaster current;
  final ValueChanged<Disaster> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.track,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Row(
        children: [
          for (final d in Disaster.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: d == current,
                child: Material(
                  color: d == current ? AppColors.surface : Colors.transparent,
                  shape: const StadiumBorder(),
                  child: InkWell(
                    customBorder: const StadiumBorder(),
                    onTap: () => onSelect(d),
                    child: SizedBox(
                      height: 42,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(d.icon,
                              size: 18, color: d == current ? AppColors.text : AppColors.muted),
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

// ---------------------------------------------------------------------------
// Bölüm sayfası
// ---------------------------------------------------------------------------

class _PhasePage extends StatelessWidget {
  const _PhasePage({required this.phase});

  final Phase phase;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final modules = appModules
        .where((m) => m.phases.contains(phase) && m.disasters.contains(state.disaster))
        .toList();
    final tracked = modules.where((m) => _isDone(m.id, state) != null).toList();
    final doneCount = tracked.where((m) => _isDone(m.id, state) == true).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
          child: Text(
            _phaseHint(phase),
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: phaseColor(phase)),
          ),
        ),
        if (phase == Phase.during) ...[
          const _SafetyButtons(),
          const SizedBox(height: 10),
        ],
        if (phase == Phase.before && tracked.isNotEmpty) ...[
          _ProgressCard(done: doneCount, total: tracked.length),
          const SizedBox(height: 10),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final cardWidth = (box.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final m in modules)
                  SizedBox(
                    width: cardWidth,
                    child: _ModuleCard(
                      module: m,
                      phase: phase,
                      done: _isDone(m.id, state),
                      note: _moduleNote(m.id, state),
                    ),
                  ),
              ],
            );
          },
        ),
        if (modules.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Text('Bu bölümde bu afet için henüz uygulama yok.',
                style: TextStyle(color: AppColors.muted)),
          ),
      ],
    );
  }
}

class _ModuleCard extends StatelessWidget {
  const _ModuleCard({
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
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => _open(context, module.builder),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 140),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: _phaseSoft(phase),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(module.icon, color: phaseColor(phase), size: 26),
                    ),
                    const Spacer(),
                    if (done == true)
                      const Icon(Icons.check_circle, color: AppColors.safe, size: 24),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  module.title,
                  style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800, height: 1.15),
                ),
                const SizedBox(height: 4),
                Text(
                  module.subtitle,
                  style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.3),
                ),
                if (note != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    note,
                    style: TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w700, color: phaseColor(phase)),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hazırlık durumun',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(
                  done == total ? 'Hepsi tamam' : '$done / $total tamamlandı',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
              ],
            ),
          ),
          SizedBox(
            width: 110,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : done / total,
                minHeight: 8,
                color: AppColors.before,
                backgroundColor: AppColors.track,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Anında bölümünün en üstü: Güvendeyim / Yardım lazım.
class _SafetyButtons extends StatelessWidget {
  const _SafetyButtons();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reported = state.myStatus == FamilyStatus.safe;
    return Row(
      children: [
        Expanded(
          child: _BigButton(
            label: reported ? 'Bildirildi' : 'Güvendeyim',
            icon: reported ? Icons.check_circle : Icons.verified_user,
            color: AppColors.safe,
            onTap: () {
              state.setMyStatus(reported ? FamilyStatus.unknown : FamilyStatus.safe);
              showMessage(
                context,
                reported
                    ? 'Güvende bildirimin geri alındı'
                    : 'Güvende olduğun ailene ve ekiplere bildirildi (demo)',
              );
            },
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _BigButton(
            label: 'Yardım lazım',
            icon: Icons.warning_amber_rounded,
            color: AppColors.emergency,
            onTap: () => _open(context, (_) => const StatusScreen()),
          ),
        ),
      ],
    );
  }
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: SizedBox(
          height: 96,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: Colors.white, size: 30),
                const Spacer(),
                Text(label,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 19, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmergencyBar extends StatelessWidget {
  const _EmergencyBar();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.emergency,
      child: InkWell(
        onTap: () => _open(context, (_) => const StatusScreen()),
        child: const SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
                SizedBox(width: 10),
                Text(
                  'Acil durum',
                  style: TextStyle(color: Colors.white, fontSize: 21, fontWeight: FontWeight.w900),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
