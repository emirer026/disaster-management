import 'package:flutter/material.dart';

import '../app_state.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';
import 'family_screen.dart';

/// Profil: kişisel bilgiler, adres, aile, evcil hayvanlar ve ilaçlar.
/// Bu bilgiler afet anında AFAD ekipleri tarafından görülebilir.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _addPet(BuildContext context) async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => const _TwoFieldDialog(
        title: 'Evcil hayvan ekle',
        firstLabel: 'Adı',
        secondLabel: 'Türü (kedi, köpek...)',
      ),
    );
    if (values == null) return;
    appState.addPet(Pet(name: values[0], kind: values[1]));
  }

  Future<void> _addMedicine(BuildContext context) async {
    final values = await showDialog<List<String>>(
      context: context,
      builder: (_) => const _TwoFieldDialog(
        title: 'İlaç ekle',
        firstLabel: 'İlacın adı',
        secondLabel: 'Doz ve saat',
        secondRequired: false,
      ),
    );
    if (values == null) return;
    appState.addMedicine(Medicine(name: values[0], dose: values[1]));
  }

  Future<void> _editAddress(BuildContext context) async {
    final controller = TextEditingController(text: appState.address);
    final address = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ev adresi'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Konumun kapalıysa ya da telefonun yanında değilse ekipler bu adresi kullanır.',
              style: TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              autofocus: true,
              maxLines: 3,
              keyboardType: TextInputType.streetAddress,
              decoration: const InputDecoration(
                hintText: 'Mahalle, sokak, bina no, daire, ilçe',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (address == null) return;
    appState.setAddress(address);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    final name = user?['username'] ?? 'Misafir';
    final phone = user?['phone'] ?? '';
    final initial = name.isEmpty ? '?' : name.substring(0, 1).toUpperCase();

    return Scaffold(
      appBar: AppBar(title: const Text('Profilim')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          // Kişi kartı
          Panel(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: AppColors.primary,
                  child: Text(initial,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                      Text(phone.isEmpty ? 'Telefon eklenmedi' : phone,
                          style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.infoSoft,
              borderRadius: BorderRadius.circular(AppRadius.md),
            ),
            child: const Row(
              children: [
                Icon(Icons.shield_outlined, color: AppColors.info),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Bilgilerin afet anında AFAD ekipleri tarafından görülebilir.',
                    style: TextStyle(color: AppColors.info, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),

          // Konum ve adres
          const _SectionHeader('Adres'),
          _SectionCard(
            children: [
              _ItemRow(
                icon: Icons.home_outlined,
                title: 'Ev adresi',
                subtitle: state.address.isEmpty ? 'Adresini ekle' : state.address,
                highlight: state.address.isEmpty,
                trailing: const Icon(Icons.edit_outlined, color: AppColors.muted),
                onTap: () => _editAddress(context),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Konumun kapalıysa ekipler bu adresi kullanır.',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ),

          // Sağlık
          _SectionHeader('Sağlık durumum', count: state.myConditions.length),
          _SectionCard(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: state.myConditions.isEmpty
                      ? const Text('Hastalık eklenmedi', style: TextStyle(color: AppColors.muted))
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final c in state.myConditions)
                              Tag(c, color: AppColors.emergency, background: AppColors.emergencySoft),
                          ],
                        ),
                ),
              ),
              _AddRow(
                label: state.myConditions.isEmpty ? 'Hastalık ekle' : 'Düzenle',
                icon: state.myConditions.isEmpty ? Icons.add : Icons.edit_outlined,
                onTap: () async {
                  final result = await showConditionsDialog(context, state.myConditions,
                      title: 'Hastalıklarım');
                  if (result != null) appState.setMyConditions(result);
                },
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Kurtarma ekipleri sana doğru müdahale edebilsin diye.',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
          ),

          // Aile
          _SectionHeader('Ailem', count: state.family.length),
          _SectionCard(
            children: [
              for (final member in state.family)
                _ItemRow(
                  icon: member.status.icon,
                  iconColor: member.status.color,
                  title: '${member.name} (${member.relation})',
                  subtitle: [
                    member.ageGroup.label,
                    member.hasPhone ? member.phone : 'Telefonu yok',
                    member.status.label,
                  ].join(' · '),
                  trailing: const Icon(Icons.chevron_right, color: AppColors.muted),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => FamilyMemberScreen(member: member)),
                  ),
                ),
              _AddRow(
                label: 'Aile üyesi ekle',
                icon: Icons.group_add,
                onTap: () => showAddFamilyDialog(context),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              'Aile üyeleri birbirinin adına durum bildirebilir. Telefonunu evde unutan '
              'biri için sen bildirirsin.',
              style: TextStyle(fontSize: 14, color: AppColors.muted, height: 1.4),
            ),
          ),

          // Evcil hayvanlar
          _SectionHeader('Evcil hayvanlarım', count: state.pets.length),
          _SectionCard(
            children: [
              for (final pet in state.pets)
                _ItemRow(
                  icon: Icons.pets,
                  title: pet.name,
                  subtitle: pet.kind,
                  trailing: IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline, color: AppColors.muted),
                    onPressed: () => state.removePet(pet),
                  ),
                ),
              _AddRow(
                label: 'Evcil hayvan ekle',
                icon: Icons.add,
                onTap: () => _addPet(context),
              ),
            ],
          ),

          // İlaçlar
          _SectionHeader('İlaçlarım', count: state.medicines.length),
          _SectionCard(
            children: [
              for (final med in state.medicines)
                _ItemRow(
                  icon: Icons.medication,
                  title: med.name,
                  subtitle: med.dose.isEmpty ? 'Doz yazılmadı' : med.dose,
                  trailing: IconButton(
                    tooltip: 'Sil',
                    icon: const Icon(Icons.delete_outline, color: AppColors.muted),
                    onPressed: () => state.removeMedicine(med),
                  ),
                ),
              _AddRow(
                label: 'İlaç ekle',
                icon: Icons.add,
                onTap: () => _addMedicine(context),
              ),
            ],
          ),

          const SizedBox(height: 28),
          Center(
            child: TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
              onPressed: () async {
                final navigator = Navigator.of(context);
                await appState.signOut();
                navigator.pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginGate()),
                  (route) => false,
                );
              },
              icon: const Icon(Icons.logout),
              label: const Text('Çıkış yap',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Parçalar
// ---------------------------------------------------------------------------

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title, {this.count});

  final String title;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 28, 4, 12),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          if (count != null && count > 0) ...[
            const SizedBox(width: 8),
            Tag('$count'),
          ],
        ],
      ),
    );
  }
}

