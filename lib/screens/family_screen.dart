import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Yeni aile üyesi ekleme penceresini açar.
Future<void> showAddFamilyDialog(BuildContext context) async {
  final member = await showDialog<FamilyMember>(
    context: context,
    builder: (_) => const _AddFamilyDialog(),
  );
  if (member == null) return;
  appState.addFamilyMember(member);
}

/// Profildeki aile listesinde bir satır.
class FamilyMemberTile extends StatelessWidget {
  const FamilyMemberTile({super.key, required this.member});

  final FamilyMember member;

  @override
  Widget build(BuildContext context) {
    final summary = member.plan == FamilyPlan.none
        ? member.status.label
        : '${member.status.label}, ${member.plan.label.toLowerCase()}';
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => FamilyMemberScreen(member: member)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Icon(member.status.icon, color: member.status.color, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${member.name} (${member.relation})',
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(summary, style: const TextStyle(color: AppColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Aile üyesinin sayfası: onun adına durum ve karar bildirilir.
/// Örneğin telefonu evde kalan biri için "güvende, toplanma alanına gidiyor".
class FamilyMemberScreen extends StatelessWidget {
  const FamilyMemberScreen({super.key, required this.member});

  final FamilyMember member;

  Future<void> _editNote(BuildContext context) async {
    final controller = TextEditingController(text: member.note);
    final note = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('${member.name} için not'),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Örneğin "Telefonu evde kaldı, parka gidiyor"'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: () => Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (note == null) return;
    appState.updateFamilyMember(member, note: note);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final canDecide = member.letsMeAct;
    final updatedAt = member.updatedAt;
    return Scaffold(
      appBar: AppBar(title: Text('${member.name} (${member.relation})')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Panel(
            child: Row(
              children: [
                Icon(member.status.icon, color: member.status.color, size: 40),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.status.label,
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w900, color: member.status.color)),
                      Text(member.plan.label, style: const TextStyle(fontWeight: FontWeight.w700)),
                      if (member.note.isNotEmpty)
                        Text(member.note, style: const TextStyle(color: AppColors.muted)),
                      if (member.updatedBy != null && updatedAt != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Son bildiren: ${member.updatedBy}, ${formatClock(updatedAt)}',
                            style: const TextStyle(fontSize: 13, color: AppColors.muted),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (!canDecide) ...[
            const SizedBox(height: 12),
            Panel(
              color: AppColors.warningSoft,
              child: Text(
                '${member.name} sana kendi adına karar verme yetkisi vermemiş.',
                style: const TextStyle(fontSize: 15),
              ),
            ),
          ],
          SectionTitle('${member.name} adına durum bildir'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in FamilyStatus.values)
                ChoiceChip(
                  avatar: Icon(s.icon, size: 18, color: s.color),
                  label: Text(s.label),
                  selected: member.status == s,
                  onSelected:
                      canDecide ? (_) => state.updateFamilyMember(member, status: s) : null,
                ),
            ],
          ),
          SectionTitle('${member.name} ne yapacak?'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in FamilyPlan.values)
                ChoiceChip(
                  label: Text(p.label),
                  selected: member.plan == p,
                  onSelected: canDecide ? (_) => state.updateFamilyMember(member, plan: p) : null,
                ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: canDecide ? () => _editNote(context) : null,
            icon: const Icon(Icons.edit_note),
            label: Text(member.note.isEmpty ? 'Not ekle' : 'Notu değiştir'),
          ),
          if (member.phone.isNotEmpty) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => showMessage(context, 'Demo: arama yapılmaz (${member.phone})'),
              icon: const Icon(Icons.phone),
              label: Text('Ara: ${member.name}'),
            ),
          ],
          const SectionTitle('Yetki'),
          Panel(
            padding: EdgeInsets.zero,
            child: SwitchListTile(
              title: const Text('Benim adıma karar verebilir',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: Text('Telefonum yanımda değilse ${member.name} benim durumumu bildirebilir'),
              value: member.canActForMe,
              onChanged: (v) => state.setCanActForMe(member, v),
            ),
          ),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              state.removeFamilyMember(member);
              Navigator.of(context).pop();
            },
            child: const Text('Aileden çıkar'),
          ),
          const NoteText('Bildirimler tüm aileye ve AFAD ekibine gider (demo).'),
        ],
      ),
    );
  }
}

class _AddFamilyDialog extends StatefulWidget {
  const _AddFamilyDialog();

  @override
  State<_AddFamilyDialog> createState() => _AddFamilyDialogState();
}

class _AddFamilyDialogState extends State<_AddFamilyDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _relation = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  bool _canActForMe = true;

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    final relation = _relation.text.trim();
    if (name.isEmpty || relation.isEmpty) return;
    Navigator.of(context).pop(FamilyMember(
      id: appState.nextId(),
      name: name,
      relation: relation,
      phone: _phone.text.trim(),
      canActForMe: _canActForMe,
      // Demo: davet kabul edilmiş ve karşı taraf da yetki vermiş sayılıyor.
      letsMeAct: true,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Aile üyesi ekle'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Adı'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _relation,
              decoration: const InputDecoration(labelText: 'Yakınlık (anne, kardeş...)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Telefon (isteğe bağlı)'),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Benim adıma karar verebilir'),
              value: _canActForMe,
              onChanged: (v) => setState(() => _canActForMe = v),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _save,
          child: const Text('Ekle'),
        ),
      ],
    );
  }
}
