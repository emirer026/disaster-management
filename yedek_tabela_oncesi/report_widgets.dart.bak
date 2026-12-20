import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

// Anında bildirim düğmeleri. Ana ekranın Anında bölümü ve
// Acil durum ekranı aynı düğmeleri kullanır.

/// "Binadan çıktım" gibi güvende bildirimi: geniş yeşil düğme.
class SafeReportButton extends StatelessWidget {
  const SafeReportButton({required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: Material(
        color: Color.alphaBlend(AppColors.safe.withAlpha(45), AppColors.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.safe, width: 1.5),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => sendQuickReport(context, report),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(color: AppColors.safe, shape: BoxShape.circle),
                  child: const Icon(Icons.check, color: Colors.white, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(report.title,
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w900, letterSpacing: 0.2)),
                      const SizedBox(height: 2),
                      Text(report.subtitle,
                          style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.send, color: AppColors.safe),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sıkıştım, bina yıkıldı gibi bildirim kartı.
class ReportCard extends StatelessWidget {
  const ReportCard({required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    final color = report.color;
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: Material(
        color: Color.alphaBlend(color.withAlpha(30), AppColors.surface),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: color.withAlpha(110)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => sendQuickReport(context, report),
          child: SizedBox(
            height: 138,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(report.icon, color: color, size: 28),
                      const Spacer(),
                      if (report.urgent)
                        const Tag('ACİL', color: Colors.white, background: AppColors.emergency),
                    ],
                  ),
                  const Spacer(),
                  Text(report.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 16.5, fontWeight: FontWeight.w800, height: 1.15)),
                  const SizedBox(height: 2),
                  Text(
                    report.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted, height: 1.25),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void sendQuickReport(BuildContext context, QuickReport report) {
  appState.sendReport(report);
  showMessage(context, '"${report.title}" bildirildi. Konumun AFAD\'a ve ailene gitti (demo)');
}

class LastReportCard extends StatelessWidget {
  const LastReportCard({required this.sent});

  final SentReport sent;

  @override
  Widget build(BuildContext context) {
    final report = sent.report;
    final color = report.color;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Color.alphaBlend(color.withAlpha(35), AppColors.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withAlpha(120)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: color, size: 28),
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
