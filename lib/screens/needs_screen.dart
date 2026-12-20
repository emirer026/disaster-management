import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// İhtiyaç ve destek: afet sonrası ihtiyacını bildir, talebinin
/// alındı → yola çıktı → teslim edildi → giderildi adımlarını izle.

class _NeedItem {
  const _NeedItem(this.name, this.icon, this.unit, {this.perPerson = false});

  final String name;
  final IconData icon;
  final String unit;

  /// Varsayılan miktar hanedeki kişi sayısı kadar mı?
  final bool perPerson;
}

const List<_NeedItem> _items = [
  _NeedItem('Su', Icons.water_drop, 'koli', perPerson: true),
  _NeedItem('Gıda paketi', Icons.lunch_dining, 'paket', perPerson: true),
  _NeedItem('Battaniye', Icons.bed, 'adet', perPerson: true),
  _NeedItem('Çadır', Icons.holiday_village, 'adet'),
  _NeedItem('Isıtıcı', Icons.local_fire_department, 'adet'),
  _NeedItem('Bebek bezi', Icons.child_friendly, 'paket'),
  _NeedItem('Bebek maması', Icons.baby_changing_station, 'kutu'),
  _NeedItem('İlaç', Icons.medication, 'kutu'),
  _NeedItem('Hijyen paketi', Icons.soap, 'paket', perPerson: true),
  _NeedItem('Giysi', Icons.checkroom, 'takım', perPerson: true),
];

_NeedItem _itemNamed(String name) =>
    _items.firstWhere((i) => i.name == name, orElse: () => const _NeedItem('Diğer', Icons.inventory_2, 'adet'));

class NeedsScreen extends StatefulWidget {
  const NeedsScreen({super.key});

  /// İhtiyaç kalemlerinin adları (başka ekranlar da kullanabilir).
  static List<String> get items => [for (final i in _items) i.name];

  @override
  State<NeedsScreen> createState() => _NeedsScreenState();
}

class _NeedsScreenState extends State<NeedsScreen> {
  _NeedItem? _item;
  int _quantity = 1;
  bool _urgent = false;
  String? _deliverTo;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  List<String> _deliveryOptions(AppState state) => [
        if (state.address.isNotEmpty) 'Ev adresim',
        'Bulunduğum yer',
        if (state.meetingPoint != null) state.meetingPoint!,
      ];

  void _pick(_NeedItem item, AppState state) {
    setState(() {
      _item = item;
      _quantity = item.perPerson ? state.household.people : 1;
    });
  }

