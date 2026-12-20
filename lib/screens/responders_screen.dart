import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';
import 'first_aid_screen.dart';

/// En yakın müdahaleci: ne olduğunu seç, uygun beceriye sahip en yakın
/// gönüllü saniyeler içinde yönlendirilsin. Gönüllüler ve mesafeler örnektir.

class _NeedType {
  const _NeedType(this.label, this.icon, this.skill, this.tip);

  final String label;
  final IconData icon;

  /// Bu durum için aranan beceri.
  final String skill;

  /// Gönüllü gelene kadar yapılabilecek kısa öneri.
  final String tip;
}

const List<_NeedType> _needTypes = [
  _NeedType('Bilinç kaybı, nefes yok', Icons.favorite, 'KPR (kalp masajı)',
      'Omuzlarından sarsıp seslen. Nefes almıyorsa ve eğitimliysen kalp masajına başla.'),
  _NeedType('Kanama', Icons.healing, 'İlk yardım',
      'Temiz bir bezle yaranın üstüne sıkıca bastır ve bırakma.'),
  _NeedType('Kırık ya da düşme', Icons.accessibility_new, 'İlk yardım',
      'Yaralı bölgeyi hareket ettirme, bulduğun gibi iki yanından destekle.'),
  _NeedType('Enkaz altında biri var', Icons.search, 'Arama kurtarma',
      'Enkaza girme. Sesin geldiği yeri aklında tut ve gelen kişiye tarif et.'),
  _NeedType('Panik ya da şok', Icons.psychology, 'Psikolojik destek',
      'Kişiyle sakin konuş, yavaş ve derin nefes almasına yardım et.'),
];

class _Responder {
  const _Responder(this.name, this.role, this.skills, this.verified, this.meters);

  final String name;
  final String role;
  final List<String> skills;

  /// Belgesi doğrulanmış mı?
  final bool verified;
  final int meters;

  /// Yürüyerek dakikada yaklaşık 80 metre.
  int get walkSeconds => (meters * 60 / 80).round();
  String get initials => name.isEmpty ? '?' : name.substring(0, 1);
}

/// Örnek veri: yakındaki müsait gönüllüler.
const List<_Responder> _responders = [
  _Responder('Ayşe K.', 'Hemşire', ['İlk yardım', 'KPR (kalp masajı)'], true, 180),
  _Responder('Mehmet T.', 'İlk yardım eğitimli', ['İlk yardım'], true, 320),
  _Responder('Zeynep A.', 'Arama kurtarma gönüllüsü', ['Arama kurtarma', 'İlk yardım'], true, 450),
  _Responder('Can B.', 'Psikolojik danışman', ['Psikolojik destek'], false, 700),
  _Responder('Elif D.', 'KPR eğitimli', ['KPR (kalp masajı)'], true, 950),
];

enum _Stage { choose, searching, onTheWay, arrived }

String _distanceText(int meters) =>
    meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';

String _durationText(int seconds) {
  final m = seconds ~/ 60;
  final s = seconds % 60;
  if (m == 0) return '$s sn';
  return '$m dk $s sn';
}

class ResponderCallScreen extends StatefulWidget {
  const ResponderCallScreen({super.key});

  @override
  State<ResponderCallScreen> createState() => _ResponderCallScreenState();
}

