import 'package:flutter/material.dart';

import '../app_state.dart';
import '../bag.dart';
import '../theme.dart';
import '../widgets.dart';
import 'profile_screen.dart';

/// Akıllı deprem çantası asistanı.
/// Hanendeki kişilere, profildeki ilaç ve evcil hayvanlara ve mevsime göre
/// liste çıkarır; hazırladıklarını işaretlersin, son kullanma tarihlerini takip eder.
class QuakeBagScreen extends StatefulWidget {
  const QuakeBagScreen({super.key});

  @override
  State<QuakeBagScreen> createState() => _QuakeBagScreenState();
}

class _QuakeBagScreenState extends State<QuakeBagScreen> {
  bool _onlyMissing = false;

  Future<void> _pickExpiry(BagItem item) async {
    final now = DateTime.now();
    final current = appState.bagExpiry[item.id];
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now.add(const Duration(days: 180)),
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 10),
      helpText: 'Son kullanma tarihi: ${item.name}',
      cancelText: 'Vazgeç',
      confirmText: 'Kaydet',
    );
    if (picked == null) return;
    appState.setBagExpiry(item.id, picked);
    final alert = ExpiryAlert(item, picked);
    if (mounted && (alert.expired || alert.daysLeft <= 30)) {
      showMessage(context, 'Bildirim: ${alert.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final categories = buildBag(state);
    final progress = bagProgress(state);

    return Scaffold(
      appBar: AppBar(title: const Text('Akıllı deprem çantası')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          _ProgressPanel(progress: progress),

          // Hane
          const SectionTitle('Hanende kimler var?'),
          Panel(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _CountChip(
                            icon: Icons.person, label: 'yetişkin', count: state.household.adults),
                        if (state.household.children > 0)
                          _CountChip(
                              icon: Icons.child_care,
                              label: 'çocuk',
                              count: state.household.children),
                        if (state.household.babies > 0)
                          _CountChip(
                              icon: Icons.child_friendly,
                              label: 'bebek',
                              count: state.household.babies),
                        if (state.household.elderly > 0)
                          _CountChip(
                              icon: Icons.elderly, label: 'yaşlı', count: state.household.elderly),
                        if (state.pets.isNotEmpty)
                          _CountChip(
                              icon: Icons.pets, label: 'evcil hayvan', count: state.pets.length),
                        if (state.medicines.isNotEmpty)
                          _CountChip(
                              icon: Icons.medication, label: 'ilaç', count: state.medicines.length),
                      ],
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Profilindeki ailenden alınır: sen ve aynı evde yaşayanlar.',
                      style: TextStyle(fontSize: 14, color: AppColors.muted),
                    ),
                  ),
                ),
                const Divider(),
                InkWell(
                  onTap: () => Navigator.of(context)
                      .push(MaterialPageRoute(builder: (_) => const ProfileScreen())),
                  child: const Padding(
                    padding: EdgeInsets.fromLTRB(16, 16, 12, 16),
                    child: Row(
                      children: [
                        Icon(Icons.group_add, color: AppColors.info),
                        SizedBox(width: 16),
                        Expanded(
                          child: Text('Aileni düzenle',
                              style: TextStyle(
                                  color: AppColors.info, fontWeight: FontWeight.w700)),
                        ),
                        Icon(Icons.chevron_right, color: AppColors.info),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Liste
          const SizedBox(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text('Çanta listen',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(value: false, label: Text('Tümü')),
                  ButtonSegment(value: true, label: Text('Eksikler')),
                ],
                selected: {_onlyMissing},
                showSelectedIcon: false,
                onSelectionChanged: (s) => setState(() => _onlyMissing = s.first),
              ),
            ],
          ),
          for (final category in categories)
            _CategorySection(
              category: category,
              onlyMissing: _onlyMissing,
              onPickExpiry: _pickExpiry,
            ),
          if (_onlyMissing && progress.complete)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('Eksik yok. Çantan hazır.',
                  style: TextStyle(color: AppColors.safe, fontWeight: FontWeight.w700)),
            ),

          // İpuçları
          const SectionTitle('Unutma'),
          const Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BulletLine('Çantayı kapının yanında, kolay ulaşılan bir yerde tut.'),
                BulletLine('Altı ayda bir kontrol et; su ve yiyecekleri yenile.'),
                BulletLine('Çanta sırtta taşınabilir olsun, ağırlığı sırtını zorlamasın.'),
                BulletLine('Aracında ve iş yerinde de küçük bir çanta bulundur.'),
              ],
            ),
          ),
          const NoteText('Liste AFAD\'ın afet ve acil durum çantası önerisine göre, ilk 72 saat için hesaplanır.'),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Parçalar
