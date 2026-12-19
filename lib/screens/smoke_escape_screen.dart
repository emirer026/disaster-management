import 'dart:math';

import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

/// Yangında dumandan korunma: dört adım, her biri basit bir çizimle.
class _SmokeStep {
  const _SmokeStep(this.title, this.lead, this.points, this.painter, {this.warn});

  final String title;
  final String lead;
  final List<String> points;
  final CustomPainter painter;

  /// Kırmızı "yapma" uyarısı.
  final String? warn;
}

final List<_SmokeStep> _steps = [
  _SmokeStep(
    'Eğil, dumanın altından geç',
    'Sıcak duman tavanda toplanır. Temiz hava yere yakındır.',
    const [
      'Eğil ya da emekle; başını yerden 30–60 cm yüksekte tut.',
      'Ağzını ve burnunu ıslak bir bezle kapat.',
      'Duvarı takip ederek çıkışa ilerle.',
    ],
    _CrawlPainter(),
  ),
  _SmokeStep(
    'Kapıyı açmadan önce dokun',
    'Kapının arkasında yangın olabilir.',
    const [
      'Kapıya ve kapı koluna elinin tersiyle dokun.',
      'Soğuksa yavaşça aç, duman gelirse hemen kapat.',
      'Sıcaksa açma: başka bir çıkış kullan ya da kapının altını ıslak bezle kapatıp pencereden yardım iste.',
    ],
    _DoorPainter(),
    warn: 'Sıcak kapıyı açma.',
  ),
  _SmokeStep(
    'Merdiveni kullan',
    'Yangında elektrik kesilebilir, asansör boşluğu dumanla dolar.',
    const [
      'Asansöre binme, merdivenle in.',
      'Merdivende duman varsa yukarı değil, dumansız başka bir çıkışa yönel.',
      'Çıktıktan sonra binaya geri girme.',
    ],
    _StairsPainter(),
    warn: 'Asansör kullanma.',
  ),
  _SmokeStep(
    'Rüzgârın geldiği yöne uzaklaş',
    'Açık alanda rüzgâr yangını ve dumanı önüne katar.',
    const [
      'Rüzgârın estiği yöne, yani dumanın gittiği yöne kaçma.',
      'Rüzgârın geldiği yöne ya da yangının yanına doğru uzaklaş.',
      'Yetkililer tahliye derse bekleme. Yangını gördüysen 112\'yi ara.',
    ],
    _WindPainter(),
    warn: 'Dumanın gittiği yöne kaçma.',
  ),
];

class SmokeEscapeScreen extends StatefulWidget {
  const SmokeEscapeScreen({super.key});

  @override
  State<SmokeEscapeScreen> createState() => _SmokeEscapeScreenState();
}

