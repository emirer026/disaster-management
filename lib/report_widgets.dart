import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import 'app_state.dart';
import 'models.dart';
import 'screens/map_common.dart';
import 'screens/nearby_screen.dart';
import 'screens/responders_screen.dart';
import 'services/places_service.dart';
import 'theme.dart';
import 'widgets.dart';

// Afet anı parçaları. Ana ekranın Anında sekmesi ve Acil durum ekranı
// aynı içeriği (DuringPanel) gösterir.

/// Afet anı içeriği: son bildirim, durum bildirme, en yakın güvenli alan,
/// hızlı iletişim.
class DuringPanel extends StatelessWidget {
  const DuringPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reports = quickReports[state.disaster] ?? const <QuickReport>[];
    final safe = reports.where((r) => r.isSafe).toList();
    final urgent = reports.where((r) => !r.isSafe && r.urgent).toList();
    final other = reports.where((r) => !r.isSafe && !r.urgent).toList();
    final last = state.sentReports.isEmpty ? null : state.sentReports.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (last != null)
          LastReportCard(sent: last)
        else
          for (final r in safe) SafeReportButton(report: r),
        const SectionTitle('Durum bildir', subtitle: 'İhtiyacına uygun seçeneğe dokun'),
        LayoutBuilder(
          builder: (context, box) {
            final width = (box.maxWidth - AppSpace.md) / 2;
            return Wrap(
              spacing: AppSpace.md,
              runSpacing: AppSpace.md,
              children: [
                for (final r in urgent) SizedBox(width: width, child: ReportCard(report: r)),
              ],
            );
          },
        ),
        for (final r in other) ...[
          const SizedBox(height: AppSpace.md),
          ReportRow(report: r),
        ],
        if (last != null)
          for (final r in safe)
            if (r != last.report) ...[
              const SizedBox(height: AppSpace.md),
              ReportRow(report: r),
            ],
        const SectionTitle('Yakındaki güvenli alanlar'),
        const SafeAreaCard(),
        const SectionTitle('Hızlı iletişim'),
        const QuickContacts(),
        const SizedBox(height: AppSpace.md),
        const Text(
          'Bildirimler demo amaçlıdır, gerçek ekiplere gitmez.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: AppColors.muted),
        ),
      ],
    );
  }
}

/// Henüz bildirim yokken "Binadan çıktım, güvendeyim" düğmesi.
class SafeReportButton extends StatelessWidget {
  const SafeReportButton({super.key, required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: SignCard(
        color: AppColors.sageSoft,
        borderColor: AppColors.sageBorder,
        shadow: false,
        accent: AppColors.sage,
        onTap: () => sendQuickReport(context, report),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.lg),
        child: Row(
          children: [
            const Icon(Icons.check, color: AppColors.sage, size: 28),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${report.title}, ${report.subtitle.toLowerCase()}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  const Text('Dokununca ailene ve ekiplere iletilir',
                      style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward, color: AppColors.sage),
          ],
        ),
      ),
    );
  }
}

/// Gönderilen son bildirim: yumuşak yeşil (güvende) ya da kırmızı (acil) şerit.
class LastReportCard extends StatelessWidget {
  const LastReportCard({super.key, required this.sent});

  final SentReport sent;

