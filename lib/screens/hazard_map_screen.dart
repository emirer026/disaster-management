import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'map_common.dart';

/// Tehlike haritası: afet sonrası ikincil tehlikeleri (yol çöktü, gaz kaçağı,
/// kopan tel...) işaretle; herkes görsün, onaylasın ya da "artık yok" desin.

/// Bu mesafenin içindeki tehlikeler için uyarı gösterilir.
const int _warnMeters = 250;

class HazardMapScreen extends StatefulWidget {
  const HazardMapScreen({super.key});

  @override
  State<HazardMapScreen> createState() => _HazardMapScreenState();
}

class _HazardMapScreenState extends State<HazardMapScreen> {
  HazardType? _filter;
  HazardMarker? _selected;
  bool _placing = false;

  Future<void> _addAt(double lat, double lng) async {
    setState(() => _placing = false);
    final result = await showModalBottomSheet<_NewHazard>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (_) => _NewHazardSheet(distance: distanceTo(lat, lng)),
    );
    if (result == null) return;
    final marker = HazardMarker(
      id: appState.nextId(),
      type: result.type,
      lat: lat,
      lng: lng,
      note: result.note,
      createdAt: DateTime.now(),
      confirmedByMe: true,
    );
    appState.addHazard(marker);
    if (!mounted) return;
    setState(() => _selected = marker);
    showMessage(context, '${result.type.label} işaretlendi. Yakındakiler uyarılacak (demo).');
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final hazards = state.hazards.where((h) => _filter == null || h.type == _filter).toList()
      ..sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final near = state.hazards.where((h) => distanceTo(h.lat, h.lng) <= _warnMeters).toList()
      ..sort((a, b) => distanceTo(a.lat, a.lng).compareTo(distanceTo(b.lat, b.lng)));
    final selected = (_selected != null && state.hazards.contains(_selected)) ? _selected : null;