class _SmokeEscapeScreenState extends State<SmokeEscapeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final step = _steps[_index];
    final last = _index == _steps.length - 1;
    final warn = step.warn;
    return Scaffold(
      appBar: AppBar(title: const Text('Dumandan korunma')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Row(
            children: [
              for (var i = 0; i < _steps.length; i++)
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _index = i),
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i <= _index ? AppColors.emergency : AppColors.track,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text('Adım ${_index + 1} / ${_steps.length}',
              style: const TextStyle(color: AppColors.muted, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: CustomPaint(
                  key: ValueKey(_index),
                  painter: step.painter,
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(step.title, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
          const SizedBox(height: 4),
          Text(step.lead, style: const TextStyle(fontSize: 15.5, color: AppColors.muted)),
          const SizedBox(height: 10),
          for (final p in step.points) BulletLine(p),
          if (warn != null) ...[
            const SizedBox(height: 10),
            Panel(
              color: AppColors.emergencySoft,
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  const Icon(Icons.block, color: AppColors.emergency),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(warn,
                        style: const TextStyle(
                            fontWeight: FontWeight.w800, color: AppColors.emergency)),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              if (_index > 0) ...[
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() => _index--),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Geri'),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
                  onPressed: () {
                    if (last) {
                      Navigator.of(context).pop();
                    } else {
                      setState(() => _index++);
                    }
                  },
                  icon: Icon(last ? Icons.check : Icons.arrow_forward),
                  label: Text(last ? 'Tamam' : 'Sonraki adım'),
                ),
              ),
            ],
          ),
          const NoteText('Çizimler temsilîdir. Yangını gördüysen önce 112\'yi ara.'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Çizim yardımcıları
// ---------------------------------------------------------------------------

const Color _wall = Color(0xFFEAE4D8);
const Color _floor = Color(0xFFC9B392);
const Color _floorLine = Color(0xFFB39C79);
const Color _smokeDark = Color(0xFF4A5057);
const Color _cloth = Color(0xFF3D8FE0);

Offset _p(Size s, double x, double y) => Offset(s.width * x, s.height * y);

/// Çubuk insan. Noktalar ekranın oranı olarak verilir (0..1).
void _figure(
  Canvas c,
  Size s, {
  required Offset head,
  required Offset neck,
  required Offset hip,
  required List<List<Offset>> arms,
  required List<List<Offset>> legs,
  Color color = AppColors.figure,
}) {
  final line = Paint()
    ..color = color
    ..strokeWidth = s.width * 0.028
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..style = PaintingStyle.stroke;
  void chain(List<Offset> pts) {
    final path = Path()..moveTo(s.width * pts.first.dx, s.height * pts.first.dy);
    for (final o in pts.skip(1)) {
      path.lineTo(s.width * o.dx, s.height * o.dy);
    }
    c.drawPath(path, line);
  }

  for (final leg in legs) {
    chain([hip, ...leg]);
  }
  chain([neck, hip]);
  for (final arm in arms) {
    chain([neck, ...arm]);
  }
  c.drawCircle(_p(s, head.dx, head.dy), s.height * 0.052, Paint()..color = color);
}

void _label(Canvas c, Size s, String text, Offset at,
    {Color color = AppColors.figure, double size = 0.05, bool bold = true, Color? box}) {
  final tp = TextPainter(
    text: TextSpan(
      text: text,
      style: TextStyle(
          color: color, fontSize: s.height * size, fontWeight: bold ? FontWeight.w800 : FontWeight.w600),
    ),
    textDirection: TextDirection.ltr,
  )..layout();
  final o = _p(s, at.dx, at.dy);
  if (box != null) {
    final r = RRect.fromRectAndRadius(
        Rect.fromLTWH(o.dx - 6, o.dy - 3, tp.width + 12, tp.height + 6), const Radius.circular(6));
    c.drawRRect(r, Paint()..color = box);
  }
  tp.paint(c, o);
}

void _arrow(Canvas c, Size s, Offset from, Offset to, Color color, {bool dashed = false}) {
  final a = _p(s, from.dx, from.dy);
  final b = _p(s, to.dx, to.dy);
  final paint = Paint()
    ..color = color
    ..strokeWidth = s.width * 0.014
    ..strokeCap = StrokeCap.round
    ..style = PaintingStyle.stroke;
  if (dashed) {
    final total = (b - a).distance;
    final dir = (b - a) / total;
    for (var d = 0.0; d < total - 10; d += 16) {
      c.drawLine(a + dir * d, a + dir * min(d + 9, total), paint);
    }
  } else {
    c.drawLine(a, b, paint);
  }
  final angle = atan2(b.dy - a.dy, b.dx - a.dx);
  final head = s.width * 0.035;
  final path = Path()
    ..moveTo(b.dx, b.dy)
    ..lineTo(b.dx - head * cos(angle - 0.5), b.dy - head * sin(angle - 0.5))
    ..lineTo(b.dx - head * cos(angle + 0.5), b.dy - head * sin(angle + 0.5))
    ..close();
  c.drawPath(path, Paint()..color = color);
}

void _room(Canvas c, Size s, {double floorY = 0.84}) {
  final w = s.width;
  final h = s.height;
  c.drawRect(Offset.zero & s, Paint()..color = _wall);
  c.drawRect(Rect.fromLTWH(0, h * floorY, w, h * (1 - floorY)), Paint()..color = _floor);
  final line = Paint()
    ..color = _floorLine
    ..strokeWidth = 1.5;
  for (var x = -0.2; x < 1.2; x += 0.12) {
    c.drawLine(_p(s, x, floorY), _p(s, x - 0.08, 1), line);
  }
}

/// Tavandan aşağı inen, alt kenarı dalgalı duman katmanı.
void _smokeLayer(Canvas c, Size s, double bottom) {
  final w = s.width;
  final h = s.height;
  final path = Path()..moveTo(0, 0);
  path.lineTo(w, 0);
  path.lineTo(w, h * bottom);
  const waves = 5;
  for (var i = waves; i > 0; i--) {
    final x1 = w * (i - 0.5) / waves;
    final x0 = w * (i - 1) / waves;
    path.quadraticBezierTo(x1, h * (bottom + (i.isEven ? 0.06 : -0.03)), x0, h * bottom);
  }
  path.close();
  final rect = Rect.fromLTWH(0, 0, w, h * (bottom + 0.06));
  c.drawPath(
    path,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xF23A3F45), Color(0xB36B7178)],
      ).createShader(rect),
  );
  // Birkaç duman topağı
  final puff = Paint()..color = const Color(0x55FFFFFF);
  for (final o in const [Offset(0.18, 0.18), Offset(0.42, 0.28), Offset(0.7, 0.16), Offset(0.86, 0.3)]) {
    c.drawCircle(_p(s, o.dx, o.dy * bottom / 0.5), h * 0.06 * bottom / 0.5, puff);
  }
}

void _exitSign(Canvas c, Size s, Offset at) {
  final o = _p(s, at.dx, at.dy);
  final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(o.dx, o.dy, s.width * 0.16, s.height * 0.09), const Radius.circular(5));
  c.drawRRect(r, Paint()..color = AppColors.safe);
  _label(c, s, 'ÇIKIŞ', Offset(at.dx + 0.02, at.dy + 0.015), color: Colors.white, size: 0.055);
}

// ---------------------------------------------------------------------------
// 1. Emekleme
// ---------------------------------------------------------------------------

class _CrawlPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    _room(c, s);
    // Kapı ve çıkış levhası (sağda)
    final door = Rect.fromLTWH(s.width * 0.8, s.height * 0.38, s.width * 0.16, s.height * 0.46);
    c.drawRect(door, Paint()..color = const Color(0xFF8B6B4A));
    c.drawCircle(_p(s, 0.83, 0.62), s.height * 0.015, Paint()..color = const Color(0xFFE8C468));
    _smokeLayer(c, s, 0.5);
    _exitSign(c, s, const Offset(0.8, 0.26));
    _label(c, s, 'Duman', const Offset(0.04, 0.05), color: Colors.white);
    _label(c, s, 'Temiz hava', const Offset(0.04, 0.6), color: AppColors.safe, box: const Color(0xCCFFFFFF));

    // Emekleyen kişi: eller ve dizler yerde, baş önde ve alçakta
    _figure(
      c,
      s,
      head: const Offset(0.6, 0.66),
      neck: const Offset(0.54, 0.69),
      hip: const Offset(0.33, 0.69),
      arms: const [
        [Offset(0.56, 0.77), Offset(0.58, 0.84)],
        [Offset(0.52, 0.77), Offset(0.53, 0.84)],
      ],
      legs: const [
        [Offset(0.28, 0.84), Offset(0.14, 0.84)],
        [Offset(0.31, 0.84), Offset(0.18, 0.83)],
      ],
    );
    // Ağızdaki ıslak bez
    c.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromCenter(center: _p(s, 0.625, 0.685), width: s.width * 0.05, height: s.height * 0.045),
          const Radius.circular(4)),
      Paint()..color = _cloth,
    );
    _label(c, s, 'ıslak bez', const Offset(0.6, 0.735), color: _cloth, size: 0.042);
    _arrow(c, s, const Offset(0.66, 0.79), const Offset(0.77, 0.79), AppColors.safe);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// 2. Kapıya dokun
