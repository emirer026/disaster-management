import 'package:flutter/material.dart';

import '../app_state.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets.dart';

/// Gönüllü müdahaleci: eğitimli kişilerden oluşan, yakındaki çağrılara
/// ilk ulaşan topluluk. Başvuru, beceri ve belgeler, ekipman, çağrı
/// tercihleri ve gelen çağrıları kabul etme bu ekranda.

class _Skill {
  const _Skill(this.name, this.icon, {this.needsCert = false});

  final String name;
  final IconData icon;

  /// Belge (sertifika) ile doğrulanması gereken beceri mi?
  final bool needsCert;
}

const List<_Skill> _skills = [
  _Skill('İlk yardım', Icons.healing, needsCert: true),
  _Skill('KPR (kalp masajı)', Icons.favorite, needsCert: true),
  _Skill('Arama kurtarma', Icons.search, needsCert: true),
  _Skill('Sağlık çalışanı', Icons.medical_services, needsCert: true),
  _Skill('Psikolojik destek', Icons.psychology),
  _Skill('Tercüman / işaret dili', Icons.translate),
  _Skill('Ehliyetli sürücü', Icons.directions_car),
  _Skill('Elektrik / gaz ustası', Icons.electrical_services),
];

const List<String> _equipment = [
  'İlk yardım çantası',
  'El feneri',
  'Araç',
  'Kriko / levye',
  'Jeneratör',
  'Battaniye',
];

class _VolunteerCall {
  const _VolunteerCall(this.id, this.title, this.detail, this.meters, this.skill, this.icon);

  final String id;
  final String title;
  final String detail;
  final int meters;
  final String skill;
  final IconData icon;

  int get walkMinutes => (meters / 80).ceil();
  String get distance =>
      meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1).replaceAll('.', ',')} km';
}

/// Örnek çağrılar.
const List<_VolunteerCall> _calls = [
  _VolunteerCall('c1', 'Bilinç kaybı', 'Yaşlı bir kişi yere düştü, cevap vermiyor', 300,
      'KPR (kalp masajı)', Icons.favorite),
  _VolunteerCall('c2', 'Kanayan yaralı', 'Kolunda derin bir kesik var', 650, 'İlk yardım',
      Icons.healing),
  _VolunteerCall('c3', 'Enkaz altında ses', 'Az hasarlı binanın girişinde', 1400,
      'Arama kurtarma', Icons.search),
  _VolunteerCall('c4', 'Panik atak', 'Toplanma alanında genç bir kadın', 2200,
      'Psikolojik destek', Icons.psychology),
];

class VolunteerScreen extends StatelessWidget {
  const VolunteerScreen({super.key});

  Future<void> _confirmLeave(BuildContext context) async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Gönüllülükten ayrıl'),
        content: const Text('Artık yakınındaki çağrılar sana gelmeyecek. Emin misin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.emergency,
              minimumSize: const Size(88, 48),
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ayrıl'),
          ),
        ],
      ),
    );
    if (leave == true) appState.setVolunteer(false);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Gönüllü müdahaleci')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: state.isVolunteer
            ? _volunteerView(context, state)
            : [const _JoinView()],
      ),
    );
  }

  List<Widget> _volunteerView(BuildContext context, AppState state) {
    final verified =
        state.volunteerCerts.values.where((c) => c == CertStatus.verified).length;
    return [
      _StatusCard(state: state, verified: verified),
      if (state.volunteerAvailable) ...[
        const SectionTitle('Yakınındaki çağrılar'),
        _CallsSection(state: state),
      ],
      const SectionTitle('Becerilerin'),
      Panel(
        padding: EdgeInsets.zero,
        child: Column(
          children: [
            for (var i = 0; i < _skills.length; i++) ...[
              if (i > 0) const Divider(indent: 60),
              _SkillRow(skill: _skills[i], state: state),
            ],
          ],
        ),
      ),
      const Padding(
        padding: EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: Text(
          'Sağlıkla ilgili becerilerde çağrı alabilmek için belgen doğrulanmalı.',
          style: TextStyle(fontSize: 14, color: AppColors.muted),
        ),
      ),
      const SectionTitle('Yanındaki ekipman'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final e in _equipment)
            FilterChip(
              label: Text(e),
              selected: state.volunteerEquipment.contains(e),
              onSelected: (_) => state.toggleEquipment(e),
            ),
        ],
      ),
      const SectionTitle('Çağrı tercihlerin'),
      Panel(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text('Çağrı mesafesi',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text('${state.volunteerRadiusKm.round()} km',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
            Slider(
              value: state.volunteerRadiusKm,
              min: 1,
              max: 10,
              divisions: 9,
              label: '${state.volunteerRadiusKm.round()} km',
              onChanged: state.setVolunteerRadius,
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.only(right: 8),
              title: const Text('Gece de çağrılabilirim',
                  style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: const Text('00.00 ile 07.00 arası'),
              value: state.volunteerNight,
              onChanged: state.setVolunteerNight,
            ),
          ],
        ),
      ),
      const SectionTitle('Önce kendi güvenliğin'),
      const Panel(
        child: Column(
          children: [
            BulletLine('Olay yerine girmeden önce çevreyi kontrol et.'),
            BulletLine('Hasarlı binalara ve enkazın içine girme; yerini ekiplere bildir.'),
            BulletLine('Eğitimin olmayan müdahaleyi yapma.'),
            BulletLine('Ekipler geldiğinde onlara bilgi ver ve görevi devret.'),
          ],
        ),
      ),
      const SizedBox(height: 20),
      Center(
        child: TextButton.icon(
          style: TextButton.styleFrom(foregroundColor: AppColors.emergency),
          onPressed: () => _confirmLeave(context),
          icon: const Icon(Icons.logout),
          label: const Text('Gönüllülükten ayrıl'),
        ),
      ),
      const NoteText('Çağrılar, kişiler ve belge onayı örnektir (demo).'),
    ];
  }
}

