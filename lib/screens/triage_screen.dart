import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'first_aid_screen.dart';
import 'responders_screen.dart';

/// Canlı triaj: birden fazla yaralı olduğunda kime önce müdahale edileceğini
/// belirler. START yöntemine göre basitleştirilmiştir, eğitimin yerine geçmez.

const Map<TriageLevel, List<String>> _actions = {
  TriageLevel.red: [
    'Ciddi kanama varsa temiz bir bezle sıkıca bastır.',
    'Hava yolunu açık tut; kusuyorsa yan yatır.',
    'Üşümemesi için üstünü ört, yanından ayrılma.',
    'En yakın müdahaleciyi çağır ve ekiplere öncelikli bildir.',
  ],
  TriageLevel.critical: [
    '112\'yi ara ya da birine arat.',
    'Eğitimliysen kalp masajına (KPR) başla.',
    'Değilsen KPR becerili en yakın gönüllüyü çağır.',
  ],
  TriageLevel.yellow: [
    'Olduğu yerde rahat bir pozisyonda beklet.',
    'Kanamasını ve bilincini birkaç dakikada bir kontrol et.',
    'Kötüleşirse yeniden değerlendir.',
  ],
  TriageLevel.green: [
    'Güvenli toplanma alanına yönlendir.',
    'Küçük yaralarını temizleyip ört.',
    'Durumu iyiyse başkalarına yardım etmesini iste.',
  ],
};

// ---------------------------------------------------------------------------
// Yaralı listesi
// ---------------------------------------------------------------------------

class TriageScreen extends StatelessWidget {
  const TriageScreen({super.key});

  Future<void> _newCasualty(BuildContext context) async {
    final result = await Navigator.of(context).push<_Assessment>(
      MaterialPageRoute(builder: (_) => const TriageAssessScreen()),
    );
    if (result == null) return;
    final number = appState.triageResults.length + 1;
    appState.addTriage(TriageResult(
      id: appState.nextId(),
      number: number,
      level: result.level,
      createdAt: DateTime.now(),
      note: result.note,
    ));
    if (context.mounted) {
      showMessage(context, 'Yaralı $number kaydedildi: ${result.level.label}');
    }
  }

  Future<void> _reassess(BuildContext context, TriageResult casualty) async {
    final result = await Navigator.of(context).push<_Assessment>(
      MaterialPageRoute(
        builder: (_) => TriageAssessScreen(number: casualty.number, initialNote: casualty.note),
      ),
    );
    if (result == null) return;
    appState.reassessTriage(casualty, result.level, result.note);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final casualties = List.of(state.triageResults)
      ..sort((a, b) {
        final byPriority = a.level.priority.compareTo(b.level.priority);
        return byPriority != 0 ? byPriority : a.number.compareTo(b.number);
      });
    int count(TriageLevel level) => casualties.where((c) => c.level == level).length;

    return Scaffold(
      appBar: AppBar(title: const Text('Canlı triaj')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Panel(
            color: AppColors.warningSoft,
            child: Text(
              'Birden fazla yaralı varsa önce yürüyebilenleri güvenli alana gönder. '
              'Sonra kalanları tek tek değerlendir; her birine 30 saniyeden fazla ayırma.',
              style: TextStyle(fontSize: 15, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final level in [
                TriageLevel.red,
                TriageLevel.critical,
                TriageLevel.yellow,
                TriageLevel.green,
              ]) ...[
                Expanded(child: _CountBox(level: level, count: count(level))),
                if (level != TriageLevel.green) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emergency,
              minimumSize: const Size.fromHeight(60),
            ),
            onPressed: () => _newCasualty(context),
            icon: const Icon(Icons.person_add),
            label: const Text('Yeni yaralı değerlendir'),
          ),
          const SectionTitle('Yaralılar (önceliğe göre)'),
          if (casualties.isEmpty)
            const Panel(
              child: Text('Henüz yaralı yok. Yukarıdaki düğmeyle ilk yaralıyı değerlendir.',
                  style: TextStyle(color: AppColors.muted)),
            ),
          for (final c in casualties)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _CasualtyCard(
                casualty: c,
                onReassess: () => _reassess(context, c),
              ),
            ),
          const NoteText('START yöntemine göre basitleştirildi; eğitimin yerine geçmez. '
              'Kayıtlar AFAD ekiplerine iletilir (demo).'),
        ],
      ),
    );
  }
}

class _CountBox extends StatelessWidget {
  const _CountBox({required this.level, required this.count});

