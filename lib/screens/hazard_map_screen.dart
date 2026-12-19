import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Afet sonrası ikincil tehlikeler: kullanıcı haritaya dokunup
/// "yol çöktü", "gaz kaçağı" gibi işaret bırakır.
class HazardMapScreen extends StatelessWidget {
  const HazardMapScreen({super.key});

  Future<void> _addAt(BuildContext context, double x, double y) async {
    final type = await showModalBottomSheet<HazardType>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Burada ne var?',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            for (final t in HazardType.values)
              ListTile(
                leading: Icon(t.icon, color: t.color),
                title: Text(t.label),
                onTap: () => Navigator.of(sheetContext).pop(t),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (type == null) return;
    appState.addHazard(HazardMarker(
      id: appState.nextId(),
      type: type,
      x: x,
      y: y,
      createdAt: DateTime.now(),
    ));
    if (context.mounted) {
      showMessage(context, '${type.label} işaretlendi. Ekipler ve çevredekiler görecek (demo).');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Tehlike haritası')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Tehlike gördüğün yere dokun.',
              style: TextStyle(fontSize: 16, color: AppColors.muted)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1,
              child: LayoutBuilder(
                builder: (context, box) {
                  final w = box.maxWidth;
                  final h = box.maxHeight;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) =>
                        _addAt(context, d.localPosition.dx / w, d.localPosition.dy / h),
                    child: Stack(
                      children: [
                        Positioned.fill(child: CustomPaint(painter: _StreetsPainter())),
                        for (final m in state.hazards)
                          Positioned(
                            left: m.x * w - 18,
                            top: m.y * h - 18,
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: m.type.color,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 3),
                              ),
                              child: Icon(m.type.icon, color: Colors.white, size: 18),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SectionTitle('İşaretlenen tehlikeler'),
          if (state.hazards.isEmpty)
            const Text('Henüz işaret yok.', style: TextStyle(color: AppColors.muted)),
          for (final m in state.hazards.reversed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(m.type.icon, color: m.type.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(m.type.label,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                        ),
                        Text(formatClock(m.createdAt),
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${m.confirmations} kişi doğruladı',
                        style: const TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: () => state.confirmHazard(m),
                          icon: const Icon(Icons.visibility),
                          label: const Text('Ben de gördüm'),
                        ),
                        TextButton.icon(
                          onPressed: () => state.removeHazard(m),
                          icon: const Icon(Icons.check),
                          label: const Text('Artık yok'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          const NoteText('Harita temsilîdir. Gerçek uygulamada gerçek harita ve konum kullanılır.'),
        ],
      ),
    );
  }
}

class _StreetsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFFDDE4E8));
    // Park
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.08, h * 0.58, w * 0.26, h * 0.3), const Radius.circular(12)),
        Paint()..color = const Color(0xFFCBE0BD));
    // Dere
    final river = Paint()
      ..color = const Color(0xFFA9CBE0)
      ..strokeWidth = w * 0.06
      ..style = PaintingStyle.stroke;
    final path = Path()
      ..moveTo(w * 0.84, 0)
      ..cubicTo(w * 0.76, h * 0.3, w * 0.92, h * 0.6, w * 0.82, h);
    canvas.drawPath(path, river);
    // Sokaklar
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 10;
    for (final f in [0.2, 0.45, 0.72]) {
      canvas.drawLine(Offset(0, h * f), Offset(w, h * f), road);
    }
    for (final f in [0.18, 0.5, 0.7]) {
      canvas.drawLine(Offset(w * f, 0), Offset(w * f, h), road);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