// ---------------------------------------------------------------------------

class _DoorPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    _room(c, s);
    _smokeLayer(c, s, 0.22);
    // Kapı
    final door = Rect.fromLTWH(s.width * 0.55, s.height * 0.2, s.width * 0.28, s.height * 0.64);
    c.drawRect(door, Paint()..color = const Color(0xFF8B6B4A));
    c.drawRect(
        door,
        Paint()
          ..color = const Color(0xFF6E5238)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4);
    c.drawCircle(_p(s, 0.59, 0.55), s.height * 0.018, Paint()..color = const Color(0xFFE8C468));
    // Kapının altından sızan duman ve sıcaklık dalgaları
    c.drawOval(Rect.fromCenter(center: _p(s, 0.66, 0.85), width: s.width * 0.22, height: s.height * 0.05),
        Paint()..color = const Color(0x886B7178));
    final heat = Paint()
      ..color = AppColors.emergency
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final x in const [0.88, 0.93]) {
      final path = Path()..moveTo(s.width * x, s.height * 0.75);
      for (var i = 0; i < 4; i++) {
        final y = 0.75 - i * 0.1;
        path.quadraticBezierTo(s.width * (x + (i.isEven ? 0.025 : -0.025)), s.height * (y - 0.05),
            s.width * x, s.height * (y - 0.1));
      }
      c.drawPath(path, heat);
    }
    _label(c, s, 'Sıcak mı?', const Offset(0.6, 0.27), color: Colors.white, box: AppColors.emergency);

    // Ayakta duran, elinin tersiyle kapıya dokunan kişi
    _figure(
      c,
      s,
      head: const Offset(0.32, 0.36),
      neck: const Offset(0.32, 0.43),
      hip: const Offset(0.32, 0.62),
      arms: const [
        [Offset(0.42, 0.47), Offset(0.53, 0.47)],
        [Offset(0.28, 0.53), Offset(0.29, 0.6)],
      ],
      legs: const [
        [Offset(0.35, 0.73), Offset(0.36, 0.84)],
        [Offset(0.29, 0.73), Offset(0.27, 0.84)],
      ],
    );
    _label(c, s, 'elinin tersi', const Offset(0.36, 0.38), size: 0.042);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// 3. Merdiven, asansör değil
