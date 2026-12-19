import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

/// Deprem öncesi hazırlık uygulamaları.
/// Şimdilik taslak: içerikleri daha sonra detaylandırılacak.

/// Bilgilendirme simülasyonu: deprem anında ne yapılacağını adım adım dener.
class SimulationScreen extends StatelessWidget {
  const SimulationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const _DraftScreen(
      prepId: 'simulation',
      title: 'Deprem simülasyonu',
      description: 'Deprem anında ne yapacağını önceden dene. Panik anında '
          'vücudun ne yapacağını bilsin.',
      planned: [
        'Sesli ve titreşimli deprem anı canlandırması',
        'Çök, kapan, tutun adımlarını sırayla yapma',
        'Evindeki güvenli noktayı ve çıkış yolunu seçme',
        'Sonunda kısa bir değerlendirme',
      ],
    );
  }
}

class _DraftScreen extends StatelessWidget {
  const _DraftScreen({
    required this.prepId,
    required this.title,
    required this.description,
    required this.planned,
  });

  final String prepId;
  final String title;
  final String description;
  final List<String> planned;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final done = state.completedPrep.contains(prepId);
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Panel(
            child: Text(description, style: const TextStyle(fontSize: 16, height: 1.45)),
          ),
          const SectionTitle('Planlanan'),
          for (final item in planned) BulletLine(item),
          const SizedBox(height: 24),
          if (done)
            OutlinedButton.icon(
              onPressed: () => state.togglePrep(prepId),
              icon: const Icon(Icons.check_circle, color: AppColors.safe),
              label: const Text('Tamamlandı. Geri almak için dokun'),
            )
          else
            FilledButton(
              onPressed: () => state.togglePrep(prepId),
              child: const Text('Tamamladım (demo)'),
            ),
          const NoteText('Taslak ekran. İçeriği daha sonra detaylandırılacak.'),
        ],
      ),
    );
  }
}
