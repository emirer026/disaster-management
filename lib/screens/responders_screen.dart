import 'dart:async';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

class _Responder {
  const _Responder(this.name, this.skill, this.distanceMeters);
  final String name;
  final String skill;
  final int distanceMeters;

  int get walkMinutes => (distanceMeters / 80).ceil();
}

/// Örnek veri: yakındaki eğitimli gönüllüler.
const List<_Responder> _nearbyResponders = [
  _Responder('Ayşe K.', 'İlk yardım eğitimli', 180),
  _Responder('Mehmet T.', 'Hemşire', 320),
  _Responder('Zeynep A.', 'KPR eğitimli', 450),
  _Responder('Can B.', 'Arama kurtarma gönüllüsü', 700),
];

/// 2) En yakın müdahaleciyi saniyeler içinde yönlendirme.
class ResponderCallScreen extends StatefulWidget {
  const ResponderCallScreen({super.key});

  @override
  State<ResponderCallScreen> createState() => _ResponderCallScreenState();
}

class _ResponderCallScreenState extends State<ResponderCallScreen> {
  bool _calling = false;
  _Responder? _accepted;
  Timer? _timer;

  void _call() {
    setState(() {
      _calling = true;
      _accepted = null;
    });
    // Demo: 2 saniye sonra en yakın gönüllü kabul ediyor.
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        _calling = false;
        _accepted = _nearbyResponders.first;
      });
    });
  }

  void _cancel() {
    _timer?.cancel();
    setState(() {
      _calling = false;
      _accepted = null;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final accepted = _accepted;
    return Scaffold(
      appBar: AppBar(title: const Text('En yakın müdahaleci')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (accepted != null)
            Panel(
              color: AppColors.safeSoft,
              child: Row(
                children: [
                  const Icon(Icons.directions_run, color: AppColors.safe, size: 36),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${accepted.name} yola çıktı',
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.w800)),
                        Text(
                            '${accepted.skill}, yaklaşık ${accepted.walkMinutes} dakikada yanında',
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emergency,
                minimumSize: const Size.fromHeight(64),
              ),
              onPressed: _calling ? null : _call,
              icon: _calling
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 3, color: Colors.white),
                    )
                  : const Icon(Icons.notifications_active),
              label: Text(_calling ? 'En yakın gönüllüler aranıyor...' : 'Yakındaki müdahaleciyi çağır'),
            ),
          if (_calling || accepted != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _cancel, child: const Text('Çağrıyı iptal et')),
          ],
          const SectionTitle('Yakındaki eğitimli gönüllüler'),
          for (final r in _nearbyResponders)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: Row(
                  children: [
                    const Icon(Icons.person_pin_circle, color: AppColors.text),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                          Text(r.skill, style: const TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                    Text('${r.distanceMeters} m',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          const NoteText('Kişiler ve mesafeler örnektir. Ciddi durumda önce 112\'yi ara.'),
        ],
      ),
    );
  }
}

/// Harekete geçmeye hazır eğitimli müdahalecilerden oluşan topluluk.
class VolunteerScreen extends StatelessWidget {
  const VolunteerScreen({super.key});

  static const List<String> skills = [
    'İlk yardım',
    'KPR (kalp masajı)',
    'Arama kurtarma',
    'Sağlık çalışanı',
    'Tercüman',
    'Ehliyetli sürücü',
  ];

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Gönüllü müdahaleci ol')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Panel(
            child: Text(
              'Yakınında biri yardım isteyince sana haber verelim. Eğitimin '
              'varsa saniyeler içinde ilk ulaşan sen olabilirsin.',
              style: TextStyle(fontSize: 16, height: 1.4),
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Gönüllü müdahaleciyim',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Yakınımdaki çağrılar bana gelsin'),
              value: state.isVolunteer,
              onChanged: state.setVolunteer,
            ),
          ),
          const SectionTitle('Becerilerin'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final skill in skills)
                FilterChip(
                  label: Text(skill),
                  selected: state.volunteerSkills.contains(skill),
                  onSelected: (_) => state.toggleSkill(skill),
                ),
            ],
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => showMessage(context, 'Belge yükleme henüz hazır değil'),
            icon: const Icon(Icons.file_upload),
            label: const Text('Sertifika yükle'),
          ),
          const NoteText('Gerçek uygulamada sertifikalar doğrulandıktan sonra çağrı gelir.'),
        ],
      ),
    );
  }
}