    return Scaffold(
      appBar: AppBar(title: const Text('Tehlike haritası')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (near.isNotEmpty)
            Panel(
              color: AppColors.emergencySoft,
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: AppColors.emergency, size: 30),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Yakınında ${near.length} tehlike var',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${near.first.type.label}: ${distanceText(distanceTo(near.first.lat, near.first.lng))} '
                          '${directionName(bearingTo(near.first.lat, near.first.lng))} yönünde',
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          else
            const Panel(
              color: AppColors.safeSoft,
              child: Row(
                children: [
                  Icon(Icons.verified_user, color: AppColors.safe),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('250 m içinde işaretli tehlike yok.',
                        style: TextStyle(fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: Text('Hepsi (${state.hazards.length})'),
                selected: _filter == null,
                onSelected: (_) => setState(() => _filter = null),
              ),
              for (final type in HazardType.values)
                if (state.hazards.any((h) => h.type == type))
                  ChoiceChip(
                    avatar: Icon(type.icon, size: 18, color: type.color),
                    label: Text(type.label),
                    selected: _filter == type,
                    onSelected: (_) => setState(() => _filter = type),
                  ),
            ],
          ),
          const SizedBox(height: 12),
          AreaMap(
            hint: _placing ? 'Tehlikenin olduğu yere dokun' : null,
            onTapMap: _placing ? _addAt : null,
            markers: [
              for (final h in hazards)
                MapMarker(
                  lat: h.lat,
                  lng: h.lng,
                  icon: h.type.icon,
                  color: h.type.color,
                  label: h.type.label,
                  selected: h == selected,
                  onTap: _placing ? null : () => setState(() => _selected = h),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (_placing)
            OutlinedButton.icon(
              onPressed: () => setState(() => _placing = false),
              icon: const Icon(Icons.close),
              label: const Text('İşaretlemeyi bırak'),
            )
          else
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
                    onPressed: () => _addAt(myLat, myLng),
                    icon: const Icon(Icons.my_location),
                    label: const Text('Bulunduğum yer'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => setState(() {
                      _placing = true;
                      _selected = null;
                    }),
                    icon: const Icon(Icons.touch_app),
                    label: const Text('Haritada seç'),
                  ),
                ),
              ],
            ),
          if (selected != null) ...[
            const SizedBox(height: 12),
            _HazardDetail(
              hazard: selected,
              onClose: () => setState(() => _selected = null),
            ),
          ],
          const SectionTitle('Yakından uzağa'),
          if (hazards.isEmpty)
            const Panel(
              child: Text('İşaretli tehlike yok.', style: TextStyle(color: AppColors.muted)),
            ),
          for (final h in hazards)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _HazardRow(
                hazard: h,
                selected: h == selected,
                onTap: () => setState(() => _selected = h),
              ),
            ),
          const NoteText('Tehlikeye yaklaşarak fotoğraf çekmeye çalışma. '
              'İşaretler AFAD ekiplerine de iletilir (demo).'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Parçalar
// ---------------------------------------------------------------------------

class _HazardDetail extends StatelessWidget {
  const _HazardDetail({required this.hazard, required this.onClose});

  final HazardMarker hazard;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final h = hazard;
    final distance = distanceTo(h.lat, h.lng);
    final bearing = bearingTo(h.lat, h.lng);
    final phone = switch (h.type) {
      HazardType.gasLeak => '187',
      HazardType.powerLine => '186',
      HazardType.fire => '112',
      _ => null,
    };
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: h.type.color, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(h.type.icon, color: onColor(h.type.color)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.type.label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                    Text('${timeAgo(h.createdAt)} işaretlendi · ${h.confirmations} kişi gördü',
                        style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              IconButton(tooltip: 'Kapat', onPressed: onClose, icon: const Icon(Icons.close)),
            ],
          ),
          if (h.note.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(h.note, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Transform.rotate(
                angle: bearing * pi / 180,
                child: const Icon(Icons.navigation, color: Color(0xFF2F6FE0), size: 32),
              ),
              const SizedBox(width: 12),
              Text('${distanceText(distance)} ${directionName(bearing)} yönünde',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: AppColors.warningSoft, borderRadius: BorderRadius.circular(AppRadius.md)),
            child: Text(h.type.advice, style: const TextStyle(fontWeight: FontWeight.w600, height: 1.4)),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: h.confirmedByMe ? null : () => appState.confirmHazard(h),
                icon: Icon(h.confirmedByMe ? Icons.check : Icons.visibility),
                label: Text(h.confirmedByMe ? 'Onayladın' : 'Ben de gördüm'),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                onPressed: () {
                  appState.removeHazard(h);
                  onClose();
                  showMessage(context, 'Tehlike kaldırıldı. Teşekkürler.');
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Artık yok'),
              ),
              if (phone != null)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () => showMessage(context, 'Demo: arama yapılmaz ($phone)'),
                  icon: const Icon(Icons.phone),
                  label: Text(phone),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HazardRow extends StatelessWidget {
  const _HazardRow({required this.hazard, required this.selected, required this.onTap});

  final HazardMarker hazard;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final h = hazard;
    final distance = distanceTo(h.lat, h.lng);
    final close = distance <= _warnMeters;
    return Material(
      color: selected ? AppColors.infoSoft : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        side: BorderSide(color: selected ? AppColors.info : AppColors.hairline, width: selected ? 2 : 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: h.type.color, borderRadius: BorderRadius.circular(AppRadius.md)),
                child: Icon(h.type.icon, color: onColor(h.type.color)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.type.label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                    Text('${h.confirmations} kişi gördü · ${timeAgo(h.createdAt)}',
                        style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(distanceText(distance),
                      style: TextStyle(
                          fontWeight: FontWeight.w800, color: close ? AppColors.emergency : AppColors.text)),
                  if (close)
                    const Text('Yakın', style: TextStyle(fontSize: 12, color: AppColors.emergency)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewHazard {
  const _NewHazard(this.type, this.note);
  final HazardType type;
  final String note;
}

class _NewHazardSheet extends StatefulWidget {
  const _NewHazardSheet({required this.distance});

  final int distance;

  @override
  State<_NewHazardSheet> createState() => _NewHazardSheetState();
}

class _NewHazardSheetState extends State<_NewHazardSheet> {
  HazardType? _type;
  final TextEditingController _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final type = _type;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Ne gördün?', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              Text(
                widget.distance < 15
                    ? 'Bulunduğun yere işaretlenecek'
                    : 'Senden ${distanceText(widget.distance)} uzağa işaretlenecek',
                style: const TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, box) {
                  final width = (box.maxWidth - 8) / 2;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in HazardType.values)
                        SizedBox(
                          width: width,
                          child: Material(
                            color: t == type ? t.color : AppColors.background,
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              onTap: () => setState(() => _type = t),
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Row(
                                  children: [
                                    Icon(t.icon, color: t == type ? onColor(t.color) : t.color),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        t.label,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          color: t == type ? onColor(t.color) : AppColors.text,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _note,
                maxLines: 2,
                decoration: const InputDecoration(
                  hintText: 'Kısa not: örneğin "okul önündeki köprü"',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: type == null
                    ? () => showMessage(context, 'Önce ne gördüğünü seç')
                    : () => Navigator.of(context).pop(_NewHazard(type, _note.text.trim())),
                child: const Text('İşaretle'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
