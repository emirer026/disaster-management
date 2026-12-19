import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

class _Equipment {
  const _Equipment(this.name, this.count, this.icon);
  final String name;
  final int count;
  final IconData icon;
}

class _AreaEquipment {
  const _AreaEquipment(this.area, this.distance, this.lastChecked, this.items);
  final String area;
  final String distance;
  final String lastChecked;
  final List<_Equipment> items;
}

/// Örnek veri.
const List<_AreaEquipment> _areas = [
  _AreaEquipment('Kent Parkı', '400 m', '2 Aralık', [
    _Equipment('Defibrilatör (OED)', 1, Icons.favorite),
    _Equipment('İlk yardım dolabı', 2, Icons.medical_services),
    _Equipment('Battaniye', 120, Icons.hotel),
    _Equipment('İçme suyu (koli)', 60, Icons.water_drop),
    _Equipment('Jeneratör', 1, Icons.bolt),
  ]),
  _AreaEquipment('Üniversite Stadı', '1,2 km', '28 Kasım', [
    _Equipment('Defibrilatör (OED)', 2, Icons.favorite),
    _Equipment('Sedye', 6, Icons.airline_seat_flat),
    _Equipment('Çadır', 40, Icons.home),
    _Equipment('Battaniye', 300, Icons.hotel),
    _Equipment('Aydınlatma', 10, Icons.lightbulb),
  ]),
  _AreaEquipment('Millet Bahçesi', '1,8 km', '15 Kasım', [
    _Equipment('İlk yardım dolabı', 1, Icons.medical_services),
    _Equipment('Kanama kontrol kiti', 3, Icons.healing),
    _Equipment('İçme suyu (koli)', 40, Icons.water_drop),
  ]),
];

/// Toplanma alanlarındaki acil durum ekipmanlarının bilgisi.
class EquipmentScreen extends StatelessWidget {
  const EquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Toplanma alanı ekipmanları')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          for (final area in _areas)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(area.area,
                              style: const TextStyle(
                                  fontSize: 19, fontWeight: FontWeight.w800)),
                        ),
                        Tag(area.distance),
                      ],
                    ),
                    Text('Son kontrol: ${area.lastChecked}',
                        style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                    const Divider(height: 20),
                    for (final item in area.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Icon(item.icon, color: AppColors.text, size: 22),
                            const SizedBox(width: 12),
                            Expanded(child: Text(item.name)),
                            Text('${item.count}',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          const NoteText('Alanlar ve sayılar örnektir.'),
        ],
      ),
    );
  }
}