// ---------------------------------------------------------------------------

class _ProgressPanel extends StatelessWidget {
  const _ProgressPanel({required this.progress});

  final BagProgress progress;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('%${progress.percent}',
                  style: const TextStyle(
                      fontSize: 32, fontWeight: FontWeight.w800, height: 1, letterSpacing: -1)),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    progress.complete
                        ? 'Çantan hazır'
                        : '${progress.packed} / ${progress.total} hazır',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            child: LinearProgressIndicator(
              value: progress.ratio,
              minHeight: 10,
              color: progress.complete ? AppColors.safe : AppColors.before,
              backgroundColor: AppColors.track,
            ),
          ),
          if (progress.expired > 0)
            _WarningLine(
              icon: Icons.error_outline,
              color: AppColors.emergency,
              text: '${progress.expired} ürünün son kullanma tarihi geçti',
            ),
          if (progress.expiringSoon > 0)
            _WarningLine(
              icon: Icons.schedule,
              color: AppColors.warning,
              text: '${progress.expiringSoon} ürünün son kullanma tarihi 30 gün içinde doluyor',
            ),
        ],
      ),
    );
  }
}

class _WarningLine extends StatelessWidget {
  const _WarningLine({required this.icon, required this.color, required this.text});

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.icon, required this.label, required this.count});

  final IconData icon;
  final String label;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.track,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 18, color: AppColors.text),
          const SizedBox(width: 8),
          Text('$count $label', style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  const _CategorySection({
    required this.category,
    required this.onlyMissing,
    required this.onPickExpiry,
  });

  final BagCategory category;
  final bool onlyMissing;
  final ValueChanged<BagItem> onPickExpiry;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final packed = category.items.where((i) => state.bagPacked.contains(i.id)).length;
    final visible = onlyMissing
        ? category.items.where((i) => !state.bagPacked.contains(i.id)).toList()
        : category.items;
    if (visible.isEmpty) return const SizedBox.shrink();
    final note = category.note;
    final allPacked = packed == category.items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          child: Row(
            children: [
              Icon(category.icon, size: 20, color: AppColors.text),
              const SizedBox(width: 8),
              Expanded(
                child: Text(category.title,
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              ),
              Tag(
                '$packed / ${category.items.length}',
                color: allPacked ? AppColors.safe : AppColors.text,
                background: allPacked ? AppColors.safeSoft : AppColors.track,
              ),
            ],
          ),
        ),
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (var i = 0; i < visible.length; i++) ...[
                if (i > 0) const Divider(indent: 56),
                _BagRow(
                  item: visible[i],
                  packed: state.bagPacked.contains(visible[i].id),
                  expiry: state.bagExpiry[visible[i].id],
                  onToggle: () => state.toggleBagItem(visible[i].id),
                  onPickExpiry: () => onPickExpiry(visible[i]),
                ),
              ],
            ],
          ),
        ),
        if (note != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(note, style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          ),
      ],
    );
  }
}

class _BagRow extends StatelessWidget {
  const _BagRow({
    required this.item,
    required this.packed,
    required this.expiry,
    required this.onToggle,
    required this.onPickExpiry,
  });

  final BagItem item;
  final bool packed;
  final DateTime? expiry;
  final VoidCallback onToggle;
  final VoidCallback onPickExpiry;

  @override
  Widget build(BuildContext context) {
    final expiry = this.expiry;
    final expiryState = expiryStateOf(expiry);
    final expiryColor = switch (expiryState) {
      ExpiryState.expired => AppColors.emergency,
      ExpiryState.soon => AppColors.warning,
      ExpiryState.ok => AppColors.safe,
      ExpiryState.none => AppColors.info,
    };
    final expiryLabel = switch (expiryState) {
      ExpiryState.none => 'SKT ekle',
      ExpiryState.expired => 'SKT geçti',
      _ => 'SKT ${formatDate(expiry!)}',
    };

    return Semantics(
      checked: packed,
      child: InkWell(
        onTap: onToggle,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
          child: Row(
            children: [
              Icon(
                packed ? Icons.check_circle : Icons.radio_button_unchecked,
                color: packed ? AppColors.safe : AppColors.border,
                size: 28,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: packed ? AppColors.muted : AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(item.detail,
                        style: const TextStyle(fontSize: 14, color: AppColors.muted)),
                    if (item.perishable)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          onTap: onPickExpiry,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              border: Border.all(color: expiryColor),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.event, size: 15, color: expiryColor),
                                const SizedBox(width: 4),
                                Text(expiryLabel,
                                    style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: expiryColor)),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
