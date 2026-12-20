import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'app_state.dart';
import 'bag.dart';
import 'models.dart';
import 'report_widgets.dart';
import 'modules.dart';
import 'screens/map_common.dart';
import 'screens/nearby_screen.dart';
import 'services/places_service.dart';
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

/// Bölümün zemin rengi: koyu, bölüm rengine çalan.
Color _phaseBackground(Phase phase) => switch (phase) {
      Phase.before => const Color(0xFF0B1520),
      Phase.during => const Color(0xFF1A0B0F),
      Phase.after => const Color(0xFF0A1813),
    };

/// Bölümdeki kartların rengi.
Color _cardColor(Phase phase) => Color.alphaBlend(phaseColor(phase).withAlpha(22), AppColors.surface);

/// Bölümdeki kartların çerçevesi.
Color _cardBorder(Phase phase) => Color.alphaBlend(phaseColor(phase).withAlpha(45), AppColors.hairline);

IconData _phaseIcon(Phase phase) => switch (phase) {
      Phase.before => Icons.shield_outlined,
      Phase.during => Icons.sensors,
      Phase.after => Icons.healing_outlined,
    };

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
    final phase = state.phase;
    return Scaffold(
      backgroundColor: _phaseBackground(phase),
      body: AnimatedContainer(
        duration: const Duration(milliseconds: 350),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(phaseColor(phase).withAlpha(40), _phaseBackground(phase)),
              _phaseBackground(phase),
            ],
            stops: const [0, 0.45],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                child: _PhaseSelector(current: phase, onSelect: _goTo),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: _DisasterSelector(current: state.disaster, onSelect: state.setDisaster),
              ),
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 14, 8, 4),
                child: _Greeting(),
              ),
              if (state.syncError != null) _SyncBanner(message: state.syncError!),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => appState.setPhase(Phase.values[i]),
                  children: [
                    for (final p in Phase.values) _PhasePage(phase: p),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: _EmergencyButton(phase: phase),
    );
  }
}

// ---------------------------------------------------------------------------
// Üst kısım
// ---------------------------------------------------------------------------

/// Önce / Anında / Sonra seçici.
class _PhaseSelector extends StatelessWidget {
  const _PhaseSelector({required this.current, required this.onSelect});

