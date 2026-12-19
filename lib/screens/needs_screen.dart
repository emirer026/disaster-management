import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// İhtiyaç ve destek: "bebek bezi lazım" gibi talepler ve durum takibi.
class NeedsScreen extends StatefulWidget {
  const NeedsScreen({super.key});

  static const List<String> items = [
    'Su',
    'Battaniye',
    'Bebek bezi',
    'Bebek maması',
    'İlaç',
    'Çadır',
    'Isıtıcı',
    'Hijyen paketi',
    'Gıda paketi',
  ];

  @override
  State<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends State<NeedsScreen> {
  String? _item;
  int _quantity = 1;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _create() {
    final item = _item;
    if (item == null) {
      showMessage(context, 'Önce neye ihtiyacın olduğunu seç');
      return;
    }
    appState.addNeed(NeedRequest(
      id: appState.nextId(),
      item: item,
      quantity: _quantity,
      note: _note.text.trim(),
      createdAt: DateTime.now(),
    ));
    setState(() {
      _item = null;
      _quantity = 1;
      _note.clear();
    });
    showMessage(context, 'Talebin alındı');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('İhtiyaç ve destek')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text('Neye ihtiyacın var?',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final i in NeedsScreen.items)
                ChoiceChip(
                  label: Text(i),
                  selected: _item == i,
                  onSelected: (_) => setState(() => _item = i),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Panel(
            child: Row(
              children: [
                const Expanded(
                  child: Text('Adet', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                IconButton.outlined(
                  onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                  icon: const Icon(Icons.remove),
                  tooltip: 'Azalt',
                ),
                SizedBox(
                  width: 44,
                  child: Text('$_quantity',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                ),
                IconButton.outlined(
                  onPressed: () => setState(() => _quantity++),
                  icon: const Icon(Icons.add),
                  tooltip: 'Artır',
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            decoration: const InputDecoration(hintText: 'Not (isteğe bağlı): örneğin "4 aylık bebek"'),
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: _create, child: const Text('Talep oluştur')),
          if (state.needs.isNotEmpty) ...[
            const SectionTitle('Taleplerin'),
            for (final n in state.needs) _NeedCard(request: n),
          ],
          const NoteText('Durum değişiklikleri gerçekte ekipten gelir. Demoda düğmeyle ilerletiliyor.'),
        ],
      ),
    );
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({required this.request});

  final NeedRequest request;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final step = request.status.index;
    final done = request.status == NeedStatus.resolved;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        color: done ? AppColors.safeSoft : AppColors.surface,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${request.quantity} × ${request.item}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                ),
                Text(formatClock(request.createdAt),
                    style: const TextStyle(color: AppColors.muted)),
              ],
            ),
            if (request.note.isNotEmpty)
              Text(request.note, style: const TextStyle(color: AppColors.muted)),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < NeedStatus.values.length; i++)
                  Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.only(right: 4),
                      decoration: BoxDecoration(
                        color: i <= step ? AppColors.safe : AppColors.track,
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(request.status.icon, color: AppColors.safe, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(request.status.label,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                if (!done)
                  TextButton(
                    onPressed: () => state.advanceNeed(request),
                    child: Text(request.status == NeedStatus.delivered
                        ? 'İhtiyacım giderildi'
                        : 'Durumu ilerlet (demo)'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
