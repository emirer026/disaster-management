import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

enum Season {
  autumn('Sonbahar', Icons.umbrella, 'Yağmurlar geliyor',
      'Oluk ve giderlerini temizle, sel çantanı gözden geçir.', [
    'Çatı oluklarını ve gider ızgaralarını temizle',
    'Sel çantasını kontrol et (su, fener, pil, belgeler)',
    'Bodrumdaki değerli eşyaları yükseğe kaldır',
    'Evine en yakın yüksek toplanma alanını öğren',
  ]),
  winter('Kış', Icons.ac_unit, 'Kar ve don uyarısı',
      'Aracında zincir ve termal battaniye bulundur.', [
    'Araca zincir, termal battaniye, el feneri koy',
    'Su sayacını ve açıktaki boruları donmaya karşı yalıt',
    'Soba ve şofben için karbonmonoksit dedektörü tak',
    'Yaşlı komşularını kontrol et',
  ]),
  spring('İlkbahar', Icons.water_drop, 'Kar erimesi ve sağanak',
      'Dere kenarlarında taşkın riskine dikkat et.', [
    'Dere yataklarına yakın yerlerde dikkatli ol',
    'Afet çantasındaki son kullanma tarihlerini kontrol et',
    'Aile buluşma noktasını birlikte tekrar edin',
  ]),
  summer('Yaz', Icons.wb_sunny, 'Yangın sezonu açıldı',
      'Ormanlık alanlarda ateş yakma, cam ve izmarit bırakma.', [
    'Ormanlık alanda ateş yakma, mangal yapma',
    'Cam şişe ve izmarit bırakma',
    'Aşırı sıcakta bol su iç, öğle saatlerinde dışarı çıkma',
    'Yangın görürsen hemen 112\'yi ara',
  ]);

  const Season(this.label, this.icon, this.headline, this.message, this.checklist);
  final String label;
  final IconData icon;
  final String headline;
  final String message;
  final List<String> checklist;

  static Season fromDate(DateTime date) {
    final m = date.month;
    if (m >= 9 && m <= 11) return Season.autumn;
    if (m == 12 || m <= 2) return Season.winter;
    if (m >= 3 && m <= 5) return Season.spring;
    return Season.summer;
  }
}

/// Ana ekranda "Önce" bölümünün üstünde görünen mevsim uyarısı.
class SeasonBanner extends StatelessWidget {
  const SeasonBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final season = Season.fromDate(DateTime.now());
    return Material(
      color: AppColors.warningSoft,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const SeasonalScreen())),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Icon(season.icon, color: AppColors.warning, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${season.label}: ${season.headline}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    Text(season.message, style: const TextStyle(fontSize: 14)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

/// Mevsimsel hazırlık listesi.
class SeasonalScreen extends StatefulWidget {
  const SeasonalScreen({super.key});

  @override
  State<SeasonalScreen> createState() => _SeasonalScreenState();
}

class _SeasonalScreenState extends State<SeasonalScreen> {
  @override
  Widget build(BuildContext context) {
    final current = Season.fromDate(DateTime.now());
    final state = AppScope.of(context);
    final ordered = [current, ...Season.values.where((s) => s != current)];
    return Scaffold(
      appBar: AppBar(title: const Text('Mevsimsel hazırlık')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final s in ordered)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                color: s == current ? AppColors.surface : const Color(0xFFF1F3F4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(s.icon, color: AppColors.text),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(s.label,
                              style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                        ),
                        if (s == current)
                          const Tag('Şimdi', color: Colors.white, background: AppColors.text),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(s.headline, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    for (final item in s.checklist)
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        title: Text(item, style: const TextStyle(fontSize: 15)),
                        value: state.seasonalDone.contains(item),
                        onChanged: (_) => state.toggleSeasonal(item),
                      ),
                  ],
                ),
              ),
            ),
          const NoteText('Gerçek uygulamada mevsim başında bildirim olarak da gelir.'),
        ],
      ),
    );
  }
}