  final TriageLevel level;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: level.color,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text('$count',
              style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w900)),
          Text(level.label,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white, fontSize: 12.5, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _CasualtyCard extends StatelessWidget {
  const _CasualtyCard({required this.casualty, required this.onReassess});

  final TriageResult casualty;
  final VoidCallback onReassess;

  @override
  Widget build(BuildContext context) {
    final c = casualty;
    final reassessed = c.reassessedAt;
    final urgent = c.level == TriageLevel.red || c.level == TriageLevel.critical;
    final done = c.status == CareStatus.handedOver;
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 8, color: c.level.color),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Yaralı ${c.number} · ${c.level.label}',
                            style: TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w900, color: c.level.color),
                          ),
                        ),
                        Tag(
                          c.status.label,
                          color: done ? AppColors.safe : AppColors.text,
                          background: done ? AppColors.safeSoft : AppColors.track,
                        ),
                      ],
                    ),
                    Text(c.level.subtitle, style: const TextStyle(color: AppColors.muted)),
                    if (c.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(c.note, style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      reassessed == null
                          ? 'Değerlendirme: ${formatClock(c.createdAt)}'
                          : 'Değerlendirme: ${formatClock(c.createdAt)}, '
                              'yeniden: ${formatClock(reassessed)}',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      children: [
                        TextButton(onPressed: onReassess, child: const Text('Yeniden değerlendir')),
                        if (!done)
                          TextButton(
                            onPressed: () => appState.advanceTriageStatus(c),
                            child: Text(c.status == CareStatus.waiting
                                ? 'Müdahale edildi'
                                : 'Ekibe teslim edildi'),
                          ),
                        if (urgent && !done)
                          TextButton(
                            style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
                            onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute(builder: (_) => const ResponderCallScreen())),
                            child: const Text('Müdahaleci çağır'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Değerlendirme (soru soru)
// ---------------------------------------------------------------------------

class _Assessment {
  const _Assessment(this.level, this.note);
  final TriageLevel level;
  final String note;
}

enum _Q { walk, breathing, airway, rate, pulse, commands }

class _Question {
  const _Question(this.text, this.how, this.icon, this.onYes, this.onNo);

  final String text;
  final String how;
  final IconData icon;

  /// Cevaba göre sonraki soru (_Q) ya da sonuç (TriageLevel).
  final Object onYes;
  final Object onNo;
}

const Map<_Q, _Question> _questions = {
  _Q.walk: _Question(
    'Yürüyebiliyor mu?',
    '"Yürüyebilen herkes şu ağacın yanına gelsin" diye seslen. Kendi başına yürüyebiliyorsa evet.',
    Icons.directions_walk,
    TriageLevel.green,
    _Q.breathing,
  ),
  _Q.breathing: _Question(
    'Nefes alıyor mu?',
    'Göğsünün inip kalktığına bak, nefesini dinle, yanağında hisset. En fazla 10 saniye.',
    Icons.air,
    _Q.rate,
    _Q.airway,
  ),
  _Q.airway: _Question(
    'Hava yolunu aç. Şimdi nefes alıyor mu?',
    'Bir elinle alnından tutup başını hafifçe geriye eğ, diğer elinle çenesini kaldır.',
    Icons.face,
    TriageLevel.red,
    TriageLevel.critical,
  ),
  _Q.rate: _Question(
    'Dakikada 30\'dan hızlı mı nefes alıyor?',
    '10 saniye boyunca nefesini say. 5\'ten fazlaysa evet.',
    Icons.speed,
    TriageLevel.red,
    _Q.pulse,
  ),
  _Q.pulse: _Question(
    'Bilek nabzı hissediliyor mu?',
    'Başparmak tarafında bileğin iç yüzüne iki parmağını koy. Bulamazsan tırnağına bas: '
        'rengi 2 saniyede geri gelmiyorsa hayır.',
    Icons.favorite_border,
    _Q.commands,
    TriageLevel.red,
  ),
  _Q.commands: _Question(
    'Basit bir komuta uyuyor mu?',
    '"Elimi sık" ya da "gözlerini aç" de. Söyleneni yapıyorsa evet.',
    Icons.record_voice_over,
    TriageLevel.yellow,
    TriageLevel.red,
  ),
};

class TriageAssessScreen extends StatefulWidget {
  const TriageAssessScreen({super.key, this.number, this.initialNote = ''});

  /// Yeniden değerlendirmede yaralının numarası.
  final int? number;
  final String initialNote;

  @override
  State<TriageAssessScreen> createState() => _TriageAssessScreenState();
}

class _TriageAssessScreenState extends State<TriageAssessScreen> {
  final List<_Q> _history = [_Q.walk];
  TriageLevel? _result;
  late final TextEditingController _note = TextEditingController(text: widget.initialNote);
  bool _reported = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _answer(bool yes) {
    final next = yes ? _questions[_history.last]!.onYes : _questions[_history.last]!.onNo;
    setState(() {
      if (next is _Q) {
        _history.add(next);
      } else if (next is TriageLevel) {
        _result = next;
      }
    });
  }

  void _back() {
    setState(() {
      if (_result != null) {
        _result = null;
      } else if (_history.length > 1) {
        _history.removeLast();
      }
    });
  }

  void _restart() {
    setState(() {
      _history
        ..clear()
        ..add(_Q.walk);
      _result = null;
      _reported = false;
    });
  }

  void _reportToAfad() {
    final reports = quickReports[appState.disaster] ?? const <QuickReport>[];
    final injured = reports.where((r) => r.id == 'injured').toList();
    if (injured.isEmpty) return;
    appState.sendReport(injured.first);
    setState(() => _reported = true);
    showMessage(context, 'Acil yaralı bildirimi AFAD\'a gönderildi (demo)');
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.number == null ? 'Yaralıyı değerlendir' : 'Yaralı ${widget.number}';
    final result = _result;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: result == null ? _questionView() : _resultView(result),
      ),
    );
  }

  List<Widget> _questionView() {
    final q = _questions[_history.last]!;
    return [
      Row(
        children: [
          Text('Soru ${_history.length}',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          const SizedBox(width: 12),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _history.length / 5,
                minHeight: 6,
                color: AppColors.emergency,
                backgroundColor: AppColors.track,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 28),
      Center(
        child: Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: AppColors.emergencySoft, shape: BoxShape.circle),
          child: Icon(q.icon, size: 48, color: AppColors.emergency),
        ),
      ),
      const SizedBox(height: 20),
      Text(q.text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.2)),
      const SizedBox(height: 16),
      Panel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: AppColors.info),
            const SizedBox(width: 10),
            Expanded(child: Text(q.how, style: const TextStyle(fontSize: 15, height: 1.4))),
          ],
        ),
      ),
      const SizedBox(height: 24),
      Row(
        children: [
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              onPressed: () => _answer(false),
              child: const Text('Hayır', style: TextStyle(fontSize: 20)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(68)),
              onPressed: () => _answer(true),
              child: const Text('Evet', style: TextStyle(fontSize: 20)),
            ),
          ),
        ],
      ),
      if (_history.length > 1) ...[
        const SizedBox(height: 12),
        Center(
          child: TextButton.icon(
            onPressed: _back,
            icon: const Icon(Icons.arrow_back),
            label: const Text('Önceki soru'),
          ),
        ),
      ],
    ];
  }

  List<Widget> _resultView(TriageLevel level) {
    final urgent = level == TriageLevel.red || level == TriageLevel.critical;
    return [
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: level.color, borderRadius: BorderRadius.circular(20)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(level.label,
                style: const TextStyle(color: Colors.white, fontSize: 34, fontWeight: FontWeight.w900)),
            Text(level.subtitle, style: const TextStyle(color: Colors.white, fontSize: 16)),
          ],
        ),
      ),
      const SectionTitle('Şimdi ne yapmalı?'),
      Panel(
        child: Column(
          children: [for (final a in _actions[level]!) BulletLine(a)],
        ),
      ),
      if (urgent) ...[
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const ResponderCallScreen())),
          icon: const Icon(Icons.directions_run),
          label: const Text('En yakın müdahaleciyi çağır'),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _reported ? null : _reportToAfad,
          icon: Icon(_reported ? Icons.check : Icons.campaign),
          label: Text(_reported ? 'AFAD\'a bildirildi' : 'AFAD\'a acil yaralı bildir'),
        ),
      ],
      if (level != TriageLevel.green) ...[
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const FirstAidScreen())),
          icon: const Icon(Icons.healing),
          label: const Text('İlk yardım asistanı'),
        ),
      ],
      const SectionTitle('Yaralıyı tanımla'),
      TextField(
        controller: _note,
        maxLines: 2,
        decoration: const InputDecoration(
          hintText: 'Örneğin "mavi montlu kadın, 2. kat merdiven"',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 18),
      FilledButton(
        onPressed: () => Navigator.of(context).pop(_Assessment(level, _note.text.trim())),
        child: Text(widget.number == null ? 'Kaydet ve sonraki yaralıya geç' : 'Kaydet'),
      ),
      const SizedBox(height: 8),
      Row(
        children: [
          Expanded(child: TextButton(onPressed: _back, child: const Text('Son cevabı değiştir'))),
          Expanded(child: TextButton(onPressed: _restart, child: const Text('Baştan değerlendir'))),
        ],
      ),
    ];
  }
}
