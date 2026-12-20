import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../theme.dart';
import '../widgets.dart';

/// Deprem simülasyonu: deprem anında ne yapılacağını adım adım,
/// basit çizimlerle anlatır.

enum _Scene {
  start,
  runWrong,
  windowWrong,
  drop,
  cover,
  hold,
  afterQuake,
  gasWrong,
  elevatorWrong,
  stairs,
  gathering,
}

const Set<_Scene> _shakingScenes = {_Scene.start, _Scene.drop, _Scene.cover, _Scene.hold};
const Set<_Scene> _wrongScenes = {
  _Scene.runWrong,
  _Scene.windowWrong,
  _Scene.gasWrong,
  _Scene.elevatorWrong,
};

class _SimStep {
  const _SimStep(this.title, this.text, this.scene, {this.dont = false});

  final String title;
  final String text;
  final _Scene scene;

  /// true ise "yapma" adımıdır: kırmızı gösterilir.
  final bool dont;
}

const List<_SimStep> _steps = [
  _SimStep(
    'Deprem başladı',
    'Gece evdesin ve yer sallanmaya başladı. Avize sallanıyor, dolaplar takırdıyor. '
        'Sakin ol ve olduğun yerde kal.',
    _Scene.start,
  ),
  _SimStep(
    'Dışarı koşma',
    'Sarsıntı sırasında koşmak tehlikelidir. Yaralanmaların çoğu düşen eşyalar ve '
        'merdivenlerde bu anda olur.',
    _Scene.runWrong,
    dont: true,
  ),
  _SimStep(
    'Pencereden uzak dur',
    'Camlar kırılabilir. Pencerelerden, aynalardan ve devrilebilecek dolaplardan uzak dur.',
    _Scene.windowWrong,
    dont: true,
  ),
  _SimStep(
    'Çök',
    'Sağlam bir masanın yanında dizlerinin üstüne çök. Böylece sarsıntı seni yere düşüremez.',
    _Scene.drop,
  ),
  _SimStep(
    'Kapan',
    'Masanın altına gir, başını ve enseni kollarınla koru. Masa yoksa iç duvarın dibinde '
        'çök ve başını koru.',
    _Scene.cover,
  ),
  _SimStep(
    'Tutun',
    'Bir elinle masanın ayağını sıkıca tut. Masa kayarsa onunla birlikte hareket et. '
        'Sarsıntı bitene kadar bekle.',
    _Scene.hold,
  ),
  _SimStep(
    'Sarsıntı durunca gazı kapat',
    'Gaz kokusu alırsan vanayı kapat ve pencereyi aç. Kıvılcım çıkarabileceği için ışık '
        'düğmesine, çakmağa ve kibrite dokunma.',
    _Scene.afterQuake,
  ),
  _SimStep(
    'Asansörü kullanma',
    'Elektrik kesilebilir ya da artçı sarsıntı olabilir; asansörde mahsur kalırsın.',
    _Scene.elevatorWrong,
    dont: true,
  ),
  _SimStep(
    'Merdivenden in',
    'Ayakkabını giy, deprem çantanı al. Tırabzana tutunarak, itişmeden ve sakin in.',
    _Scene.stairs,
  ),
  _SimStep(
    'Toplanma alanına git',
    'En yakın toplanma alanına git, uygulamadan "Güvendeyim" bildir ve ailenle buluş. '
        'Artçı sarsıntılara karşı hasarlı binalara geri girme.',
    _Scene.gathering,
  ),
];

class SimulationScreen extends StatefulWidget {
  const SimulationScreen({super.key});

  @override
  State<SimulationScreen> createState() => _SimulationScreenState();
}

