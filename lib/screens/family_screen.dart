import 'dart:math';

import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Yeni aile üyesi ekleme penceresini açar.
/// Telefonu olan kişi doğrulama koduyla onaylanır; telefonu yoksa doğrudan eklenir.
Future<void> showAddFamilyDialog(BuildContext context) async {
  final member = await showDialog<FamilyMember>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const _AddFamilyDialog(),
  );
  if (member == null) return;
  appState.addFamilyMember(member);
  if (context.mounted) {
    showMessage(
      context,
      member.verified
          ? '${member.name} doğrulandı ve ailene eklendi'
          : '${member.name} ailene eklendi',
    );
  }
}

/// Aile üyesinin sayfası. Aile üyeleri birbirinin adına durum ve karar bildirebilir.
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
          decoration:
              const InputDecoration(hintText: 'Örneğin "Telefonu evde kaldı, parka gidiyor"'),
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
    final updatedAt = member.updatedAt;
    return Scaffold(
      appBar: AppBar(title: Text('${member.name} (${member.relation})')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(member.status.icon, color: member.status.color, size: 40),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.status.label,
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w900,
                                  color: member.status.color)),
                          Text(member.plan.label,
                              style: const TextStyle(fontWeight: FontWeight.w700)),
                          if (member.note.isNotEmpty)
                            Text(member.note, style: const TextStyle(color: AppColors.muted)),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Icon(member.hasPhone ? Icons.phone : Icons.phone_disabled,
                        size: 18, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(member.hasPhone ? member.phone : 'Telefonu yok',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    if (member.verified)
                      const Tag('Doğrulandı', color: AppColors.safe, background: AppColors.safeSoft),
                  ],
                ),
                if (member.updatedBy != null && updatedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Son bildiren: ${member.updatedBy}, ${formatClock(updatedAt)}',
                      style: const TextStyle(fontSize: 13, color: AppColors.muted),
                    ),
                  ),
              ],
            ),
          ),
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
                  onSelected: (_) => state.updateFamilyMember(member, status: s),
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
                  onSelected: (_) => state.updateFamilyMember(member, plan: p),
                ),
            ],
          ),
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () => _editNote(context),
            icon: const Icon(Icons.edit_note),
            label: Text(member.note.isEmpty ? 'Not ekle' : 'Notu değiştir'),
          ),
          if (member.hasPhone) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => showMessage(context, 'Demo: arama yapılmaz (${member.phone})'),
              icon: const Icon(Icons.phone),
              label: Text('Ara: ${member.name}'),
            ),
          ],
          const SizedBox(height: 16),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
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

/// İki adımlı ekleme penceresi:
/// 1) ad, yakınlık ve telefon (ya da "telefonu yok"),
/// 2) telefona gelen doğrulama kodu.
class _AddFamilyDialog extends StatefulWidget {
  const _AddFamilyDialog();

  @override
  State<_AddFamilyDialog> createState() => _AddFamilyDialogState();
}

class _AddFamilyDialogState extends State<_AddFamilyDialog> {
  final TextEditingController _name = TextEditingController();
  final TextEditingController _relation = TextEditingController();
  final TextEditingController _phone = TextEditingController();
  final TextEditingController _code = TextEditingController();
  final Random _random = Random();

  bool _noPhone = false;
  bool _codeStep = false;
  String _sentCode = '';
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  void _sendCode() {
    // Demo: gerçek SMS gönderilmez, kod ekranda gösterilir.
    _sentCode = (1000 + _random.nextInt(9000)).toString();
    _code.clear();
  }

  void _next() {
    final name = _name.text.trim();
    final relation = _relation.text.trim();
    if (name.isEmpty || relation.isEmpty) {
      setState(() => _error = 'Adını ve yakınlığınızı yaz');
      return;
    }
    if (_noPhone) {
      Navigator.of(context).pop(FamilyMember(
        id: appState.nextId(),
        name: name,
        relation: relation,
      ));
      return;
    }
    if (!isValidPhone(_phone.text)) {
      setState(() => _error = 'Geçerli bir telefon numarası yaz');
      return;
    }
    setState(() {
      _sendCode();
      _codeStep = true;
      _error = null;
    });
  }

  void _verify() {
    if (_code.text.trim() != _sentCode) {
      setState(() => _error = 'Kod yanlış, tekrar dene');
      return;
    }
    Navigator.of(context).pop(FamilyMember(
      id: appState.nextId(),
      name: _name.text.trim(),
      relation: _relation.text.trim(),
      phone: _phone.text.trim(),
      verified: true,
    ));
  }

  void _clearError() {
    if (_error != null) setState(() => _error = null);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final errorText = error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error,
                style: const TextStyle(color: AppColors.emergency, fontWeight: FontWeight.w700)),
          );

    if (_codeStep) {
      return AlertDialog(
        title: const Text('Numarayı doğrula'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_phone.text.trim()} numarasına 4 haneli bir kod gönderdik. '
                '${_name.text.trim()} kodu sana söylesin.',
                style: const TextStyle(fontSize: 15, height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 12),
                onChanged: (_) => _clearError(),
                onSubmitted: (_) => _verify(),
                decoration: const InputDecoration(counterText: '', hintText: '••••'),
              ),
              errorText,
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('Demo: SMS gönderilmez. Kod: $_sentCode',
                    style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => setState(() {
                  _sendCode();
                  _error = null;
                }),
                child: const Text('Kodu tekrar gönder'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => setState(() {
              _codeStep = false;
              _error = null;
            }),
            child: const Text('Geri'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
            onPressed: _verify,
            child: const Text('Doğrula'),
          ),
        ],
      );
    }

    return AlertDialog(
      title: const Text('Aile üyesi ekle'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _name,
              autofocus: true,
              onChanged: (_) => _clearError(),
              decoration: const InputDecoration(labelText: 'Adı'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _relation,
              onChanged: (_) => _clearError(),
              decoration: const InputDecoration(labelText: 'Yakınlık (anne, kardeş...)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _phone,
              enabled: !_noPhone,
              keyboardType: TextInputType.phone,
              onChanged: (_) => _clearError(),
              decoration: const InputDecoration(
                labelText: 'Telefon numarası',
                hintText: '05xx xxx xx xx',
                prefixIcon: Icon(Icons.phone),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Telefonu yok'),
              subtitle: const Text('Örneğin küçük çocuk ya da yaşlı'),
              value: _noPhone,
              onChanged: (v) => setState(() {
                _noPhone = v ?? false;
                _error = null;
              }),
            ),
            errorText,
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: _next,
          child: Text(_noPhone ? 'Ekle' : 'Kod gönder'),
        ),
      ],
    );
  }
}