// ---------------------------------------------------------------------------
// Başvuru
// ---------------------------------------------------------------------------

class _JoinView extends StatelessWidget {
  const _JoinView();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Panel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.safeSoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: const Icon(Icons.volunteer_activism, color: AppColors.safe, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Yakınındakilere ilk sen ulaş',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, height: 1.15)),
              const SizedBox(height: 8),
              const Text(
                'Ekipler gelene kadar geçen ilk dakikalar hayat kurtarır. Eğitimin varsa, '
                'yakınında yardım isteyen olduğunda sana haber verelim.',
                style: TextStyle(fontSize: 16, height: 1.45, color: AppColors.muted),
              ),
            ],
          ),
        ),
        const SectionTitle('Nasıl çalışır?'),
        const Panel(
          child: Column(
            children: [
              _HowStep(number: 1, title: 'Becerilerini seç', text: 'İlk yardım, KPR, arama kurtarma...'),
              _HowStep(number: 2, title: 'Belgeni yükle', text: 'Sağlık becerileri doğrulanır.'),
              _HowStep(
                  number: 3,
                  title: 'Çağrıyı kabul et',
                  text: 'Yakınında biri yardım isteyince haber gelir.'),
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.safe),
          onPressed: () => appState.setVolunteer(true),
          icon: const Icon(Icons.volunteer_activism),
          label: const Text('Gönüllü ol'),
        ),
      ],
    );
  }
}

class _HowStep extends StatelessWidget {
  const _HowStep({required this.number, required this.title, required this.text});

  final int number;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: AppColors.primary,
            child: Text('$number',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                Text(text, style: const TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Durum kartı
// ---------------------------------------------------------------------------

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.state, required this.verified});

  final AppState state;
  final int verified;

