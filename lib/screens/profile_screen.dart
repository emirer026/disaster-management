import 'package:flutter/material.dart';

import '../app_state.dart';
import 'family_screen.dart';
import '../main.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Profil: aile, evcil hayvanlar ve ilaçlar. Paylaşım açıksa afet anında
/// kurtarma ekipleri ve aile bu bilgileri görür.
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
        secondLabel: 'Doz ve saat (isteğe bağlı)',
        secondRequired: false,
      ),
    );
    if (values == null) return;
    appState.addMedicine(Medicine(name: values[0], dose: values[1]));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final user = state.user;
    return Scaffold(
      appBar: AppBar(title: const Text('Profilim')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Panel(
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.text,
                  child: Icon(Icons.person, color: Colors.white),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user?['username'] ?? 'Misafir',
                          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
                      Text(user?['email'] ?? '', style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Panel(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Afet anında paylaş',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Kurtarma ekipleri ve ailem evcil hayvanlarımı ve ilaçlarımı görsün'),
              value: state.shareProfile,
              onChanged: state.setShareProfile,
            ),
          ),
          const SectionTitle('Ailem'),
          const Text(
            'Aile üyeleri birbirinin adına durum ve karar bildirebilir. '
            'Biri telefonunu evde unuttuysa onun yerine sen bildirirsin.',
            style: TextStyle(color: AppColors.muted),
          ),
          const SizedBox(height: 10),
          for (final member in state.family) FamilyMemberTile(member: member),
          OutlinedButton.icon(
            onPressed: () => showAddFamilyDialog(context),
            icon: const Icon(Icons.group_add),
            label: const Text('Aile üyesi ekle'),
          ),
          const SectionTitle('Evcil hayvanlarım'),
          if (state.pets.isEmpty)
            const Text('Henüz eklemedin.', style: TextStyle(color: AppColors.muted)),
          for (final pet in state.pets)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.pets),
              title: Text(pet.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text(pet.kind),
              trailing: IconButton(
                tooltip: 'Sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => state.removePet(pet),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _addPet(context),
            icon: const Icon(Icons.add),
            label: const Text('Evcil hayvan ekle'),
          ),
          const SectionTitle('İlaçlarım'),
          if (state.medicines.isEmpty)
            const Text('Henüz eklemedin.', style: TextStyle(color: AppColors.muted)),
          for (final med in state.medicines)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.local_pharmacy),
              title: Text(med.name, style: const TextStyle(fontWeight: FontWeight.w800)),
              subtitle: med.dose.isEmpty ? null : Text(med.dose),
              trailing: IconButton(
                tooltip: 'Sil',
                icon: const Icon(Icons.delete_outline),
                onPressed: () => state.removeMedicine(med),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => _addMedicine(context),
            icon: const Icon(Icons.add),
            label: const Text('İlaç ekle'),
          ),
          const SizedBox(height: 28),
          TextButton(
            onPressed: () => Navigator.of(context).pushAndRemoveUntil(
              MaterialPageRoute(builder: (_) => const LoginGate()),
              (route) => false,
            ),
            child: const Text('Çıkış yap'),
          ),
          const NoteText('Bilgiler şimdilik yalnızca bu telefonda tutuluyor.'),
        ],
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
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _save,
          child: const Text('Kaydet'),
        ),
      ],
    );
  }
}
