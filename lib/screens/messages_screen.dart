import 'package:flutter/material.dart';

import '../app_state.dart';
import '../bag.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'family_screen.dart';
import 'quake_bag_screen.dart';

/// Okunmamış sayılan mesaj sayısı: alt menüdeki rozet.
int unreadMessageCount(AppState s) =>
    expiryAlerts(s).length + s.family.where((m) => m.status == FamilyStatus.needsHelp).length;

/// Mesajlar: hatırlatmalar, ailenin durum güncellemeleri ve gönderdiğin bildirimler.
class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final alerts = expiryAlerts(state);
    final familyUpdates = state.family.where((m) => m.updatedAt != null).toList()
      ..sort((a, b) => b.updatedAt!.compareTo(a.updatedAt!));
    final reports = state.sentReports;
    final empty = alerts.isEmpty && familyUpdates.isEmpty && reports.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('Mesajlar'), automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.sm, AppSpace.lg, AppSpace.xl),
        children: [
          if (empty) const _EmptyState(),
          if (alerts.isNotEmpty) ...[
            const SectionTitle('Hatırlatmalar'),
            for (final a in alerts)
              _MessageRow(
                icon: a.expired ? Icons.error_outline : Icons.schedule,
                color: a.expired ? AppColors.emergency : AppColors.warning,
                title: a.message,
                subtitle: 'Son kullanma: ${formatDate(a.date)}',
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const QuakeBagScreen())),
              ),
          ],
          if (familyUpdates.isNotEmpty) ...[
            const SectionTitle('Ailen'),
            for (final m in familyUpdates)
              _MessageRow(
                icon: m.status.icon,
                color: m.status.color,
                title: '${m.name}: ${m.status.label}',
                subtitle: [
                  if (m.note.isNotEmpty) m.note,
                  '${m.updatedBy ?? 'Aile üyesi'} · ${timeAgo(m.updatedAt!)}',
                ].join('\n'),
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => FamilyMemberScreen(member: m))),
              ),
          ],
          if (reports.isNotEmpty) ...[
            const SectionTitle('Gönderdiğin bildirimler'),
            for (final r in reports)
              _MessageRow(
                icon: r.report.icon,
                color: r.report.color,
                title: '${r.report.title} bildirildi',
                subtitle: 'Saat ${formatClock(r.time)} · konumunla birlikte',
              ),
          ],
          const NoteText('Ekiplerden gelen mesajlar AFAD paneli bağlanınca burada görünecek.'),
        ],
      ),
    );
  }
}

class _MessageRow extends StatelessWidget {
  const _MessageRow({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.sm),
      child: SignCard(
        onTap: onTap,
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SignIcon(icon, color: color, size: 40),
            const SizedBox(width: AppSpace.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(subtitle,
                      style: const TextStyle(fontSize: 14, color: AppColors.muted, height: 1.35)),
                ],
              ),
            ),
            if (onTap != null) const Icon(Icons.chevron_right, color: AppColors.faint),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpace.xxl),
      child: Column(
        children: [
          Icon(Icons.chat_bubble_outline, size: 40, color: AppColors.faint),
          SizedBox(height: AppSpace.md),
          Text('Henüz mesaj yok',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
          SizedBox(height: AppSpace.xs),
          Text(
            'Çanta hatırlatmaları ve ailenden gelen durum güncellemeleri burada görünür.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