// ---------------------------------------------------------------------------

class _StairsPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    _room(c, s);
    _smokeLayer(c, s, 0.1);
    // Asansör (solda) ve çarpı
    final lift = Rect.fromLTWH(s.width * 0.06, s.height * 0.3, s.width * 0.26, s.height * 0.54);
    c.drawRect(lift, Paint()..color = const Color(0xFFB8C0C6));
    c.drawLine(Offset(lift.center.dx, lift.top), Offset(lift.center.dx, lift.bottom),
        Paint()
          ..color = const Color(0xFF8A949B)
          ..strokeWidth = 3);
    _label(c, s, 'Asansör', const Offset(0.09, 0.22), size: 0.048);
    final x = Paint()
      ..color = AppColors.emergency
      ..strokeWidth = s.width * 0.022
      ..strokeCap = StrokeCap.round;
    c.drawLine(_p(s, 0.08, 0.36), _p(s, 0.3, 0.78), x);
    c.drawLine(_p(s, 0.3, 0.36), _p(s, 0.08, 0.78), x);

    // Merdiven (sağa doğru aşağı iniyor): her basamak ayrı bir sütun
    final step = Paint()..color = const Color(0xFFA68A66);
    final edge = Paint()
      ..color = const Color(0xFF8A7050)
      ..strokeWidth = 3;
    const n = 6;
    for (var i = 0; i < n; i++) {
      final left = 0.42 + i * 0.1;
      final top = 0.48 + i * 0.06;
      final right = i == n - 1 ? 1.0 : left + 0.1;
      c.drawRect(Rect.fromLTRB(s.width * left, s.height * top, s.width * right, s.height * 0.84), step);
      c.drawLine(_p(s, left, top), _p(s, right, top), edge);
    }
    // Merdivenden inen kişi: arka ayak üst basamakta, ön ayak bir alttakinde
    _figure(
      c,
      s,
      head: const Offset(0.59, 0.18),
      neck: const Offset(0.59, 0.25),
      hip: const Offset(0.6, 0.39),
      arms: const [
        [Offset(0.64, 0.31), Offset(0.67, 0.37)],
        [Offset(0.55, 0.31), Offset(0.53, 0.37)],
      ],
      legs: const [
        [Offset(0.56, 0.47), Offset(0.56, 0.54)],
        [Offset(0.66, 0.49), Offset(0.67, 0.6)],
      ],
    );
    _arrow(c, s, const Offset(0.76, 0.52), const Offset(0.93, 0.7), AppColors.safe);
    _label(c, s, 'Merdiven', const Offset(0.72, 0.3), color: AppColors.safe, size: 0.05);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ---------------------------------------------------------------------------
