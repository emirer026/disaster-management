import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Sel modunda yer bildirme: bulunduğun yerdeki su seviyesini bildir.
class FloodReportScreen extends StatefulWidget {
  const FloodReportScreen({super.key});

  @override
  State<FloodReportScreen> createState() => _FloodReportScreenState();
}

class _FloodReportScreenState extends State<FloodReportScreen> {
  WaterLevel? _level;
  bool _rising = false;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _send() {
    final level = _level;
    if (level == null) {
      showMessage(context, 'Önce su seviyesini seç');
      return;
    }
    appState.addFloodReport(FloodReport(
      level: level,
      rising: _rising,
      note: _note.text.trim(),
      createdAt: DateTime.now(),
    ));
    setState(() {
      _level = null;
      _rising = false;
      _note.clear();
    });
    showMessage(context, 'Konumunla birlikte bildirildi (demo)');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Sel bildir')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Bulunduğun yerde su ne kadar?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final l in WaterLevel.values)
                ChoiceChip(
                  label: Text(l.label),
                  selected: _level == l,
                  onSelected: (_) => setState(() => _level = l),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Su yükseliyor'),
              value: _rising,
              onChanged: (v) => setState(() => _rising = v),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(
                hintText: 'Not (isteğe bağlı): örneğin "alt geçit doldu"'),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _send,
            icon: const Icon(Icons.my_location),
            label: const Text('Konumumla bildir'),
          ),
          if (state.floodReports.isNotEmpty) ...[
            const SectionTitle('Bildirdiklerin'),
            for (final r in state.floodReports)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Panel(
                  child: Row(
                    children: [
                      const Icon(Icons.water_drop, color: AppColors.info),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('${r.level.label}${r.rising ? ', yükseliyor' : ''}',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                            if (r.note.isNotEmpty)
                              Text(r.note, style: const TextStyle(color: AppColors.muted)),
                          ],
                        ),
                      ),
                      Text(formatClock(r.createdAt),
                          style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ),
          ],
          const NoteText('Bildirimler AFAD paneline ve ikincil tehlike haritasına düşer (demo).'),
        ],
      ),
    );
  }
}
