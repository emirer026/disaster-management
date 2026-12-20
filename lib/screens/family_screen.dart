import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../services/api_client.dart';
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
  // Diyalog üyeyi zaten kaydedip listeye ekledi.
  if (!appState.family.contains(member)) appState.addFamilyMember(member);
  if (context.mounted) {
    showMessage(
      context,
      member.verified
          ? '${member.name} doğrulandı ve ailene eklendi'
          : '${member.name} ailene eklendi',
    );
  }
}

/// Hastalık seçme penceresi. Seçilenleri döndürür, vazgeçilirse null.
Future<List<String>?> showConditionsDialog(
  BuildContext context,
  List<String> initial, {
  String title = 'Hastalıklar',
}) {
  return showDialog<List<String>>(
    context: context,
    builder: (_) => _ConditionsDialog(initial: initial, title: title),
  );
}

class _ConditionsDialog extends StatefulWidget {
  const _ConditionsDialog({required this.initial, required this.title});

  final List<String> initial;
  final String title;

  @override
  State<_ConditionsDialog> createState() => _ConditionsDialogState();
}

class _ConditionsDialogState extends State<_ConditionsDialog> {
  late final Set<String> _selected = {...widget.initial};
  final TextEditingController _other = TextEditingController();

  @override
  void dispose() {
    _other.dispose();
    super.dispose();
  }

  void _addOther() {
    final text = _other.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _selected.add(text);
      _other.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final custom = _selected.where((c) => !commonConditions.contains(c)).toList();
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kurtarma ekipleri doğru müdahale edebilsin diye.',
              style: TextStyle(fontSize: 14, color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in [...commonConditions, ...custom])
                  FilterChip(
                    label: Text(c),
                    selected: _selected.contains(c),
                    onSelected: (on) => setState(() {
                      if (on) {
                        _selected.add(c);
                      } else {
                        _selected.remove(c);
                      }
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _other,
                    onSubmitted: (_) => _addOther(),
                    decoration: const InputDecoration(labelText: 'Listede yoksa yaz'),
                  ),
                ),
                IconButton(
                  tooltip: 'Ekle',
                  onPressed: _addOther,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Vazgeç')),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: () => Navigator.of(context).pop(_selected.toList()),
          child: const Text('Kaydet'),
        ),
      ],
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
            style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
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
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(member.status.label,
                              style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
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
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(member.ageGroup.icon, size: 18, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Text(
                      '${member.ageGroup.label}, ${member.livesWithMe ? 'aynı evde' : 'ayrı evde'}',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.health_and_safety, size: 18, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        member.conditions.isEmpty
                            ? 'Hastalık eklenmedi'
                            : member.conditions.join(', '),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        final result = await showConditionsDialog(context, member.conditions,
                            title: '${member.name}: hastalıklar');
                        if (result != null) appState.setMemberConditions(member, result);
                      },
                      child: const Text('Düzenle'),
                    ),
                  ],
                ),
                if (member.updatedBy != null && updatedAt != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Son bildiren: ${member.updatedBy}, ${formatClock(updatedAt)}',
                      style: const TextStyle(fontSize: 14, color: AppColors.muted),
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
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: () => _editNote(context),
            icon: const Icon(Icons.edit_note),
            label: Text(member.note.isEmpty ? 'Not ekle' : 'Notu değiştir'),
          ),
          if (member.hasPhone) ...[
            const SizedBox(height: 12),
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

  bool _noPhone = false;
  AgeGroup _ageGroup = AgeGroup.adult;
  bool _livesWithMe = true;
  List<String> _conditions = [];
  bool _codeStep = false;
  bool _busy = false;
  int? _verificationId;
  String? _demoCode;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _relation.dispose();
    _phone.dispose();
    _code.dispose();
    super.dispose();
  }

  /// Sunucudan kod ister. SMS servisi bağlı değilken kod ekranda gösterilir.
  Future<bool> _sendCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final r = await appState.sendFamilyCode(_phone.text.trim());
      _verificationId = r.verificationId;
      _demoCode = r.demoCode;
      _code.clear();
      return true;
    } on ApiException catch (e) {
      setState(() => _error = e.message);
      return false;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save({String? phone, String? code}) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final member = await appState.createFamilyMember(
        name: _name.text.trim(),
        relation: _relation.text.trim(),
        ageGroup: _ageGroup,
        livesWithMe: _livesWithMe,
        conditions: _conditions,
        phone: phone,
        verificationId: _verificationId,
        code: code,
      );
      if (mounted) Navigator.of(context).pop(member);
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _next() async {
    final name = _name.text.trim();
    final relation = _relation.text.trim();
    if (name.isEmpty || relation.isEmpty) {
      setState(() => _error = 'Adını ve yakınlığınızı yaz');
      return;
    }
    if (_noPhone) {
      await _save();
      return;
    }
    if (!isValidPhone(_phone.text)) {
      setState(() => _error = 'Geçerli bir telefon numarası yaz');
      return;
    }
    if (await _sendCode() && mounted) setState(() => _codeStep = true);
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (code.length != 4) {
      setState(() => _error = '4 haneli kodu yaz');
      return;
    }
    // Giriş yapılmadıysa kod telefonda kontrol edilir.
    if (appState.userId == null && code != _demoCode) {
      setState(() => _error = 'Kod yanlış, tekrar dene');
      return;
    }
    await _save(phone: _phone.text.trim(), code: code);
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
            padding: const EdgeInsets.only(top: 12),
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
                style: const TextStyle(fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _code,
                autofocus: true,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: 12),
                onChanged: (_) => _clearError(),
                onSubmitted: (_) => _busy ? null : _verify(),
                decoration: const InputDecoration(counterText: '', hintText: '••••'),
              ),
              errorText,
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.warningSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Text(
                    _demoCode == null
                        ? 'Kod SMS ile gönderildi.'
                        : 'Demo: SMS servisi bağlı değil. Kod: $_demoCode',
                    style: const TextStyle(color: AppColors.warning, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: _busy ? null : _sendCode,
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
            style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
            onPressed: _busy ? null : _verify,
            child: _busy
                ? const SizedBox(
                    width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Doğrula'),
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
            const SizedBox(height: 16),
            const Text('Yaş grubu', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final g in AgeGroup.values)
                  ChoiceChip(
                    avatar: Icon(g.icon, size: 18),
                    label: Text(g.label),
                    selected: _ageGroup == g,
                    onSelected: (_) => setState(() {
                      _ageGroup = g;
                      // Bebeğin telefonu olmaz.
                      if (g == AgeGroup.baby) _noPhone = true;
                      _error = null;
                    }),
                  ),
              ],
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Aynı evde yaşıyoruz'),
              subtitle: const Text('Deprem çantası listen buna göre hazırlanır'),
              value: _livesWithMe,
              onChanged: (v) => setState(() => _livesWithMe = v ?? true),
            ),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(minimumSize: const Size(88, 48)),
              onPressed: () async {
                final result = await showConditionsDialog(context, _conditions,
                    title: 'Hastalıkları');
                if (result != null && mounted) setState(() => _conditions = result);
              },
              icon: const Icon(Icons.health_and_safety),
              label: Text(
                _conditions.isEmpty ? 'Hastalık ekle' : _conditions.join(', '),
                overflow: TextOverflow.ellipsis,
              ),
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
          style: FilledButton.styleFrom(minimumSize: const Size(88, 48)),
          onPressed: _busy ? null : _next,
          child: _busy
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
              : Text(_noPhone ? 'Ekle' : 'Kod gönder'),
        ),
      ],
    );
  }
}