// 4. Rüzgâr
// ---------------------------------------------------------------------------

class _WindPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final w = s.width;
    final h = s.height;
    // Gökyüzü ve çimen
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFBFDDF2), Color(0xFFEAF3F8)],
        ).createShader(Offset.zero & s),
    );
    c.drawRect(Rect.fromLTWH(0, h * 0.8, w, h * 0.2), Paint()..color = const Color(0xFF8DB86B));

    // Ağaçlar ve yangın (ortada-sağda)
    for (final x in const [0.58, 0.68]) {
      c.drawRect(Rect.fromLTWH(w * x, h * 0.6, w * 0.02, h * 0.2), Paint()..color = const Color(0xFF6E5238));
      c.drawCircle(_p(s, x + 0.01, 0.55), h * 0.08, Paint()..color = const Color(0xFF4E8F3A));
    }
    final flame = Paint()..color = AppColors.emergency;
    final inner = Paint()..color = const Color(0xFFF5B83D);
    for (final x in const [0.6, 0.66, 0.72]) {
      final outer = Path()
        ..moveTo(w * (x - 0.05), h * 0.8)
        ..quadraticBezierTo(w * (x - 0.04), h * 0.58, w * x, h * 0.5)
        ..quadraticBezierTo(w * (x + 0.04), h * 0.58, w * (x + 0.05), h * 0.8)
        ..close();
      c.drawPath(outer, flame);
      final core = Path()
        ..moveTo(w * (x - 0.025), h * 0.8)
        ..quadraticBezierTo(w * x, h * 0.62, w * (x + 0.025), h * 0.8)
        ..close();
      c.drawPath(core, inner);
    }

    // Rüzgârla sağa sürüklenen duman
    final smoke = Paint()..color = const Color(0x996B7178);
    for (final o in const [
      Offset(0.7, 0.4),
      Offset(0.78, 0.32),
      Offset(0.86, 0.26),
      Offset(0.95, 0.22),
      Offset(0.82, 0.42),
      Offset(0.93, 0.36),
    ]) {
      c.drawCircle(_p(s, o.dx, o.dy), h * 0.075, smoke);
    }

    // Rüzgâr okları: soldan sağa
    for (final y in const [0.12, 0.22]) {
      _arrow(c, s, Offset(0.06, y), Offset(0.42, y), AppColors.info);
    }
    _label(c, s, 'Rüzgâr', const Offset(0.06, 0.26), color: AppColors.info, size: 0.05);

    // Yanlış yön: dumanın gittiği yöne (kesik çizgi, çarpı)
    _arrow(c, s, const Offset(0.8, 0.9), const Offset(0.97, 0.9), AppColors.emergency, dashed: true);
    final x = Paint()
      ..color = AppColors.emergency
      ..strokeWidth = s.width * 0.012
      ..strokeCap = StrokeCap.round;
    c.drawLine(_p(s, 0.86, 0.84), _p(s, 0.91, 0.96), x);
    c.drawLine(_p(s, 0.91, 0.84), _p(s, 0.86, 0.96), x);

    // Yürüyerek uzaklaşan kişi (sola, rüzgârın geldiği yöne)
    _figure(
      c,
      s,
      head: const Offset(0.3, 0.45),
      neck: const Offset(0.31, 0.52),
      hip: const Offset(0.33, 0.67),
      arms: const [
        [Offset(0.27, 0.6), Offset(0.25, 0.66)],
        [Offset(0.35, 0.59), Offset(0.38, 0.64)],
      ],
      legs: const [
        [Offset(0.29, 0.73), Offset(0.26, 0.8)],
        [Offset(0.36, 0.73), Offset(0.39, 0.8)],
      ],
    );
    _arrow(c, s, const Offset(0.22, 0.88), const Offset(0.05, 0.88), AppColors.safe);
    _label(c, s, 'Bu yöne', const Offset(0.06, 0.74), color: AppColors.safe, size: 0.05,
        box: const Color(0xCCFFFFFF));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
