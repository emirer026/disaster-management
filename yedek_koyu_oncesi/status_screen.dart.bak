import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

class _StatusOption {
  const _StatusOption(this.title, this.subtitle, this.icon, this.color, this.filled);
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool filled;
}

const Map<Disaster, List<_StatusOption>> _options = {
  Disaster.earthquake: [
    _StatusOption('Binadan çıktım', 'Güvendeyim', Icons.check, AppColors.safe, true),
    _StatusOption('Enkaz altındayım', 'Konumun ekiplere gider', Icons.warning_amber_rounded,
        AppColors.emergency, true),
    _StatusOption('Yaralıyım', '', Icons.healing, AppColors.emergency, false),
    _StatusOption('Yakınıma ulaşamıyorum', '', Icons.phone_missed, AppColors.text, false),
  ],
  Disaster.flood: [
    _StatusOption('Güvendeyim', 'Yüksek bir yerdeyim', Icons.check, AppColors.safe, true),
    _StatusOption('Suyla mahsur kaldım', 'Konumun ekiplere gider', Icons.warning_amber_rounded,
        AppColors.emergency, true),
    _StatusOption('Yaralıyım', '', Icons.healing, AppColors.emergency, false),
    _StatusOption('Yakınıma ulaşamıyorum', '', Icons.phone_missed, AppColors.text, false),
  ],
  Disaster.fire: [
    _StatusOption('Güvendeyim', 'Yangından uzaktayım', Icons.check, AppColors.safe, true),
    _StatusOption('Yangının içinde kaldım', 'Konumun ekiplere gider',
        Icons.warning_amber_rounded, AppColors.emergency, true),
    _StatusOption('Dumandan etkilendim', '', Icons.healing, AppColors.emergency, false),
    _StatusOption('Yakınıma ulaşamıyorum', '', Icons.phone_missed, AppColors.text, false),
  ],
};

/// Alttaki kırmızı "Acil durum" düğmesinin açtığı ekran.
class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final options = _options[state.disaster] ?? const <_StatusOption>[];
    return Scaffold(
      appBar: AppBar(title: Text('Acil durum: ${state.disaster.label}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final o in options)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Material(
                color: o.filled ? o.color : AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: o.filled ? BorderSide.none : BorderSide(color: o.color, width: 2.5),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => showMessage(
                      context, '"${o.title}" bildirimin AFAD ekibine ve ailene gitti (demo)'),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 68),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      child: Row(
                        children: [
                          Icon(o.icon, size: 32, color: o.filled ? Colors.white : o.color),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(o.title,
                                    style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        color: o.filled ? Colors.white : o.color)),
                                if (o.subtitle.isNotEmpty)
                                  Text(o.subtitle,
                                      style: TextStyle(
                                          color: o.filled ? Colors.white : AppColors.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
            icon: const Icon(Icons.phone),
            label: const Text('112\'yi ara'),
          ),
          const NoteText('Afet türünü ana ekranın üstünden değiştirebilirsin.'),
        ],
      ),
    );
  }
}