  void _submit(AppState state) {
    final item = _item;
    if (item == null) {
      showMessage(context, 'Önce neye ihtiyacın olduğunu seç');
      return;
    }
    final deliverTo = _deliverTo ?? _deliveryOptions(state).first;
    state.addNeed(NeedRequest(
      id: state.nextId(),
      item: item.name,
      quantity: _quantity,
      note: _note.text.trim(),
      createdAt: DateTime.now(),
      urgent: _urgent,
      deliverTo: deliverTo,
    ));
    setState(() {
      _item = null;
      _quantity = 1;
      _urgent = false;
      _note.clear();
    });
    showMessage(context, 'Talebin AFAD lojistiğe iletildi (demo)');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final active = state.needs.where((n) => n.status != NeedStatus.resolved).toList()
      ..sort((a, b) => (b.urgent ? 1 : 0).compareTo(a.urgent ? 1 : 0));
    final done = state.needs.where((n) => n.status == NeedStatus.resolved).toList();
    final options = _deliveryOptions(state);
    final deliverTo = (_deliverTo != null && options.contains(_deliverTo)) ? _deliverTo! : options.first;
    final item = _item;

    return Scaffold(
      appBar: AppBar(title: const Text('İhtiyaç ve destek')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (active.isNotEmpty) ...[
            const SectionTitle('Taleplerim'),
            for (final n in active)
              Padding(padding: const EdgeInsets.only(bottom: 12), child: _NeedCard(request: n)),
          ],
          const SectionTitle('Neye ihtiyacın var?'),
          LayoutBuilder(
            builder: (context, box) {
              final width = (box.maxWidth - 16) / 3;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final i in _items)
                    SizedBox(
                      width: width,
                      child: _ItemTile(item: i, selected: i == item, onTap: () => _pick(i, state)),
                    ),
                ],
              );
            },
          ),
          if (item != null) ...[
            const SizedBox(height: 16),
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(item.icon, color: AppColors.info, size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(item.name,
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      ),
                      IconButton.outlined(
                        tooltip: 'Azalt',
                        onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      SizedBox(
                        width: 64,
                        child: Text('$_quantity ${item.unit}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      ),
                      IconButton.outlined(
                        tooltip: 'Artır',
                        onPressed: _quantity < 99 ? () => setState(() => _quantity++) : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  if (item.perPerson)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text('Hanende ${state.household.people} kişi var; miktar buna göre önerildi.',
                          style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    ),
                  const SizedBox(height: 16),
                  const Text('Ne kadar acil?', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      ChoiceChip(
                        label: const Text('Normal'),
                        selected: !_urgent,
                        onSelected: (_) => setState(() => _urgent = false),
                      ),
                      ChoiceChip(
                        avatar: const Icon(Icons.priority_high, size: 18, color: AppColors.emergency),
                        label: const Text('Acil'),
                        selected: _urgent,
                        onSelected: (_) => setState(() => _urgent = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text('Nereye getirilsin?', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final o in options)
                        ChoiceChip(
                          label: Text(o),
                          selected: o == deliverTo,
                          onSelected: (_) => setState(() => _deliverTo = o),
                        ),
                    ],
                  ),
                  if (state.address.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: Text('Profiline ev adresini eklersen buraya gelir.',
                          style: TextStyle(fontSize: 14, color: AppColors.muted)),
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'Not: örneğin "4 aylık bebek için", "ikinci kat"',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: _urgent ? AppColors.emergency : AppColors.primary,
                    ),
                    onPressed: () => _submit(state),
                    icon: const Icon(Icons.send),
                    label: Text(_urgent ? 'Acil talep gönder' : 'Talep gönder'),
                  ),
                ],
              ),
            ),
          ],
          if (done.isNotEmpty) ...[
            const SectionTitle('Giderilenler'),
            for (final n in done)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: _DoneRow(request: n)),
          ],
          const NoteText('Talepler AFAD lojistik ekibine iletilir. Durum değişimleri demo için elle ilerletilir.'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Parçalar
// ---------------------------------------------------------------------------

class _ItemTile extends StatelessWidget {
  const _ItemTile({required this.item, required this.selected, required this.onTap});

  final _NeedItem item;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? AppColors.info : AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: selected ? AppColors.info : AppColors.hairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: onTap,
          child: SizedBox(
            height: 88,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(item.icon, color: selected ? Colors.white : AppColors.info, size: 28),
                const SizedBox(height: 8),
                Text(
                  item.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: selected ? Colors.white : AppColors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NeedCard extends StatelessWidget {
  const _NeedCard({required this.request});

  final NeedRequest request;

  @override
  Widget build(BuildContext context) {
    final n = request;
    final item = _itemNamed(n.item);
    return Panel(
      color: n.urgent ? AppColors.emergencySoft : AppColors.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(item.icon, color: n.urgent ? AppColors.emergency : AppColors.info, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${n.quantity} ${item.unit} ${n.item.toLowerCase()}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('${n.deliverTo} · ${timeAgo(n.createdAt)}',
                        style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              if (n.urgent)
                const Tag('Acil', color: Colors.white, background: AppColors.emergency),
            ],
          ),
          if (n.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(n.note, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          for (final s in NeedStatus.values)
            _TimelineRow(
              status: s,
              reached: s.index <= n.status.index,
              current: s == n.status,
              time: n.statusTimes[s],
              last: s == NeedStatus.values.last,
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.safe,
                  minimumSize: const Size(0, 48),
                ),
                onPressed: () => appState.resolveNeed(n),
                icon: const Icon(Icons.check),
                label: const Text('İhtiyacım giderildi'),
              ),
              if (n.status.index < NeedStatus.delivered.index)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => appState.advanceNeed(n),
                  child: const Text('Durumu ilerlet (demo)'),
                ),
              if (n.status == NeedStatus.received)
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
                  onPressed: () => appState.removeNeed(n),
                  child: const Text('İptal et'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.status,
    required this.reached,
    required this.current,
    required this.time,
    required this.last,
  });

  final NeedStatus status;
  final bool reached;
  final bool current;
  final DateTime? time;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final color = reached ? AppColors.safe : AppColors.border;
    final time = this.time;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Icon(reached ? Icons.check_circle : Icons.radio_button_unchecked, color: color, size: 22),
                if (!last)
                  Expanded(
                    child: Container(width: 2, color: reached ? AppColors.safe : AppColors.track),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12, top: 1),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      status.label,
                      style: TextStyle(
                        fontWeight: current ? FontWeight.w800 : FontWeight.w600,
                        color: reached ? AppColors.text : AppColors.muted,
                      ),
                    ),
                  ),
                  if (time != null)
                    Text(formatClock(time), style: const TextStyle(color: AppColors.muted)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DoneRow extends StatelessWidget {
  const _DoneRow({required this.request});

  final NeedRequest request;

  @override
  Widget build(BuildContext context) {
    final n = request;
    final item = _itemNamed(n.item);
    final resolvedAt = n.statusTimes[NeedStatus.resolved];
    return Panel(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(item.icon, color: AppColors.safe),
          const SizedBox(width: 12),
          Expanded(
            child: Text('${n.quantity} ${item.unit} ${n.item.toLowerCase()}',
                style: const TextStyle(fontWeight: FontWeight.w700)),
          ),
          Text(resolvedAt == null ? 'Giderildi' : 'Giderildi ${formatClock(resolvedAt)}',
              style: const TextStyle(color: AppColors.safe, fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
