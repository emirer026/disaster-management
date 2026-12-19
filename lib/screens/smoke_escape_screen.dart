import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

enum _SmokeScene {
  lowCrawl('Dumanın altından geç'),
  windBehind('Rüzgârı arkana al');

  const _SmokeScene(this.label);
  final String label;
}

/// Yangın: duman altında nasıl hareket edilir, rüzgârı arkaya alma
/// ve ıslak bez kullanımı, görselle.
class SmokeEscapeScreen extends StatefulWidget {
  const SmokeEscapeScreen({super.key});

  @override
  State<SmokeEscapeScreen> createState() => _SmokeEscapeScreenState();
}

class _SmokeEscapeScreenState extends State<SmokeEscapeScreen> {
  _SmokeScene _scene = _SmokeScene.lowCrawl;

  @override
  Widget build(BuildContext context) {
    final low = _scene == _SmokeScene.lowCrawl;
    return Scaffold(
      appBar: AppBar(title: const Text('Dumandan korunma')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          SegmentedButton<_SmokeScene>(
            segments: [
              for (final s in _SmokeScene.values)
                ButtonSegment(value: s, label: Text(s.label)),
            ],
            selected: {_scene},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _scene = s.first),
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: CustomPaint(
                painter: low ? _LowCrawlPainter() : _WindPainter(),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (low) ...[
            const Text('Duman yukarıda toplanır',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const BulletLine('Eğil ya da emekle; temiz hava yere yakındır.'),
            const BulletLine('Ağzını ve burnunu ıslak bir bezle kapat.'),
            const BulletLine('Kapıyı açmadan önce elinin tersiyle dokun; sıcaksa açma.'),
            const BulletLine('Asansör kullanma, merdivenle in.'),
          ] else ...[
            const Text('Yangının rüzgâr yönünde olmasın',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 8),
            const BulletLine(
                'Rüzgâr yangını ve dumanı önüne katar. Rüzgârı arkana alarak, yani rüzgâr senden yangına doğru eserken uzaklaş.'),
            const BulletLine('Rüzgârın getirdiği yöne, dumanın içine doğru kaçma.'),
            const BulletLine('Yetkililer tahliye derse bekleme.'),
            const BulletLine('Yangını gördüysen hemen 112\'yi ara.'),
          ],
          const NoteText('Çizimler temsilîdir. Metinler gerçek uygulamada AFAD önerileriyle güncellenmeli.'),
        ],
      ),
    );
  }
}

class _LowCrawlPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    // Oda
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFF2F2EE));
    // Duman katmanı (üstte)
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h * 0.55), Paint()..color = const Color(0xCC5A6268));
    final textPainter = TextPainter(
      text: const TextSpan(
          text: 'Duman',
          style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    textPainter.paint(canvas, Offset(w * 0.05, h * 0.06));
    // Temiz hava
    final airText = TextPainter(
      text: const TextSpan(
          text: 'Temiz hava',
          style: TextStyle(color: AppColors.safe, fontSize: 16, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    airText.paint(canvas, Offset(w * 0.05, h * 0.6));
    // Zemin
    canvas.drawRect(Rect.fromLTWH(0, h * 0.9, w, h * 0.1), Paint()..color = const Color(0xFFB9B3A6));
    // Emekleyen kişi
    final p = Paint()..color = AppColors.text;
    canvas.drawCircle(Offset(w * 0.62, h * 0.74), h * 0.05, p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.32, h * 0.72, w * 0.28, h * 0.08), const Radius.circular(10)),
        p);
    final limb = Paint()
      ..color = AppColors.text
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.55, h * 0.79), Offset(w * 0.58, h * 0.9), limb);
    canvas.drawLine(Offset(w * 0.36, h * 0.79), Offset(w * 0.33, h * 0.9), limb);
    // Islak bez (ağız)
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.64, h * 0.74, w * 0.06, h * 0.04), const Radius.circular(4)),
        Paint()..color = AppColors.info);
    // Çıkış oku
    final arrow = Paint()
      ..color = AppColors.safe
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final tip = Offset(w * 0.92, h * 0.76);
    canvas.drawLine(Offset(w * 0.74, h * 0.76), tip, arrow);
    canvas.drawLine(tip, Offset(w * 0.88, h * 0.72), arrow);
    canvas.drawLine(tip, Offset(w * 0.88, h * 0.8), arrow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _WindPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFE3EBD9));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.82, w, h * 0.18), Paint()..color = const Color(0xFF9AA67E));

    // Yangın (sağda) ve rüzgârla sağa giden duman
    final fire = Paint()..color = AppColors.emergency;
    for (var i = 0; i < 3; i++) {
      final x = w * (0.72 + i * 0.08);
      final path = Path()
        ..moveTo(x - w * 0.04, h * 0.82)
        ..lineTo(x, h * 0.6)
        ..lineTo(x + w * 0.04, h * 0.82)
        ..close();
      canvas.drawPath(path, fire);
    }
    canvas.drawOval(Rect.fromLTWH(w * 0.78, h * 0.3, w * 0.3, h * 0.2), Paint()..color = const Color(0x995A6268));

    // Kişi (solda)
    final p = Paint()..color = AppColors.text;
    canvas.drawCircle(Offset(w * 0.2, h * 0.52), h * 0.05, p);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.175, h * 0.57, w * 0.05, h * 0.2), const Radius.circular(8)),
        p);

    // Rüzgâr okları: kişinin arkasından yangına doğru
    final wind = Paint()
      ..color = AppColors.info
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final y in [0.2, 0.32, 0.44]) {
      final start = Offset(w * 0.04, h * y);
      final end = Offset(w * 0.6, h * y);
      canvas.drawLine(start, end, wind);
      canvas.drawLine(end, Offset(w * 0.56, h * y - h * 0.03), wind);
      canvas.drawLine(end, Offset(w * 0.56, h * y + h * 0.03), wind);
    }
    final label = TextPainter(
      text: const TextSpan(
          text: 'Rüzgâr',
          style: TextStyle(color: AppColors.info, fontSize: 16, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr,
    )..layout();
    label.paint(canvas, Offset(w * 0.04, h * 0.06));

    // Kişinin kaçış yönü: sola, rüzgârın geldiği yöne
    final arrow = Paint()
      ..color = AppColors.safe
      ..strokeWidth = 5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final tip = Offset(w * 0.04, h * 0.7);
    canvas.drawLine(Offset(w * 0.15, h * 0.7), tip, arrow);
    canvas.drawLine(tip, Offset(w * 0.08, h * 0.66), arrow);
    canvas.drawLine(tip, Offset(w * 0.08, h * 0.74), arrow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