class _SimulationScreenState extends State<SimulationScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 450),
  )..repeat();

  int _index = 0;
  bool _finished = false;

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  void _next() {
    if (_index == _steps.length - 1) {
      if (!appState.completedPrep.contains('simulation')) appState.togglePrep('simulation');
      setState(() => _finished = true);
      return;
    }
    setState(() => _index++);
  }

  void _back() {
    if (_index > 0) setState(() => _index--);
  }

  void _restart() {
    setState(() {
      _index = 0;
      _finished = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Deprem simülasyonu')),
      body: _finished ? _buildSummary(context) : _buildStep(context),
    );
  }

  Widget _buildStep(BuildContext context) {
    final step = _steps[_index];
    final shaking = _shakingScenes.contains(step.scene);
    final last = _index == _steps.length - 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Row(
          children: [
            Text('${_index + 1} / ${_steps.length}',
                style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
            const SizedBox(width: 12),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.sm),
                child: LinearProgressIndicator(
                  value: (_index + 1) / _steps.length,
                  minHeight: 6,
                  color: AppColors.before,
                  backgroundColor: AppColors.track,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        ClipRRect(
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: Stack(
              children: [
                Positioned.fill(
                  child: AnimatedBuilder(
                    animation: _shake,
                    builder: (context, _) {
                      final wave = sin(_shake.value * 2 * pi);
                      return Transform.translate(
                        offset: Offset(shaking ? wave * 5 : 0, 0),
                        child: CustomPaint(
                          painter: _ScenePainter(
                            scene: step.scene,
                            lampSwing: shaking ? wave * 0.35 : 0,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (shaking)
                  const Positioned(
                    right: 12,
                    top: 12,
                    child: Tag('Sarsıntı sürüyor',
                        color: Colors.white, background: AppColors.emergency),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(
              step.dont ? Icons.cancel : Icons.check_circle,
              color: step.dont ? AppColors.emergency : AppColors.safe,
              size: 28,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                step.title,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: step.dont ? AppColors.emergency : AppColors.text,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(step.text, style: const TextStyle(fontSize: 18, height: 1.5)),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _index == 0 ? null : _back,
                child: const Text('Geri'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: FilledButton(
                onPressed: _next,
                child: Text(last ? 'Bitir' : 'İleri'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummary(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
      children: [
        const Icon(Icons.verified, color: AppColors.safe, size: 64),
        const SizedBox(height: 12),
        const Text('Simülasyonu tamamladın',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800)),
        const SectionTitle('Aklında kalsın'),
        const Panel(
          child: Column(
            children: [
              BulletLine('Sarsıntıda koşma: çök, kapan, tutun.'),
              BulletLine('Pencere, ayna ve devrilebilecek dolaplardan uzak dur.'),
              BulletLine('Gaz kokusu varsa düğmelere dokunma, vanayı kapat.'),
              BulletLine('Asansörü değil merdiveni kullan.'),
              BulletLine('Toplanma alanına git, "Güvendeyim" bildir.'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Kapat')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: _restart, child: const Text('Baştan izle')),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Çizimler
// ---------------------------------------------------------------------------

/// Bir kişinin eklemleri (0..1 arası oranlar):
/// baş, boyun, kalça, sol dirsek, sol el, sağ dirsek, sağ el,
/// sol diz, sol ayak, sağ diz, sağ ayak.
typedef _Pose = List<Offset>;

const _Pose _standing = [
  Offset(0.66, 0.38), Offset(0.66, 0.45), Offset(0.66, 0.62),
  Offset(0.62, 0.53), Offset(0.60, 0.60), Offset(0.70, 0.53), Offset(0.72, 0.60),
  Offset(0.64, 0.71), Offset(0.63, 0.80), Offset(0.68, 0.71), Offset(0.69, 0.80),
];

const _Pose _kneeling = [
  Offset(0.66, 0.53), Offset(0.66, 0.59), Offset(0.68, 0.69),
  Offset(0.63, 0.64), Offset(0.61, 0.73), Offset(0.65, 0.65), Offset(0.63, 0.75),
  Offset(0.64, 0.79), Offset(0.73, 0.80), Offset(0.66, 0.79), Offset(0.75, 0.80),
];

const _Pose _covering = [
  Offset(0.33, 0.69), Offset(0.38, 0.68), Offset(0.48, 0.70),
  Offset(0.32, 0.63), Offset(0.36, 0.65), Offset(0.35, 0.62), Offset(0.39, 0.66),
  Offset(0.42, 0.79), Offset(0.52, 0.80), Offset(0.45, 0.79), Offset(0.54, 0.80),
];

const _Pose _holding = [
  Offset(0.33, 0.69), Offset(0.38, 0.68), Offset(0.48, 0.70),
  Offset(0.32, 0.63), Offset(0.36, 0.65), Offset(0.30, 0.72), Offset(0.25, 0.72),
  Offset(0.42, 0.79), Offset(0.52, 0.80), Offset(0.45, 0.79), Offset(0.54, 0.80),
];

const _Pose _running = [
  Offset(0.85, 0.40), Offset(0.85, 0.47), Offset(0.83, 0.63),
  Offset(0.80, 0.53), Offset(0.78, 0.47), Offset(0.89, 0.55), Offset(0.92, 0.52),
  Offset(0.79, 0.71), Offset(0.76, 0.79), Offset(0.88, 0.71), Offset(0.90, 0.80),
];

const _Pose _atValve = [
  Offset(0.18, 0.38), Offset(0.18, 0.45), Offset(0.18, 0.62),
  Offset(0.20, 0.53), Offset(0.21, 0.60), Offset(0.14, 0.50), Offset(0.10, 0.50),
  Offset(0.17, 0.71), Offset(0.16, 0.80), Offset(0.20, 0.71), Offset(0.21, 0.80),
];

const _Pose _atSwitch = [
  Offset(0.36, 0.38), Offset(0.36, 0.45), Offset(0.36, 0.62),
  Offset(0.38, 0.53), Offset(0.39, 0.60), Offset(0.32, 0.48), Offset(0.29, 0.45),
  Offset(0.35, 0.71), Offset(0.34, 0.80), Offset(0.38, 0.71), Offset(0.39, 0.80),
];

_Pose _shift(_Pose pose, double dx, double dy) =>
    [for (final p in pose) Offset(p.dx + dx, p.dy + dy)];

class _ScenePainter extends CustomPainter {
  _ScenePainter({required this.scene, required this.lampSwing});

  final _Scene scene;
  final double lampSwing;

  static const _wall = Color(0xFFE9EDF0);
  static const _floor = Color(0xFFCDBB9E);
  static const _wood = Color(0xFF8A5A3B);

  @override
  void paint(Canvas canvas, Size size) {
    switch (scene) {
      case _Scene.start:
        _room(canvas, size);
        _table(canvas, size);
        _person(canvas, size, _standing);
      case _Scene.runWrong:
        _room(canvas, size);
        _table(canvas, size);
        _fallingBooks(canvas, size);
        _person(canvas, size, _running);
      case _Scene.windowWrong:
        _room(canvas, size, cracked: true);
        _table(canvas, size);
        _person(canvas, size, _shift(_standing, 0.16, 0));
      case _Scene.drop:
        _room(canvas, size);
        _table(canvas, size);
        _person(canvas, size, _kneeling);
      case _Scene.cover:
        _room(canvas, size);
        _person(canvas, size, _covering);
        _table(canvas, size);
      case _Scene.hold:
        _room(canvas, size);
        _person(canvas, size, _holding);
        _table(canvas, size);
      case _Scene.afterQuake:
        _room(canvas, size, windowOpen: true);
        _table(canvas, size);
        _debris(canvas, size);
        _gasPipe(canvas, size);
        _person(canvas, size, _atValve);
      case _Scene.gasWrong:
        _room(canvas, size);
        _table(canvas, size);
        _debris(canvas, size);
        _lightSwitch(canvas, size, spark: true);
        _person(canvas, size, _atSwitch);
      case _Scene.elevatorWrong:
        _elevator(canvas, size);
      case _Scene.stairs:
        _stairs(canvas, size);
      case _Scene.gathering:
        _gathering(canvas, size);
    }
    if (_wrongScenes.contains(scene)) _redCross(canvas, size);
  }

  Offset _at(Size s, double x, double y) => Offset(x * s.width, y * s.height);

  void _room(Canvas c, Size s, {bool cracked = false, bool windowOpen = false}) {
    final w = s.width;
    final h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = _wall);
    c.drawRect(Rect.fromLTWH(0, h * 0.8, w, h * 0.2), Paint()..color = _floor);

    // Pencere
    final window = Rect.fromLTWH(w * 0.74, h * 0.12, w * 0.2, h * 0.28);
    c.drawRect(window, Paint()..color = windowOpen ? const Color(0xFFDDEEF7) : const Color(0xFFBFD9E8));
    final frame = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;
    c.drawRect(window, frame);
    c.drawLine(Offset(window.center.dx, window.top), Offset(window.center.dx, window.bottom), frame);
    if (cracked) {
      final crack = Paint()
        ..color = const Color(0xFF33414A)
        ..strokeWidth = 2;
      final o = window.center;
      for (final d in const [Offset(-40, -30), Offset(35, -35), Offset(-30, 35), Offset(40, 25), Offset(0, -45)]) {
        c.drawLine(o, o + d * (w / 400), crack);
      }
    }

    // Avize
    final pivot = _at(s, 0.42, 0);
    final length = h * 0.18;
    final end = pivot + Offset(sin(lampSwing) * length, cos(lampSwing) * length);
    c.drawLine(pivot, end, Paint()
      ..color = const Color(0xFF5D666D)
      ..strokeWidth = 2);
    c.drawCircle(end, h * 0.035, Paint()..color = const Color(0xFFF2C14E));
  }

  void _table(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    final paint = Paint()..color = _wood;
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.2, h * 0.56, w * 0.4, h * 0.035), const Radius.circular(AppRadius.sm)),
        paint);
    c.drawRect(Rect.fromLTWH(w * 0.23, h * 0.59, w * 0.022, h * 0.21), paint);
    c.drawRect(Rect.fromLTWH(w * 0.555, h * 0.59, w * 0.022, h * 0.21), paint);
  }

  void _person(Canvas c, Size s, _Pose p, {Color color = AppColors.figure}) {
    final pts = [for (final o in p) _at(s, o.dx, o.dy)];
    final line = Paint()
      ..color = color
      ..strokeWidth = s.width * 0.024
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    // gövde
    c.drawLine(pts[1], pts[2], line);
    // kollar
    c.drawLine(pts[1], pts[3], line);
    c.drawLine(pts[3], pts[4], line);
    c.drawLine(pts[1], pts[5], line);
    c.drawLine(pts[5], pts[6], line);
    // bacaklar
    c.drawLine(pts[2], pts[7], line);
    c.drawLine(pts[7], pts[8], line);
    c.drawLine(pts[2], pts[9], line);
    c.drawLine(pts[9], pts[10], line);
    // baş
    c.drawCircle(pts[0], s.height * 0.048, Paint()..color = color);
  }

  void _fallingBooks(Canvas c, Size s) {
    final colors = [AppColors.emergency, AppColors.info, AppColors.warning];
    for (var i = 0; i < 3; i++) {
      c.save();
      c.translate(s.width * (0.78 + i * 0.06), s.height * (0.16 + i * 0.07));
      c.rotate(0.4 + i * 0.5);
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: s.width * 0.05, height: s.height * 0.08),
          Paint()..color = colors[i]);
      c.restore();
    }
  }

  void _debris(Canvas c, Size s) {
    final paint = Paint()..color = const Color(0xFF9AA3A9);
    for (final d in const [Offset(0.38, 0.79), Offset(0.46, 0.80), Offset(0.68, 0.79), Offset(0.8, 0.8)]) {
      final o = _at(s, d.dx, d.dy);
      final path = Path()
        ..moveTo(o.dx - 10, o.dy)
        ..lineTo(o.dx - 3, o.dy - 9)
        ..lineTo(o.dx + 9, o.dy - 4)
        ..lineTo(o.dx + 7, o.dy)
        ..close();
      c.drawPath(path, paint);
    }
  }

  void _gasPipe(Canvas c, Size s) {
    c.drawLine(_at(s, 0.08, 0.3), _at(s, 0.08, 0.8), Paint()
      ..color = const Color(0xFFB0A040)
      ..strokeWidth = s.width * 0.02);
    // Kapalı vana: kol boruya dik.
    c.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromCenter(center: _at(s, 0.08, 0.5), width: s.width * 0.09, height: s.height * 0.025),
            const Radius.circular(AppRadius.sm)),
        Paint()..color = AppColors.emergency);
  }

  void _lightSwitch(Canvas c, Size s, {bool spark = false}) {
    final rect = Rect.fromCenter(center: _at(s, 0.27, 0.45), width: s.width * 0.04, height: s.height * 0.07);
    c.drawRect(rect, Paint()..color = Colors.white);
    c.drawRect(rect, Paint()
      ..color = const Color(0xFF9AA3A9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2);
    if (spark) {
      final p = Paint()
        ..color = const Color(0xFFFF8A00)
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      final o = rect.centerLeft;
      for (var i = 0; i < 6; i++) {
        final a = i * pi / 3;
        c.drawLine(o + Offset(cos(a), sin(a)) * 8, o + Offset(cos(a), sin(a)) * 20, p);
      }
    }
  }

  void _elevator(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = _wall);
    c.drawRect(Rect.fromLTWH(0, h * 0.8, w, h * 0.2), Paint()..color = const Color(0xFFB9B3A6));
    final door = Rect.fromLTWH(w * 0.32, h * 0.22, w * 0.3, h * 0.58);
    c.drawRect(door, Paint()..color = const Color(0xFFB8C0C6));
    c.drawLine(Offset(door.center.dx, door.top), Offset(door.center.dx, door.bottom), Paint()
      ..color = const Color(0xFF7D878E)
      ..strokeWidth = 3);
    c.drawCircle(_at(s, 0.68, 0.48), w * 0.015, Paint()..color = const Color(0xFF7D878E));
    c.drawCircle(_at(s, 0.68, 0.54), w * 0.015, Paint()..color = const Color(0xFF7D878E));
    _person(c, s, _shift(_standing, 0.16, 0));
  }

  void _stairs(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = _wall);
    const steps = 7;
    final stepW = w * 0.1;
    final stepH = h * 0.08;
    final paint = Paint()..color = const Color(0xFFB9B3A6);
    for (var i = 0; i < steps; i++) {
      c.drawRect(
        Rect.fromLTWH(w * 0.1 + i * stepW, h * 0.84 - (i + 1) * stepH, stepW, (i + 1) * stepH + h * 0.16),
        paint,
      );
    }
    // Tırabzan
    c.drawLine(_at(s, 0.1, 0.62), _at(s, 0.8, 0.06), Paint()
      ..color = _wood
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round);
    // Merdivenden inen kişi (3. basamakta)
    _person(c, s, _shift(_standing, -0.27, -0.20));
    // Aşağı ok
    final arrow = Paint()
      ..color = AppColors.safe
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final tip = _at(s, 0.18, 0.55);
    c.drawLine(_at(s, 0.3, 0.42), tip, arrow);
    c.drawLine(tip, tip + Offset(w * 0.05, 0), arrow);
    c.drawLine(tip, tip + Offset(0, -h * 0.06), arrow);
  }

  void _gathering(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    c.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFDDEEF7));
    c.drawRect(Rect.fromLTWH(0, h * 0.7, w, h * 0.3), Paint()..color = const Color(0xFF9CC57A));
    // Ağaç
    c.drawRect(Rect.fromLTWH(w * 0.12, h * 0.45, w * 0.03, h * 0.3), Paint()..color = _wood);
    c.drawCircle(_at(s, 0.135, 0.38), h * 0.13, Paint()..color = const Color(0xFF4E8F3A));
    // Tabela
    c.drawLine(_at(s, 0.36, 0.3), _at(s, 0.36, 0.78), Paint()
      ..color = const Color(0xFF5D666D)
      ..strokeWidth = 4);
    final board = Rect.fromLTWH(w * 0.24, h * 0.14, w * 0.3, h * 0.17);
    c.drawRRect(RRect.fromRectAndRadius(board, const Radius.circular(AppRadius.sm)),
        Paint()..color = AppColors.safe);
    final text = TextPainter(
      text: TextSpan(
        text: 'Toplanma\nalanı',
        style: TextStyle(color: Colors.white, fontSize: h * 0.05, fontWeight: FontWeight.w800),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: board.width);
    text.paint(c, Offset(board.center.dx - text.width / 2, board.center.dy - text.height / 2));
    // İnsanlar
    _person(c, s, _shift(_standing, 0.0, -0.02));
    _person(c, s, _shift(_standing, 0.14, -0.02), color: AppColors.info);
    _person(c, s, _shift(_standing, 0.24, -0.02), color: AppColors.warning);
  }

  void _redCross(Canvas c, Size s) {
    final center = _at(s, 0.1, 0.15);
    final r = s.height * 0.08;
    c.drawCircle(center, r, Paint()..color = AppColors.emergency);
    final p = Paint()
      ..color = Colors.white
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final d = r * 0.45;
    c.drawLine(center + Offset(-d, -d), center + Offset(d, d), p);
    c.drawLine(center + Offset(d, -d), center + Offset(-d, d), p);
  }

  @override
  bool shouldRepaint(covariant _ScenePainter old) =>
      old.scene != scene || old.lampSwing != lampSwing;
}
