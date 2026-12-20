import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../report_widgets.dart';
import '../theme.dart';
import '../widgets.dart';
import 'family_screen.dart';
import 'responders_screen.dart';

const _background = Color(0xFF1A0B0F);

/// Alttaki "Acil durum" düğmesinin açtığı ekran. Giriş yapmadan da açılır.
/// Anında bölümündeki bildirimlerin aynısı burada da var.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final reports = quickReports[state.disaster] ?? const <QuickReport>[];
    final safe = reports.where((r) => r.isSafe).toList();
    final others = reports.where((r) => !r.isSafe).toList();
    final last = state.sentReports.isEmpty ? null : state.sentReports.first;

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('Acil durum'),
      ),
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.alphaBlend(AppColors.emergency.withAlpha(40), _background),
              _background,
            ],
            stops: const [0, 0.4],
          ),
        ),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            _DisasterTabs(current: state.disaster, onSelect: state.setDisaster),
            const SizedBox(height: 12),
            const _CalmBanner(),
            const SizedBox(height: 12),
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
            const SizedBox(height: 18),
            const _Label('Ailem'),
            const _FamilyStrip(),
            const SizedBox(height: 18),
            const _Label('Yardım çağır'),
            Row(
              children: [
                Expanded(
                  child: _CallButton(
                    icon: Icons.phone,
                    title: '112',
                    subtitle: 'Acil çağrı',
                    color: AppColors.emergency,
                    onTap: () =>
                        showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _CallButton(
                    icon: Icons.directions_run,
                    title: 'Müdahaleci',
                    subtitle: 'En yakın gönüllü',
                    color: AppColors.safe,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const ResponderCallScreen()),
                    ),
                  ),
                ),
              ],
            ),
            const NoteText('Bildirimler demo amaçlıdır, gerçek ekiplere gitmez.'),
          ],
        ),
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
      child: Text(text,
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.muted)),
    );
  }
}

/// Deprem / Sel / Yangın: afet türü bu ekrandan da değişir.
class _DisasterTabs extends StatelessWidget {
  const _DisasterTabs({required this.current, required this.onSelect});

  final Disaster current;
  final ValueChanged<Disaster> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Color.alphaBlend(AppColors.emergency.withAlpha(22), AppColors.surface),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emergency.withAlpha(60)),
      ),
      child: Row(
        children: [
          for (final d in Disaster.values)
            Expanded(
              child: Semantics(
                button: true,
                selected: d == current,
                child: Material(
                  color: d == current ? AppColors.emergency : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => onSelect(d),
                    child: SizedBox(
                      height: 42,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(d.icon,
                              size: 17, color: d == current ? Colors.white : AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            d.label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: d == current ? FontWeight.w800 : FontWeight.w600,
                              color: d == current ? Colors.white : AppColors.muted,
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

/// "Sakin ol" kutusu. Dikkat çekmek için ikon yavaşça nabız gibi atar.
class _CalmBanner extends StatefulWidget {
  const _CalmBanner();

  @override
  State<_CalmBanner> createState() => _CalmBannerState();
}

class _CalmBannerState extends State<_CalmBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.emergencySoft,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.emergency.withAlpha(110)),
      ),
      child: Row(
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, child) {
              final t = reduceMotion ? 0.5 : _pulse.value;
              return Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.emergency.withAlpha(40 + (60 * t).round()),
                ),
                child: child,
              );
            },
            child: const Icon(Icons.sensors, color: AppColors.emergency, size: 26),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sakin ol, önce kendini güvene al',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                SizedBox(height: 2),
                Text('Durumuna dokun: konumunla birlikte ekiplere ve ailene iletilir (demo).',
                    style: TextStyle(fontSize: 13, color: AppColors.muted, height: 1.3)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Aile üyelerinin durumu yan yana. Dokununca üyenin sayfası açılır,
/// orada telefonu olmayan biri adına durum bildirilebilir.
class _FamilyStrip extends StatelessWidget {
  const _FamilyStrip();

  @override
  Widget build(BuildContext context) {
    final family = AppScope.of(context).family;
    if (family.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.hairline),
        ),
        child: const Text('Profilinden aile üyesi eklersen durumları burada görünür.',
            style: TextStyle(color: AppColors.muted)),
      );
    }
    return SizedBox(
      height: 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: family.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, i) {
          final m = family[i];
          final color = m.status.color;
          return Material(
            color: Color.alphaBlend(color.withAlpha(25), AppColors.surface),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: BorderSide(color: color.withAlpha(110)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => FamilyMemberScreen(member: m)),
              ),
              child: SizedBox(
                width: 132,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(m.status.icon, color: color, size: 26),
                      const Spacer(),
                      Text(m.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                      Text(m.status.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CallButton extends StatelessWidget {
  const _CallButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Color.alphaBlend(color.withAlpha(30), AppColors.surface),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: color.withAlpha(120)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
                child: Icon(icon, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                    Text(subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