  @override
  Widget build(BuildContext context) {
    final available = state.volunteerAvailable;
    return Panel(
      color: available ? AppColors.safeSoft : AppColors.surface,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: available ? AppColors.safe : AppColors.track,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(Icons.volunteer_activism,
                    color: available ? Colors.white : AppColors.muted),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      available ? 'Müsaitsin' : 'Şu an müsait değilsin',
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      available
                          ? '${state.volunteerRadiusKm.round()} km içindeki çağrılar sana gelir'
                          : 'Çağrı almıyorsun',
                      style: const TextStyle(color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              Switch(
                value: available,
                onChanged: state.setVolunteerAvailable,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _Stat(value: '${state.volunteerHelped}', label: 'yardım'),
              _Stat(value: '${state.volunteerSkills.length}', label: 'beceri'),
              _Stat(value: '$verified', label: 'onaylı belge'),
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: AppColors.muted)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Çağrılar
// ---------------------------------------------------------------------------

class _CallsSection extends StatelessWidget {
  const _CallsSection({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final activeId = state.activeCallId;
    if (activeId != null) {
      final call = _calls.firstWhere((c) => c.id == activeId, orElse: () => _calls.first);
      return _ActiveCallCard(call: call);
    }
    if (state.volunteerSkills.isEmpty) {
      return const Panel(
        color: AppColors.warningSoft,
        child: Text('Çağrı alabilmek için aşağıdan en az bir beceri seç.',
            style: TextStyle(fontWeight: FontWeight.w600)),
      );
    }
    final calls = _calls
        .where((c) =>
            !state.closedCalls.contains(c.id) && c.meters <= state.volunteerRadiusKm * 1000)
        .toList();
    if (calls.isEmpty) {
      return const Panel(
        child: Text('Şu an yakınında çağrı yok. Gelince bildirim alacaksın.',
            style: TextStyle(color: AppColors.muted)),
      );
    }
    return Column(
      children: [
        for (final c in calls)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _CallCard(call: c, hasSkill: state.volunteerSkills.contains(c.skill)),
          ),
      ],
    );
  }
}

class _CallCard extends StatelessWidget {
  const _CallCard({required this.call, required this.hasSkill});

  final _VolunteerCall call;
  final bool hasSkill;

  @override
  Widget build(BuildContext context) {
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.emergencySoft,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Icon(call.icon, color: AppColors.emergency),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(call.title,
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text(call.detail, style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(call.distance, style: const TextStyle(fontWeight: FontWeight.w800)),
                  Text('${call.walkMinutes} dk',
                      style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          Tag(
            hasSkill ? 'Becerine uygun: ${call.skill}' : 'Gereken beceri: ${call.skill}',
            color: hasSkill ? AppColors.safe : AppColors.muted,
            background: hasSkill ? AppColors.safeSoft : AppColors.track,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => appState.dismissCall(call.id),
                  child: const Text('Geç'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
                  onPressed: () => appState.acceptCall(call.id),
                  child: const Text('Kabul et'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ActiveCallCard extends StatelessWidget {
  const _ActiveCallCard({required this.call});

  final _VolunteerCall call;

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: AppColors.emergencySoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.directions_run, color: AppColors.emergency, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Yoldasın: ${call.title}',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    Text('${call.distance}, yürüyerek yaklaşık ${call.walkMinutes} dk',
                        style: const TextStyle(color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(call.detail, style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text(
            'Yardım isteyen kişiye geldiğin bildirildi. AFAD ekipleri de haberdar (demo).',
            style: TextStyle(fontSize: 14, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(backgroundColor: AppColors.safe),
            onPressed: () {
              appState.completeCall();
              showMessage(context, 'Teşekkürler. Yardımın kaydedildi.');
            },
            icon: const Icon(Icons.check),
            label: const Text('Ulaştım, yardım ettim'),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: appState.cancelCall,
            child: const Text('Gidemiyorum, başkasına aktar'),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Beceriler
// ---------------------------------------------------------------------------

class _SkillRow extends StatelessWidget {
  const _SkillRow({required this.skill, required this.state});

  final _Skill skill;
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final selected = state.volunteerSkills.contains(skill.name);
    final cert = state.volunteerCerts[skill.name] ?? CertStatus.none;
    return InkWell(
      onTap: () => state.toggleSkill(skill.name),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            SizedBox(
              width: 30,
              child: Icon(skill.icon, color: selected ? AppColors.text : AppColors.muted),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    skill.name,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: selected ? AppColors.text : AppColors.muted,
                    ),
                  ),
                  if (selected && skill.needsCert)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: switch (cert) {
                        CertStatus.none => InkWell(
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            onTap: () => state.uploadCert(skill.name),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                border: Border.all(color: AppColors.info),
                                borderRadius: BorderRadius.circular(AppRadius.md),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.file_upload, size: 16, color: AppColors.info),
                                  SizedBox(width: 8),
                                  Text('Belge yükle',
                                      style: TextStyle(
                                          color: AppColors.info, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                          ),
                        CertStatus.pending => const Tag('İnceleniyor',
                            color: AppColors.warning, background: AppColors.warningSoft),
                        CertStatus.verified => const Tag('Doğrulandı',
                            color: AppColors.safe, background: AppColors.safeSoft),
                      },
                    ),
                ],
              ),
            ),
            Icon(
              selected ? Icons.check_circle : Icons.radio_button_unchecked,
              color: selected ? AppColors.safe : AppColors.border,
              size: 26,
            ),
          ],
        ),
      ),
    );
  }
}