  final Phase current;
  final ValueChanged<Phase> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _cardColor(current),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _cardBorder(current)),
      ),
      child: Row(
        children: [
          for (final phase in Phase.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: phase == current,
                child: Material(
                  color: phase == current ? phaseColor(phase) : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelect(phase),
                    child: SizedBox(
                      height: 44,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (phase == current) ...[
                            Icon(_phaseIcon(phase), size: 18, color: Colors.white),
                            const SizedBox(width: 6),
                          ],
                          Text(
                            phase.label,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: phase == current ? FontWeight.w800 : FontWeight.w600,
                              color: phase == current ? Colors.white : AppColors.muted,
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
        borderRadius: BorderRadius.circular(18),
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
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: d == current ? AppColors.border : Colors.transparent,
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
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
  const _Greeting();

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
            onTap: () => _open(context, (_) => const ProfileScreen()),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: phaseColor(state.phase).withAlpha(60),
                shape: BoxShape.circle,
                border: Border.all(color: phaseColor(state.phase), width: 2),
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
        const _NotificationButton(),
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
          borderRadius: BorderRadius.circular(14),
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
  const _PhasePage({required this.phase});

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
    final doneCount = tracked.where((m) => _isDone(m.id, state) == true).length;
    final alerts = expiryAlerts(state);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      children: [
        if (phase == Phase.during) ...[
          const _QuickReports(),
          if (modules.isNotEmpty) const _ListLabel('Bu afete özel'),
        ],
        if (phase == Phase.before && alerts.isNotEmpty) ...[
          _AlertCard(alerts: alerts),
          const SizedBox(height: 10),
        ],
        if (phase == Phase.before && tracked.isNotEmpty) ...[
          _ProgressCard(done: doneCount, total: tracked.length),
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

class _ListLabel extends StatelessWidget {
  const _ListLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(text,
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.muted)),
    );
  }
}

/// Bölüm rengine çalan, koyu kart.
class _PhaseCard extends StatelessWidget {
  const _PhaseCard({
    required this.phase,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(14),
  });

  final Phase phase;
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: _cardColor(phase),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: _cardBorder(phase)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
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
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withAlpha(40),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(module.icon, color: color, size: 26),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(module.title,
                    style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(module.subtitle,
                    style: const TextStyle(fontSize: 13.5, color: AppColors.muted, height: 1.3)),
                if (bag != null && bag.total > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value: bag.ratio,
                            minHeight: 6,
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
                  Tag(note, color: color, background: color.withAlpha(35)),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (done == true)
            const Icon(Icons.check_circle, color: AppColors.safe, size: 26)
          else
            const Icon(Icons.chevron_right, color: AppColors.muted),
        ],
      ),
    );
  }
}

/// Önce bölümündeki hazırlık halkası.
class _ProgressCard extends StatelessWidget {
  const _ProgressCard({required this.done, required this.total});

  final int done;
  final int total;

  @override
  Widget build(BuildContext context) {
    final ratio = total == 0 ? 0.0 : done / total;
    final percent = (ratio * 100).round();
    final level = done == total
        ? 'Tam hazırsın'
        : (ratio >= 0.5 ? 'Seviye 2: İyi gidiyor' : 'Seviye 1: Temel hazırlık');
    return _PhaseCard(
      phase: Phase.before,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          SizedBox(
            width: 68,
            height: 68,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: ratio,
                  strokeWidth: 7,
                  strokeCap: StrokeCap.round,
                  color: AppColors.before,
                  backgroundColor: AppColors.track,
                ),
                Center(
                  child: Text('%$percent',
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Hazırlık durumun',
                    style: TextStyle(fontSize: 13, color: AppColors.muted)),
                const SizedBox(height: 2),
                Text(
                  done == total ? 'Hepsi tamam' : '$done / $total görev tamamlandı',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 6),
                Tag(level, color: AppColors.warning, background: AppColors.warningSoft),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Anında
// ---------------------------------------------------------------------------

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
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _NearbyHelpCard(),
        const SizedBox(height: 10),
        if (last != null) ...[
          LastReportCard(sent: last),
          const SizedBox(height: 10),
        ],
        for (final r in safe) ...[
          SafeReportButton(report: r),
          const SizedBox(height: 10),
        ],
        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth - 10) / 2;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final r in others) SizedBox(width: width, child: ReportCard(report: r)),
              ],
            );
          },
        ),
        if (earlier.isNotEmpty) ...[
          const _ListLabel('Önceki bildirimlerin'),
          for (final sent in earlier)
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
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

/// Küçük harita: ortada sen, en yakın gerçek toplanma alanı ya da hastane.
class _NearbyHelpCard extends StatelessWidget {
  const _NearbyHelpCard();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    var targets = state.placesOf({PlaceKind.gathering});
    if (targets.isEmpty) targets = state.placesOf({PlaceKind.hospital});
    targets.sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final nearest = targets.isEmpty ? null : targets.first;

    final String text;
    if (state.locating || state.placesLoading) {
      text = 'Konumun ve çevren yükleniyor...';
    } else if (state.placesError != null) {
      text = 'Çevre bilgisi yüklenemedi. İnternetini kontrol et.';
    } else if (nearest == null) {
      text = 'Yakında kayıtlı toplanma alanı yok. Dokun, resmi listeye bak.';
    } else {
      final d = distanceTo(nearest.lat, nearest.lng);
      text = 'En yakın ${nearest.kind.label.toLowerCase()}: ${nearest.name}, '
          '${distanceText(d)} (yürüyerek ~${walkMinutes(d)} dk)';
    }

    return _PhaseCard(
      phase: Phase.during,
      padding: EdgeInsets.zero,
      onTap: () => _open(context, (_) => const NearbyScreen()),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
            child: SizedBox(
              height: 110,
              width: double.infinity,
              child: _MiniMap(target: nearest),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
            child: Row(
              children: [
                Icon(nearest?.kind.icon ?? Icons.place, size: 18,
                    color: nearest?.kind.color ?? AppColors.muted),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(text,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700)),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Küçük, dokunulmayan gerçek harita: ortada sen, hedef yer işaretli.
class _MiniMap extends StatelessWidget {
  const _MiniMap({required this.target});

  final RealPlace? target;

  @override
  Widget build(BuildContext context) {
    final target = this.target;
    final center = target == null
        ? LatLng(myLat, myLng)
        : LatLng((myLat + target.lat) / 2, (myLng + target.lng) / 2);
    final zoom = target == null
        ? 16.0
        : zoomForRadius(distanceTo(target.lat, target.lng) / 2 + 60, 120);
    return IgnorePointer(
      child: FlutterMap(
        key: ValueKey('mini-$myLat-$myLng-${target?.id}'),
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          backgroundColor: const Color(0xFF1C1418),
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          TileLayer(
            urlTemplate: mapTileUrl,
            userAgentPackageName: mapUserAgent,
            tileBuilder: darkModeTileBuilder,
          ),
          MarkerLayer(
            markers: [
              myLocationMarker(),
              if (target != null)
                Marker(
                  point: LatLng(target.lat, target.lng),
                  width: 28,
                  height: 28,
                  child: Container(
                    decoration: BoxDecoration(
                      color: target.kind.color,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                    child: Icon(target.kind.icon, color: Colors.white, size: 14),
                  ),
                ),
            ],
          ),
          mapAttribution(),
        ],
      ),
    );
  }
}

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
                borderRadius: BorderRadius.circular(14),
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

class _NotificationButton extends StatelessWidget {
  const _NotificationButton();

  @override
  Widget build(BuildContext context) {
    final alerts = expiryAlerts(AppScope.of(context));
    return IconButton(
      tooltip: 'Bildirimler',
      iconSize: 28,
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
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withAlpha(110)),
      ),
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

/// Alttaki büyük acil durum düğmesi. Sonra bölümünde turuncu.
class _EmergencyButton extends StatelessWidget {
  const _EmergencyButton({required this.phase});

  final Phase phase;

  @override
  Widget build(BuildContext context) {
    final color = phase == Phase.after ? const Color(0xFFEF7B2D) : AppColors.emergency;
    return Container(
      color: _phaseBackground(phase),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            boxShadow: [BoxShadow(color: color.withAlpha(90), blurRadius: 18)],
          ),
          child: Material(
            color: color,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _open(context, (_) => const StatusScreen()),
              child: const SizedBox(
                height: 60,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.white, size: 26),
                    SizedBox(width: 10),
                    Text(
                      'ACİL DURUM',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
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
}
