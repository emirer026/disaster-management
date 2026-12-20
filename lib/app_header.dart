import 'package:flutter/material.dart';

import 'app_state.dart';
import 'theme.dart';

/// Ekranın üst başlığı: geri, ortada logo + başlık ve konum satırı, sağda yardım.
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.title = 'Hazır', this.showBack});

  final String title;

  /// null ise geri gidilebiliyorsa gösterilir.
  final bool? showBack;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final back = showBack ?? Navigator.of(context).canPop();
    final String place;
    if (state.locating) {
      place = 'Konum alınıyor';
    } else if (!state.locationReal) {
      place = '${state.placeName ?? 'Sakarya'} • Varsayılan konum';
    } else {
      place = '${state.placeName ?? 'Konumun'} • Güncel';
    }
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(bottom: BorderSide(color: AppColors.hairline)),
      ),
      padding: const EdgeInsets.fromLTRB(AppSpace.xs, AppSpace.sm, AppSpace.xs, AppSpace.md),
      child: Row(
        children: [
          SizedBox(
            width: 48,
            child: back
                ? IconButton(
                    tooltip: 'Geri',
                    icon: const Icon(Icons.chevron_left, size: 30, color: AppColors.textSecondary),
                    onPressed: () => Navigator.of(context).maybePop(),
                  )
                : null,
          ),
          Expanded(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset('assets/logo.png', width: 30, height: 30),
                    const SizedBox(width: AppSpace.sm),
                    Text(title,
                        style: const TextStyle(
                            fontSize: 22, fontWeight: FontWeight.w700, letterSpacing: -0.3)),
                  ],
                ),
                const SizedBox(height: 2),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.location_on, size: 16, color: AppColors.muted),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(place,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SizedBox(
            width: 48,
            child: IconButton(
              tooltip: 'Nasıl kullanılır',
              icon: const Icon(Icons.help_outline, size: 26, color: AppColors.textSecondary),
              onPressed: () => _showHelp(context),
            ),
          ),
        ],
      ),
    );
  }
}

void _showHelp(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (_) => const SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(AppSpace.xl, 0, AppSpace.xl, AppSpace.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Nasıl kullanılır', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            SizedBox(height: AppSpace.md),
            _HelpLine(Icons.shield_outlined, 'Önce', 'Çantanı, aileni ve planını hazırla.'),
            _HelpLine(Icons.monitor_heart_outlined, 'Anında',
                'Tek dokunuşla durumunu bildir; ailen ve ekipler görür.'),
            _HelpLine(Icons.medical_services_outlined, 'Sonra',
                'Toplanma alanı, ilk yardım, ihtiyaç ve tehlike bildirimi.'),
            _HelpLine(Icons.warning_amber_rounded, 'Acil durum',
                'Giriş yapmadan da açılır. Hayati tehlikede önce 112\'yi ara.'),
          ],
        ),
      ),
    ),
  );
}

class _HelpLine extends StatelessWidget {
  const _HelpLine(this.icon, this.title, this.text);

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.icon, size: 24),
          const SizedBox(width: AppSpace.md),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: '$title: ', style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: text),
              ]),
              style: const TextStyle(fontSize: 15, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