class _ResponderCallScreenState extends State<ResponderCallScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  final TextEditingController _note = TextEditingController();
  _Stage _stage = _Stage.choose;
  _NeedType? _need;
  _Responder? _responder;
  Timer? _timer;
  int _elapsed = 0;
  int _remaining = 0;
  int _total = 1;

  @override
  void dispose() {
    _timer?.cancel();
    _pulse.dispose();
    _note.dispose();
    super.dispose();
  }

  List<_Responder> _matching(_NeedType need) {
    final list = _responders.where((r) => r.skills.contains(need.skill)).toList()
      ..sort((a, b) => a.meters.compareTo(b.meters));
    return list;
  }

  void _call() {
    final need = _need;
    if (need == null) {
      showMessage(context, 'Önce ne olduğunu seç');
      return;
    }
    _timer?.cancel();
    setState(() {
      _stage = _Stage.searching;
      _elapsed = 0;
    });
    // Demo: 3 saniye sonra en yakın uygun gönüllü kabul ediyor.
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _elapsed++);
      if (_elapsed >= 3) {
        t.cancel();
        final matching = _matching(need);
        final responder = matching.isNotEmpty
            ? matching.first
            : (List.of(_responders)..sort((a, b) => a.meters.compareTo(b.meters))).first;
        _startJourney(responder);
      }
    });
  }

  void _startJourney(_Responder responder) {
    _timer?.cancel();
    setState(() {
      _responder = responder;
      _stage = _Stage.onTheWay;
      _total = max(responder.walkSeconds, 1);
      _remaining = _total;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return;
      setState(() => _remaining = max(_remaining - 1, 0));
      if (_remaining == 0) {
        t.cancel();
        setState(() => _stage = _Stage.arrived);
      }
    });
  }

  void _arrived() {
    _timer?.cancel();
    setState(() => _stage = _Stage.arrived);
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _stage = _Stage.choose;
      _responder = null;
      _need = null;
      _note.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('En yakın müdahaleci')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: switch (_stage) {
          _Stage.choose => _chooseView(),
          _Stage.searching => _searchingView(),
          _Stage.onTheWay => _onTheWayView(),
          _Stage.arrived => _arrivedView(),
        },
      ),
    );
  }

  // -------------------------------------------------------------------------
  // 1) Ne oldu?
  // -------------------------------------------------------------------------

  List<Widget> _chooseView() {
    return [
      Panel(
        color: AppColors.emergencySoft,
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: AppColors.emergency),
            const SizedBox(width: 12),
            const Expanded(
              child: Text('Hayati tehlike varsa önce 112\'yi ara.',
                  style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: () => showMessage(context, 'Demo: arama yapılmaz. Uygulamada 112 aranır.'),
              child: const Text('112\'yi ara'),
            ),
          ],
        ),
      ),
      const SectionTitle('Ne oldu?'),
      for (final need in _needTypes)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _NeedTile(
            need: need,
            selected: _need == need,
            nearby: _matching(need).length,
            onTap: () => setState(() => _need = need),
          ),
        ),
      const SizedBox(height: 8),
      TextField(
        controller: _note,
        maxLines: 2,
        decoration: const InputDecoration(
          hintText: 'Kısa not: örneğin "3. kat, merdiven yanında"',
          border: OutlineInputBorder(),
        ),
      ),
      const SizedBox(height: 12),
      const Row(
        children: [
          Icon(Icons.my_location, size: 18, color: AppColors.muted),
          SizedBox(width: 8),
          Expanded(
            child: Text('Konumun gönüllüyle paylaşılır.',
                style: TextStyle(color: AppColors.muted)),
          ),
        ],
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.emergency,
          minimumSize: const Size.fromHeight(64),
        ),
        onPressed: _call,
        icon: const Icon(Icons.notifications_active),
        label: const Text('En yakın müdahaleciyi çağır'),
      ),
      const SectionTitle('Yakınındaki müsait gönüllüler'),
      for (final r in _responders)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ResponderTile(responder: r, highlight: _need != null && r.skills.contains(_need!.skill)),
        ),
      const NoteText('Gönüllüler, belgeler ve mesafeler örnektir (demo).'),
    ];
  }

  // -------------------------------------------------------------------------
  // 2) Aranıyor
  // -------------------------------------------------------------------------

  List<Widget> _searchingView() {
    final need = _need!;
    final matching = _matching(need);
    return [
      const SizedBox(height: 12),
      SizedBox(
        height: 220,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, _) => CustomPaint(
            painter: _PulsePainter(_pulse.value),
            child: const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.emergency,
                child: Icon(Icons.notifications_active, color: Colors.white, size: 34),
              ),
            ),
          ),
        ),
      ),
      Text(
        'En yakın gönüllüler aranıyor',
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 8),
      Text(
        '${matching.isEmpty ? _responders.length : matching.length} gönüllüye haber gitti · $_elapsed sn',
        textAlign: TextAlign.center,
        style: const TextStyle(color: AppColors.muted, fontSize: 16),
      ),
      const SizedBox(height: 20),
      Panel(
        child: Row(
          children: [
            Icon(need.icon, color: AppColors.emergency),
            const SizedBox(width: 12),
            Expanded(
              child: Text('${need.label} · aranan beceri: ${need.skill}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      _TipPanel(need: need),
      const SizedBox(height: 16),
      OutlinedButton(onPressed: _reset, child: const Text('Çağrıyı iptal et')),
    ];
  }

  // -------------------------------------------------------------------------
  // 3) Yolda
  // -------------------------------------------------------------------------

  List<Widget> _onTheWayView() {
    final r = _responder!;
    final need = _need!;
    final progress = 1 - _remaining / _total;
    final metersLeft = (r.meters * _remaining / _total).round();
    return [
      Panel(
        color: AppColors.safeSoft,
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Yardım geliyor',
                style: TextStyle(color: AppColors.safe, fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.safe,
                  child: Text(r.initials,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      Text(r.role, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (r.verified)
                  const Tag('Belgesi doğrulandı', color: AppColors.safe, background: AppColors.surfaceHigh),
                for (final skill in r.skills) Tag(skill, background: AppColors.surfaceHigh),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(_durationText(_remaining),
                    style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w800, height: 1)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('içinde yanında · ${_distanceText(metersLeft)} kaldı',
                      style: const TextStyle(color: AppColors.muted)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 10,
                color: AppColors.safe,
                backgroundColor: AppColors.track,
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => showMessage(context, 'Demo: arama yapılmaz.'),
              icon: const Icon(Icons.phone),
              label: const Text('Ara'),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: AppColors.safe),
              onPressed: _arrived,
              icon: const Icon(Icons.check),
              label: const Text('Ulaştı'),
            ),
          ),
        ],
      ),
      const SectionTitle('Beklerken'),
      _TipPanel(need: need),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const FirstAidScreen())),
        icon: const Icon(Icons.healing),
        label: const Text('İlk yardım asistanını aç'),
      ),
      const SizedBox(height: 16),
      Center(
        child: TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
          onPressed: _reset,
          child: const Text('Çağrıyı iptal et'),
        ),
      ),
    ];
  }

  // -------------------------------------------------------------------------
  // 4) Ulaştı
  // -------------------------------------------------------------------------

  List<Widget> _arrivedView() {
    final r = _responder!;
    return [
      const SizedBox(height: 24),
      const Icon(Icons.check_circle, color: AppColors.safe, size: 72),
      const SizedBox(height: 12),
      Text('${r.name} yanında',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      const Text(
        'Gönüllüye olanları anlat. Ekipler gelince bilgiyi onlara devreder.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, color: AppColors.muted, height: 1.4),
      ),
      const SizedBox(height: 24),
      FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Kapat')),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: _reset, child: const Text('Yeni çağrı')),
    ];
  }
}

