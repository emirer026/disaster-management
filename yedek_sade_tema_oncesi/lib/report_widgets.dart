import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models.dart';
import 'theme.dart';
import 'widgets.dart';

// Anında bildirim düğmeleri. Ana ekranın Anında bölümü ve
// Acil durum ekranı aynı düğmeleri kullanır.

/// "Binadan çıktım" gibi güvende bildirimi: acil çıkış tabelası gibi,
/// düz yeşil zemin üzerine beyaz yazı ve piktogram.
class SafeReportButton extends StatelessWidget {
  const SafeReportButton({super.key, required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: Material(
        color: AppColors.safe,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => sendQuickReport(context, report),
          child: Padding(
            padding: const EdgeInsets.all(AppSpace.md + 2),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withAlpha(36),
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(report.icon, color: Colors.white, size: 30),
                ),
                const SizedBox(width: AppSpace.md + 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(report.title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              height: 1.1)),
                      const SizedBox(height: 2),
                      Text(report.subtitle,
                          style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 14.5)),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_forward, color: Colors.white),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Sıkıştım, bina yıkıldı gibi bildirim kartı: tabela kartı, solda durum
/// renginde şerit ve piktogram. Acil olanlarda "ACİL" etiketi.
class ReportCard extends StatelessWidget {
  const ReportCard({super.key, required this.report});

  final QuickReport report;

  @override
  Widget build(BuildContext context) {
    final color = report.color;
    return Semantics(
      button: true,
      label: '${report.title} bildir',
      excludeSemantics: true,
      child: SignCard(
        accent: color,
        onTap: () => sendQuickReport(context, report),
        padding: const EdgeInsets.all(AppSpace.md),
        child: SizedBox(
          height: 112,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  SignIcon(report.icon, color: color, size: 36),
                  const Spacer(),
                  if (report.urgent)
                    const Tag('ACİL', color: Colors.white, background: AppColors.emergency),
                ],
              ),
              const Spacer(),
              Text(report.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, height: 1.1)),
              const SizedBox(height: 2),
              Text(
                report.subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13.5, color: AppColors.muted),
              ),
            ],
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
  const LastReportCard({super.key, required this.sent});

  final SentReport sent;

  @override
  Widget build(BuildContext context) {
    final report = sent.report;
    final color = report.color;
    return SignCard(
      accent: color,
      padding: const EdgeInsets.all(AppSpace.md + 2),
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
