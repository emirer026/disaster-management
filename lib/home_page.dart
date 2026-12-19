import 'package:flutter/material.dart';

import 'app_state.dart';
import 'bag.dart';
import 'models.dart';
import 'modules.dart';
import 'screens/profile_screen.dart';
import 'screens/quake_bag_screen.dart';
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
      'profile' => s.family.isNotEmpty || s.pets.isNotEmpty || s.medicines.isNotEmpty,
      'simulation' => s.completedPrep.contains('simulation'),
      'quake_bag' => bagProgress(s).complete,
      'volunteer' => s.isVolunteer,
      _ => null,
    };

/// Kartın altında görünen kısa bilgi.
String? _moduleNote(String id, AppState s) => switch (id) {
      'profile' => s.family.isEmpty ? null : '${s.family.length} aile üyesi',
      'quake_bag' => _bagNote(s),
      'volunteer' => s.isVolunteer
          ? (s.volunteerAvailable ? 'Müsaitsin' : 'Şu an müsait değilsin')
          : null,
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
                  const _NotificationButton(),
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
    final alerts = expiryAlerts(state);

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
          const _QuickReports(),
          const SizedBox(height: 16),
        ],
        if (phase == Phase.before && alerts.isNotEmpty) ...[
          _AlertCard(alerts: alerts),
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

/// Anında bölümü: tek dokunuşla anlık bildirim (binadan çıktım, sıkıştım...).
class _QuickReports extends StatelessWidget {
  const _QuickReports();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reports = quickReports[state.disaster] ?? const <QuickReport>[];
    final safe = reports.where((r) => r.isSafe).toList();
    final others = reports.where((r) => !r.isSafe).toList();
    final last = state.sentReports.isEmpty ? null : state.sentReports.first;
    final earlier = state.sentReports.skip(1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (last != null) ...[
          _LastReportCard(sent: last),
          const SizedBox(height: 14),
        ],
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Text('Tek dokunuşla bildir. Konumun otomatik eklenir.',
              style: TextStyle(fontSize: 14, color: AppColors.muted)),
        ),
        for (final r in safe) ...[
          _ReportButton(report: r, wide: true),
          const SizedBox(height: 10),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final r in others) SizedBox(width: width, child: _ReportButton(report: r)),
              ],
            );
          },
        ),
        if (earlier.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 18, 4, 8),
            child: Text('Önceki bildirimlerin',
                style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.muted)),
          ),
          for (final sent in earlier)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 6),
              child: Row(
                children: [
                  Icon(sent.report.icon, size: 18, color: sent.report.color),
                  const SizedBox(width: 8),
                  Expanded(child: Text(sent.report.title)),
                  Text(formatClock(sent.time), style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _ReportButton extends StatelessWidget {
  const _ReportButton({required this.report, this.wide = false});

  final QuickReport report;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final title = Text(
      report.title,
      style: TextStyle(
          color: Colors.white, fontSize: wide ? 21 : 17, fontWeight: FontWeight.w800, height: 1.15),
    );
    final subtitle = Text(
      report.subtitle,
      style: const TextStyle(color: Colors.white70, fontSize: 13),
    );
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: Material(
        color: report.color,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            appState.sendReport(report);
            showMessage(
                context, '"${report.title}" bildirildi. Konumun AFAD\'a ve ailene gitti (demo)');
          },
          child: SizedBox(
            height: wide ? 80 : 116,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: wide
                  ? Row(
                      children: [
                        Icon(report.icon, color: Colors.white, size: 32),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [title, subtitle],
                          ),
                        ),
                        const Icon(Icons.send, color: Colors.white),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(report.icon, color: Colors.white, size: 28),
                        const Spacer(),
                        title,
                        const SizedBox(height: 2),
                        subtitle,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LastReportCard extends StatelessWidget {
  const _LastReportCard({required this.sent});

  final SentReport sent;

  @override
  Widget build(BuildContext context) {
    final report = sent.report;
    final background = report.isSafe
        ? AppColors.safeSoft
        : (report.urgent ? AppColors.emergencySoft : AppColors.warningSoft);
    return Panel(
      color: background,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: report.color, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${report.title} bildirildi, ${formatClock(sent.time)}',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text(
                      report.urgent
                          ? 'Konumun ve profil bilgilerin AFAD ekiplerine ve ailene iletildi (demo).'
                          : 'Konumun ailene ve AFAD ekiplerine iletildi (demo).',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: () => appState.cancelReport(sent),
                child: const Text('Geri al'),
              ),
            ],
          ),
          if (report.advice.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Bu sırada:', style: TextStyle(fontWeight: FontWeight.w800)),
            for (final a in report.advice) BulletLine(a),
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bildirimler
// ---------------------------------------------------------------------------

class _NotificationButton extends StatelessWidget {
  const _NotificationButton();

  @override
  Widget build(BuildContext context) {
    final alerts = expiryAlerts(AppScope.of(context));
    return IconButton(
      tooltip: 'Bildirimler',
      iconSize: 30,
      onPressed: () => _showAlerts(context, alerts),
      icon: Badge(
        isLabelVisible: alerts.isNotEmpty,
        backgroundColor: AppColors.emergency,
        label: Text('${alerts.length}'),
        child: Icon(alerts.isEmpty ? Icons.notifications_none : Icons.notifications_active),
      ),
    );
  }
}

void _showAlerts(BuildContext context, List<ExpiryAlert> alerts) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    backgroundColor: AppColors.surface,
    builder: (sheetContext) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        children: [
          const Text('Bildirimler', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          if (alerts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Yeni bildirim yok.', style: TextStyle(color: AppColors.muted)),
            ),
          for (final a in alerts) _AlertTile(alert: a),
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                _open(context, (_) => const QuakeBagScreen());
              },
              child: const Text('Deprem çantasını aç'),
            ),
          ],
        ],
      ),
    ),
  );
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert});

  final ExpiryAlert alert;

  @override
  Widget build(BuildContext context) {
    final color = alert.expired ? AppColors.emergency : AppColors.warning;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(alert.expired ? Icons.error_outline : Icons.schedule, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(alert.message,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          const SizedBox(width: 8),
          Text(formatDate(alert.date), style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

class _AlertCard extends StatelessWidget {
  const _AlertCard({required this.alerts});

  final List<ExpiryAlert> alerts;

  @override
  Widget build(BuildContext context) {
    final anyExpired = alerts.any((a) => a.expired);
    final color = anyExpired ? AppColors.emergency : AppColors.warning;
    return Material(
      color: anyExpired ? AppColors.emergencySoft : AppColors.warningSoft,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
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
