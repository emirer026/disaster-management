import 'package:flutter/material.dart';

import '../theme.dart';
import '../widgets.dart';

class _EscapeStep {
  const _EscapeStep(this.title, this.text, this.waterLevel, this.personOut);
  final String title;
  final String text;

  /// 0 = kuru, 1 = araç tamamen suyun altında.
  final double waterLevel;
  final bool personOut;
}

const List<_EscapeStep> _steps = [
  _EscapeStep('1. Sakin ol, emniyet kemerini çöz',
      'Araç suya girdiyse vakit kaybetme. Önce kemerini çöz.', 0.25, false),
  _EscapeStep('2. Camı hemen aç',
      'Elektrikli camlar bir süre çalışır. Kapıyı açmaya çalışma, suyun basıncı kapıyı sıkıştırır.',
      0.35, false),
  _EscapeStep('3. Cam açılmazsa kır',
      'Cam kırıcıyla yan camın köşesine vur. Ön cam kolay kırılmaz.', 0.45, false),
  _EscapeStep('4. Önce çocukları çıkar',
      'Çocukları açık camdan dışarı it, sonra sen çık.', 0.55, false),
  _EscapeStep('5. Camdan çık, yüksek yere git',
      'Aracın tavanına ya da en yakın yüksek yere çık. Akan suya yürüyerek girme.',
      0.65, true),
];

/// Sel: araç içinden nasıl çıkılır, görselle adım adım.
class CarEscapeScreen extends StatefulWidget {
  const CarEscapeScreen({super.key});

  @override
  State<CarEscapeScreen> createState() => _CarEscapeScreenState();
}

class _CarEscapeScreenState extends State<CarEscapeScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final step = _steps[_index];
    return Scaffold(
      appBar: AppBar(title: const Text('Araçtan çıkış')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: step.waterLevel),
                duration: const Duration(milliseconds: 600),
                builder: (context, level, _) => CustomPaint(
                  painter: _CarScenePainter(
                    waterLevel: level,
                    personOut: step.personOut,
                    windowOpen: _index >= 1,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(step.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(step.text, style: const TextStyle(fontSize: 16, height: 1.4)),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: _index == 0 ? null : () => setState(() => _index--),
                  child: const Text('Geri'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: _index == _steps.length - 1
                      ? () => setState(() => _index = 0)
                      : () => setState(() => _index++),
                  child: Text(_index == _steps.length - 1 ? 'Baştan izle' : 'Sonraki adım'),
                ),
              ),
            ],
          ),
          const NoteText('Hatırlatma: kemer, cam, çocuklar, dışarı.'),
        ],
      ),
    );
  }
}

class _CarScenePainter extends CustomPainter {
  _CarScenePainter({
    required this.waterLevel,
    required this.personOut,
    required this.windowOpen,
  });

  final double waterLevel;
  final bool personOut;
  final bool windowOpen;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gökyüzü ve zemin
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFDCE4E8));
    canvas.drawRect(Rect.fromLTWH(0, h * 0.82, w, h * 0.18),
        Paint()..color = const Color(0xFF8A8F7A));

    // Araç
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.2, h * 0.5, w * 0.6, h * 0.24), const Radius.circular(AppRadius.md));
    final cabin = RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.3, h * 0.34, w * 0.38, h * 0.2), const Radius.circular(AppRadius.md));
    final carPaint = Paint()..color = const Color(0xFF3E4C59);
    canvas.drawRRect(cabin, carPaint);
    canvas.drawRRect(body, carPaint);
    final window = Rect.fromLTWH(w * 0.33, h * 0.37, w * 0.15, h * 0.13);
    canvas.drawRect(
        window, Paint()..color = windowOpen ? const Color(0xFFDCE4E8) : const Color(0xFF9CC3DB));
    canvas.drawRect(Rect.fromLTWH(w * 0.51, h * 0.37, w * 0.14, h * 0.13),
        Paint()..color = const Color(0xFF9CC3DB));
    final wheel = Paint()..color = const Color(0xFF333B40);
    canvas.drawCircle(Offset(w * 0.32, h * 0.76), h * 0.06, wheel);
    canvas.drawCircle(Offset(w * 0.68, h * 0.76), h * 0.06, wheel);

    // Kişi
    final person = Paint()..color = AppColors.emergency;
    if (personOut) {
      canvas.drawCircle(Offset(w * 0.48, h * 0.24), h * 0.045, person);
      canvas.drawRRect(
          RRect.fromRectAndRadius(
              Rect.fromLTWH(w * 0.455, h * 0.27, w * 0.05, h * 0.07), const Radius.circular(AppRadius.sm)),
          person);
    } else {
      canvas.drawCircle(Offset(w * 0.405, h * 0.42), h * 0.04, person);
    }

    // Su
    final waterTop = h * (0.9 - 0.7 * waterLevel);
    canvas.drawRect(Rect.fromLTWH(0, waterTop, w, h - waterTop),
        Paint()..color = const Color(0x992F6F8F));

    // Yukarı ok (çıkış yönü)
    if (windowOpen && !personOut) {
      final arrow = Paint()
        ..color = AppColors.safe
        ..strokeWidth = 5
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      final top = Offset(w * 0.405, h * 0.12);
      canvas.drawLine(Offset(w * 0.405, h * 0.33), top, arrow);
      canvas.drawLine(top, Offset(w * 0.375, h * 0.17), arrow);
      canvas.drawLine(top, Offset(w * 0.435, h * 0.17), arrow);
    }
  }

  @override
  bool shouldRepaint(covariant _CarScenePainter old) =>
      old.waterLevel != waterLevel ||
      old.personOut != personOut ||
      old.windowOpen != windowOpen;
}