  @override
  Widget build(BuildContext context) {
    final report = sent.report;
    final calm = !report.urgent;
    final color = calm ? AppColors.sage : AppColors.emergency;
    final title = report.isSafe ? '${report.title}, ${report.subtitle.toLowerCase()}' : report.title;
    return SignCard(
      color: calm ? AppColors.sageSoft : AppColors.emergencySoft,
      borderColor: calm ? AppColors.sageBorder : AppColors.emergencyBorder,
      shadow: false,
      padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.sm, AppSpace.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(calm ? Icons.check : Icons.campaign_outlined, color: color, size: 28),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 2),
                    Text(
                      'Durumun ailene ve ekiplere iletildi • ${formatClock(sent.time)}',
                      style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: color),
                onPressed: () => appState.cancelReport(sent),
                child: const Text('Geri al', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              ),
            ],
          ),
          if (report.advice.isNotEmpty) ...[
            const SizedBox(height: AppSpace.sm),
            Padding(
              padding: const EdgeInsets.only(left: 40, right: AppSpace.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [for (final a in report.advice) BulletLine(a)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Acil bildirim kutusu: çizgi simge, sağ üstte ACİL, başlık ve açıklama.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: SignCard(
        accent: AppColors.emergency,
        onTap: () => sendQuickReport(context, report),
        padding: const EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(report.icon, color: AppColors.icon, size: 28),
                const Spacer(),
                if (report.urgent) const PillTag('ACİL'),
              ],
            ),
            const SizedBox(height: AppSpace.md),
            Text(report.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(report.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

/// Acil olmayan bildirim: tam genişlik satır, sağda sarı nokta.
class ReportRow extends StatelessWidget {
  const ReportRow({super.key, required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    final dot = report.isSafe ? AppColors.sage : AppColors.warningDot;
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: SignCard(
        accent: dot,
        onTap: () => sendQuickReport(context, report),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: AppSpace.md + 2),
        child: Row(
          children: [
            Icon(report.icon, color: report.isSafe ? AppColors.sage : const Color(0xFFD98A2B), size: 26),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(report.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
                  Text(report.subtitle, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                ],
              ),
            ),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
            ),
          ],
        ),
      ),
    );
  }
}

void sendQuickReport(BuildContext context, QuickReport report) {
  appState.sendReport(report);
  showMessage(context, '"${report.title}" bildirildi. Konumun ailene ve ekiplere gitti (demo)');
}

/// En yakın gerçek toplanma alanı (yoksa hastane): küçük harita ve altında bilgi.
class SafeAreaCard extends StatelessWidget {
  const SafeAreaCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    var targets = state.placesOf({PlaceKind.gathering});
    if (targets.isEmpty) targets = state.placesOf({PlaceKind.hospital});
    targets.sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final nearest = targets.isEmpty ? null : targets.first;

    final String title;
    final String subtitle;
    if (state.locating || state.placesLoading) {
      title = 'Yükleniyor';
      subtitle = 'Konumun ve çevren alınıyor';
    } else if (state.placesError != null) {
      title = 'Yüklenemedi';
      subtitle = 'İnternet bağlantını kontrol et';
    } else if (nearest == null) {
      title = 'Kayıtlı alan bulunamadı';
      subtitle = 'Resmi liste için haritayı aç';
    } else {
      final d = distanceTo(nearest.lat, nearest.lng);
      title = nearest.name;
      subtitle = '${nearest.kind.label} • ${distanceText(d)} (yürüyerek ${walkMinutes(d)} dk)';
    }
    void open() =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => const NearbyScreen()));

    return SignCard(
      padding: EdgeInsets.zero,
      onTap: open,
      child: Column(
        children: [
          SizedBox(height: 120, width: double.infinity, child: _MiniMap(target: nearest)),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.md, AppSpace.md, AppSpace.md),
            child: Row(
              children: [
                const Icon(Icons.location_on_outlined, color: AppColors.sage, size: 26),
                const SizedBox(width: AppSpace.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                      Text(subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13.5, color: AppColors.muted)),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                OutlinedButton(
                  onPressed: open,
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('Haritayı aç →'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Dokunulmayan küçük gerçek harita: sen ve hedef yer.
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
        : zoomForRadius(distanceTo(target.lat, target.lng) / 2 + 60, 90);
    return IgnorePointer(
      child: FlutterMap(
        key: ValueKey('mini-$myLat-$myLng-${target?.id}'),
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          backgroundColor: AppColors.surfaceHigh,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          TileLayer(urlTemplate: mapTileUrl, userAgentPackageName: mapUserAgent),
          MarkerLayer(
            markers: [
              myLocationMarker(),
              if (target != null)
                Marker(
                  point: LatLng(target.lat, target.lng),
                  width: 34,
                  height: 34,
                  child: const Icon(Icons.location_on, color: AppColors.sage, size: 34),
                ),
            ],
          ),
          mapAttribution(),
        ],
      ),
    );
  }
}

/// 112 ve müdahaleci: iki yumuşak hap düğme.
class QuickContacts extends StatelessWidget {
  const QuickContacts({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _PillButton(
            icon: Icons.call,
            label: '112 Acil Çağrı',
            color: AppColors.emergency,
            background: AppColors.emergencySoft,
            border: AppColors.emergencyBorder,
            onTap: () => showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
          ),
        ),
        const SizedBox(width: AppSpace.md),
        Expanded(
          child: _PillButton(
            icon: Icons.directions_run,
            label: 'Müdahaleci çağır',
            color: AppColors.sage,
            background: AppColors.sageSoft,
            border: AppColors.sageBorder,
            onTap: () => Navigator.of(context)
                .push(MaterialPageRoute(builder: (_) => const ResponderCallScreen())),
          ),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.background,
    required this.border,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color background;
  final Color border;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      shape: StadiumBorder(side: BorderSide(color: border)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(width: AppSpace.sm),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: color)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