/// Beyaz kart içinde, aralarında çizgi olan satırlar.
class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: 60),
            children[i],
          ],
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.iconColor = AppColors.text,
    this.trailing,
    this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Eksik bilgiyi vurgular (örneğin adres girilmemişse).
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            SizedBox(width: 30, child: Icon(icon, color: iconColor, size: 26)),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 14,
                      color: highlight ? AppColors.emergency : AppColors.muted,
                      fontWeight: highlight ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing else const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}

class _AddRow extends StatelessWidget {
  const _AddRow({required this.label, required this.icon, required this.onTap});

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Row(
          children: [
            SizedBox(width: 30, child: Icon(icon, color: AppColors.info, size: 24)),
            const SizedBox(width: 16),
            Text(label,
                style: const TextStyle(
                    fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.info)),
          ],
        ),
      ),
    );
  }
}

class _TwoFieldDialog extends StatefulWidget {
  const _TwoFieldDialog({
    required this.title,
    required this.firstLabel,
    required this.secondLabel,
    this.secondRequired = true,
  });

  final String title;
  final String firstLabel;
  final String secondLabel;
  final bool secondRequired;

  @override
  State<_TwoFieldDialog> createState() => _TwoFieldDialogState();
}

class _TwoFieldDialogState extends State<_TwoFieldDialog> {
  final TextEditingController _first = TextEditingController();
  final TextEditingController _second = TextEditingController();

  @override
  void dispose() {
    _first.dispose();
    _second.dispose();
    super.dispose();
  }

  void _save() {
    final a = _first.text.trim();
    final b = _second.text.trim();
    if (a.isEmpty || (widget.secondRequired && b.isEmpty)) return;
    Navigator.of(context).pop([a, b]);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _first,
            autofocus: true,
            decoration: InputDecoration(labelText: widget.firstLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _second,
            decoration: InputDecoration(labelText: widget.secondLabel),
            onSubmitted: (_) => _save(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: _save,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
