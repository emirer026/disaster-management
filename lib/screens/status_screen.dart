import 'package:flutter/material.dart';

import '../app_header.dart';
import '../app_state.dart';
import '../models.dart';
import '../report_widgets.dart';
import '../theme.dart';
import '../widgets.dart';
import 'family_screen.dart';

/// "Acil durum" ekranı. Giriş yapmadan da açılır.
/// Ana ekranın Anında sekmesiyle aynı içeriği gösterir, ek olarak aileni.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const AppHeader(title: 'Acil durum', showBack: true),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.lg, AppSpace.lg, AppSpace.lg, AppSpace.xl),
                children: [
                  _DisasterTabs(current: state.disaster, onSelect: state.setDisaster),
                  const SizedBox(height: AppSpace.lg),
                  const DuringPanel(),
                  const SectionTitle('Ailen', subtitle: 'Dokunarak onun adına durum bildir'),
                  const _FamilyStrip(),
                ],
              ),
            ),
          ],
        ),
      ),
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
        color: AppColors.track,
        borderRadius: BorderRadius.circular(AppRadius.lg),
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
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  elevation: d == current ? 1 : 0,
                  shadowColor: const Color(0x33000000),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                    onTap: () => onSelect(d),
                    child: SizedBox(
                      height: 42,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(d.icon,
                              size: 18, color: d == current ? AppColors.icon : AppColors.muted),
                          const SizedBox(width: 6),
                          Text(
                            d.label,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: d == current ? FontWeight.w600 : FontWeight.w500,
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
          borderRadius: BorderRadius.circular(AppRadius.lg),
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
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: color.withAlpha(110)),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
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

