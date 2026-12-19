import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

enum _PlaceKind {
  gathering('Toplanma', Icons.groups),
  pharmacy('Eczane', Icons.local_pharmacy),
  hospital('Hastane', Icons.local_hospital);

  const _PlaceKind(this.label, this.icon);
  final String label;
  final IconData icon;
}

class _Place {
  const _Place(this.kind, this.name, this.address, this.meters);
  final _PlaceKind kind;
  final String name;
  final String address;
  final int meters;
}

/// Örnek veri. Gerçek uygulamada bu liste telefona önceden indirilir,
/// internet olmadan da açılır; mesafe GPS ile hesaplanır.
const List<_Place> _places = [
  _Place(_PlaceKind.gathering, 'Kent Parkı', 'Kampüs Cd.', 400),
  _Place(_PlaceKind.gathering, 'Üniversite Stadı', 'Esentepe', 1200),
  _Place(_PlaceKind.gathering, 'Millet Bahçesi', 'İstiklal', 1800),
  _Place(_PlaceKind.pharmacy, 'Güven Eczanesi', 'Kemalpaşa Cd. 12', 350),
  _Place(_PlaceKind.pharmacy, 'Şifa Eczanesi', 'Çark Cd. 40', 900),
  _Place(_PlaceKind.pharmacy, 'Nöbetçi: Merkez Eczanesi', 'Atatürk Blv. 7', 1500),
  _Place(_PlaceKind.hospital, 'Devlet Hastanesi', 'Korucuk', 2600),
  _Place(_PlaceKind.hospital, 'Acil sağlık noktası (çadır)', 'Kent Parkı yanı', 450),
];

/// Toplanma alanı, eczane ve hastane, internet olmadan da.
class NearbyScreen extends StatefulWidget {
  const NearbyScreen({super.key});

  @override
  State<NearbyScreen> createState() => _NearbyScreenState();
}

class _NearbyScreenState extends State<NearbyScreen> {
  _PlaceKind _kind = _PlaceKind.gathering;

  String _distance(int meters) =>
      meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

  @override
  Widget build(BuildContext context) {
    final list = _places.where((p) => p.kind == _kind).toList()
      ..sort((a, b) => a.meters.compareTo(b.meters));
    return Scaffold(
      appBar: AppBar(title: const Text('Yakınımdakiler')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Row(
            children: [
              Tag('İnternetsiz çalışır'),
              SizedBox(width: 8),
              Expanded(
                child: Text('Liste telefonda saklı.',
                    style: TextStyle(color: AppColors.muted)),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<_PlaceKind>(
            segments: [
              for (final k in _PlaceKind.values)
                ButtonSegment(value: k, label: Text(k.label), icon: Icon(k.icon)),
            ],
            selected: {_kind},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _kind = s.first),
          ),
          const SizedBox(height: 14),
          for (final p in list)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: Row(
                  children: [
                    Icon(p.kind.icon, color: AppColors.text),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(p.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(p.address, style: const TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(_distance(p.meters),
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('yürüyerek ${(p.meters / 80).ceil()} dk',
                            style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const NoteText('Yerler ve mesafeler örnektir.'),
        ],
      ),
    );
  }
}