// ---------------------------------------------------------------------------
// Parçalar
// ---------------------------------------------------------------------------

class _NeedTile extends StatelessWidget {
  const _NeedTile({
    required this.need,
    required this.selected,
    required this.nearby,
    required this.onTap,
  });

  final _NeedType need;
  final bool selected;
  final int nearby;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.emergencySoft : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(
            color: selected ? AppColors.emergency : AppColors.hairline,
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Icon(need.icon, color: selected ? AppColors.emergency : AppColors.text, size: 28),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(need.label,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(
                        nearby == 0
                            ? 'Yakında ${need.skill} becerili gönüllü yok, en yakın kişi gelir'
                            : 'Yakında $nearby ${need.skill} becerili gönüllü',
                        style: const TextStyle(fontSize: 14, color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                  color: selected ? AppColors.emergency : AppColors.border,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResponderTile extends StatelessWidget {
  const _ResponderTile({required this.responder, required this.highlight});

  final _Responder responder;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final r = responder;
    return Panel(
      color: highlight ? AppColors.safeSoft : AppColors.surface,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: highlight ? AppColors.safe : AppColors.track,
            child: Text(r.initials,
                style: TextStyle(
                    color: highlight ? Colors.white : AppColors.text, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(r.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    ),
                    if (r.verified) ...[
                      const SizedBox(width: 8),
                      const Icon(Icons.verified, color: AppColors.safe, size: 18),
                    ],
                  ],
                ),
                Text(r.role, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(_distanceText(r.meters), style: const TextStyle(fontWeight: FontWeight.w800)),
              Text('${(r.walkSeconds / 60).ceil()} dk',
                  style: const TextStyle(fontSize: 12, color: AppColors.muted)),
            ],
          ),
        ],
      ),
    );
  }
}

class _TipPanel extends StatelessWidget {
  const _TipPanel({required this.need});

  final _NeedType need;

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: AppColors.warningSoft,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline, color: AppColors.warning),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Gönüllü gelene kadar',
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.warning)),
                const SizedBox(height: 4),
                Text(need.tip, style: const TextStyle(fontSize: 16, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Çağrı aranırken dışa doğru yayılan halkalar.
class _PulsePainter extends CustomPainter {
  _PulsePainter(this.t);

  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxRadius = size.shortestSide / 2;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i / 3) % 1.0;
      final alpha = ((1 - phase) * 110).round();
      canvas.drawCircle(
        center,
        40 + phase * (maxRadius - 40),
        Paint()..color = Color.fromARGB(alpha, 224, 83, 28),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PulsePainter old) => old.t != t;
}
