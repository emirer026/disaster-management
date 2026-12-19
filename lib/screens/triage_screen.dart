import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// 1) Olay esnasında canlı triaj.
/// Basitleştirilmiş START yöntemine göre soru soru ilerler,
/// sonucu AFAD paneline gönderir (şimdilik demo).
class TriageScreen extends StatefulWidget {
  const TriageScreen({super.key});

  @override
  State<TriageScreen> createState() => _TriageScreenState();
}

class _TriageQuestion {
  const _TriageQuestion(this.text, this.hint, this.onYes, this.onNo);
  final String text;
  final String hint;

  /// Cevap evetse gidilecek adım: soru numarası ya da sonuç.
  final Object onYes;
  final Object onNo;
}

class _TriageScreenState extends State<TriageScreen> {
  static const List<_TriageQuestion> _questions = [
    _TriageQuestion('Yaralı yürüyebiliyor mu?',
        'Kendi başına kalkıp yürüyebiliyorsa evet.', TriageLevel.green, 1),
    _TriageQuestion('Nefes alıyor mu?',
        'Nefes yoksa başını hafifçe geriye, çenesini yukarı kaldırıp tekrar bak.',
        2, TriageLevel.critical),
    _TriageQuestion('Dakikada 30\'dan hızlı mı nefes alıyor?',
        '10 saniyede 5\'ten fazla nefes, hızlı demektir.', TriageLevel.red, 3),
    _TriageQuestion('Bilekten nabız alınıyor mu?',
        'Bileğin başparmak tarafına iki parmakla hafifçe bastır.', 4,
        TriageLevel.red),
    _TriageQuestion('Basit komutlara uyuyor mu?',
        '"Elimi sık" de. Yapabiliyorsa evet.', TriageLevel.yellow,
        TriageLevel.red),
  ];

  int _step = 0;
  TriageLevel? _result;
  final List<String> _answers = [];

  void _answer(bool yes) {
    final question = _questions[_step];
    final next = yes ? question.onYes : question.onNo;
    setState(() {
      _answers.add('${question.text} ${yes ? 'Evet' : 'Hayır'}');
      if (next is int) {
        _step = next;
      } else {
        _result = next as TriageLevel;
      }
    });
  }

  void _restart() {
    setState(() {
      _step = 0;
      _result = null;
      _answers.clear();
    });
  }

  void _send() {
    final result = _result;
    if (result == null) return;
    appState.addTriage(
      TriageResult(level: result, createdAt: DateTime.now(), note: _answers.join(' / ')),
    );
    showMessage(context, 'Triaj sonucu AFAD paneline gönderildi (demo)');
    _restart();
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: const Text('Canlı triaj')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Panel(
            color: AppColors.warningSoft,
            child: Text(
              'Yaralının durumunu birkaç soruyla belirler, ekiplerin önce kime '
              'gideceğine yardım eder. Şüphede kalırsan 112\'yi ara.',
              style: TextStyle(fontSize: 15, height: 1.4),
            ),
          ),
          const SizedBox(height: 16),
          if (result == null) ...[
            Text(
              'Soru ${_step + 1}',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _questions[_step].text,
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 8),
            Text(
              _questions[_step].hint,
              style: const TextStyle(fontSize: 15, color: AppColors.muted),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () => _answer(true),
                    child: const Text('Evet'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _answer(false),
                    child: const Text('Hayır'),
                  ),
                ),
              ],
            ),
          ] else ...[
            Panel(
              color: result.color,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Sonuç',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  Text(
                    result.label,
                    style: const TextStyle(
                        color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _send,
              icon: const Icon(Icons.send),
              label: const Text('AFAD paneline gönder'),
            ),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: _restart, child: const Text('Baştan başla')),
          ],
          if (state.triageResults.isNotEmpty) ...[
            const SectionTitle('Gönderilen triajlar'),
            for (final item in state.triageResults)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                            color: item.level.color, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(item.level.label,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text(formatClock(item.createdAt),
                          style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
          ],
          const NoteText('Basitleştirilmiş START triaj yöntemi. Eğitimli kişiler için.'),
        ],
      ),
    );
  }
}
