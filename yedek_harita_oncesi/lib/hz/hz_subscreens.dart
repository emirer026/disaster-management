import 'package:flutter/material.dart';

import 'hz_data.dart';
import 'hz_style.dart';
import 'hz_firebase.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_widgets.dart';

// Alt ekranlar: çanta, simülasyon, gönüllü, müdahaleci, ilk yardım, ihtiyaç,
// yakınımdakiler, tehlike haritası, alan ekipmanları.

/// Alt ekran iskeleti: başlık sabit, içerik kayar.
class SubPage extends StatelessWidget {
  const SubPage({super.key, required this.title, required this.onBack, required this.children, this.gap = 20});

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubHeader(title: title, onBack: onBack),
        Expanded(
          child: ScrollFrame(
            child: VStack(
              gap: gap,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: children,
            ),
          ),
        ),
      ],
    );
  }
}

/// Kaydırılan alan (kaydırma çubuğu gizli, no-scrollbar).
class ScrollFrame extends StatelessWidget {
  const ScrollFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(child: child),
    );
  }
}

/// Fotoğraflı başlık kartı (h-44 vb.).
class PhotoHero extends StatelessWidget {
  const PhotoHero({
    super.key,
    required this.photo,
    required this.height,
    required this.shadeFrom,
    required this.shadeVia,
    required this.bottom,
    this.topRight,
    this.topLeft,
    this.bottomInset = 16,
    this.sideInset = 16,
  });

  final String photo;
  final double height;
  final Color shadeFrom;
  final Color shadeVia;
  final Widget bottom;
  final Widget? topRight;
  final Widget? topLeft;
  final double bottomInset;
  final double sideInset;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), boxShadow: Sh.sm),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned.fill(child: SmartImage(photo)),
            BottomShade(from: shadeFrom, via: shadeVia),
            if (topLeft != null) Positioned(top: 14, left: 14, child: topLeft!),
            if (topRight != null) Positioned(top: 14, right: 14, child: topRight!),
            Positioned(left: sideInset, right: sideInset, bottom: bottomInset, child: bottom),
          ],
        ),
      ),
    );
  }
}

/// Seçilebilir hap filtre (Tümü, Su & Gıda ...).
class FilterPill extends StatelessWidget {
  const FilterPill({super.key, required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: null,
      hoverColor: active ? null : C.stone100,
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? C.stone900 : C.white,
          borderRadius: BorderRadius.circular(99),
          boxShadow: active ? Sh.sm : null,
        ),
        child: Text(label, style: ts(Fs.xs, w: w6, c: active ? C.white : C.stone600)),
      ),
    );
  }
}

/// "Hayati tehlike varsa önce 112'yi ara." şeridi.
class Call112Strip extends StatelessWidget {
  const Call112Strip({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(color: C.rose50, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          const Icon(Lu.alertTriangle, size: 16, color: C.rose600),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Hayati tehlike varsa önce 112’yi ara.', style: ts(Fs.xs, w: w5, c: C.rose900)),
          ),
          const SizedBox(width: 12),
          Pressable(
            onTap: s.call112,
            pressScale: 0.95,
            child: Pill(
              color: C.rose600,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text('112’yi ara', style: ts(Fs.xs, w: w7, c: C.white)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Tam genişlikte ana düğme.
class BigButton extends StatelessWidget {
  const BigButton({
    super.key,
    required this.label,
    required this.onTap,
    required this.color,
    this.icon,
    this.textColor = C.white,
    this.radius = 16,
    this.vertical = 16,
    this.shadow,
    this.fontSize = Fs.sm,
    this.weight = w6,
  });

  final String label;
  final VoidCallback? onTap;
  final Color color;
  final IconData? icon;
  final Color textColor;
  final double radius;
  final double vertical;
  final List<BoxShadow>? shadow;
  final double fontSize;
  final FontWeight weight;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: onTap == null ? null : 0.98,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.symmetric(vertical: vertical, horizontal: 16),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(radius),
          boxShadow: shadow,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: textColor),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(label, textAlign: TextAlign.center, style: ts(fontSize, w: weight, c: textColor)),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// AKILLI AFET ÇANTASI
// ============================================================================

class BagScreen extends StatelessWidget {
  const BagScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final items = s.bagFilter == 'Tümü' ? s.bagItems : s.bagItems.where((i) => i.category == s.bagFilter).toList();
    final count = s.bagCheckedCount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SubHeader(title: s.contextInfo.bagTitle, onBack: () => s.setSubScreen(null)),
        Expanded(
          child: ScrollFrame(
            child: Padding(
              padding: const EdgeInsets.only(top: 8, bottom: 40),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: PhotoHero(
                      photo: Photos.emergencyBag,
                      height: 176,
                      shadeFrom: op(C.stone950, 75),
                      shadeVia: op(C.stone900, 25),
                      bottom: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('3 Kişilik Hane + 1 Evcil Hayvan'.toUpperCase(),
                                        style: ts(Fs.x11, w: w6, c: op(C.amber200, 95), ls: wider(Fs.x11))),
                                    const SizedBox(height: 2),
                                    Text('Çanta Hazırlığın',
                                        style: ts(Fs.xl, w: w7, c: C.white, ls: tight(Fs.xl))),
                                  ],
                                ),
                              ),
                              Text.rich(
                                TextSpan(children: [
                                  TextSpan(text: '$count', style: ts(Fs.x2l, w: w7, c: C.white)),
                                  TextSpan(
                                      text: '/${s.bagItems.length}', style: ts(Fs.sm, c: op(C.white, 75))),
                                ]),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          ThinBar(value: count / s.bagItems.length, track: op(C.white, 25), fill: C.amber400),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
                    child: Row(
                      children: [
                        for (final cat in bagCategories) ...[
                          if (cat != bagCategories.first) const SizedBox(width: 8),
                          FilterPill(label: cat, active: s.bagFilter == cat, onTap: () => s.setBagFilter(cat)),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: DividedCard(children: [
                      for (final item in items)
                        Pressable(
                          onTap: () => s.toggleBagItem(item.id),
                          pressScale: null,
                          pressedColor: C.stone50,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: item.checked ? C.amber500 : op(C.stone50, 50),
                                    border: item.checked ? null : Border.all(color: C.stone200, width: 2),
                                  ),
                                  child: item.checked
                                      ? const Icon(Lu.check, size: 14, color: C.white, weight: 900)
                                      : null,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.name,
                                        style: ts(
                                          Fs.sm,
                                          w: w5,
                                          c: item.checked ? C.stone400 : C.stone800,
                                          deco: item.checked ? TextDecoration.lineThrough : null,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(item.category, style: ts(Fs.x11, c: C.stone400)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ]),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// AFET SİMÜLASYONU
// ============================================================================

class SimulationScreen extends StatelessWidget {
  const SimulationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final current = simulationSteps[s.simIndex];
    final picked = s.simSelected == null ? null : current.options.firstWhere((o) => o.id == s.simSelected);
    final last = s.simIndex == simulationSteps.length - 1;

    return SubPage(
      title: s.contextInfo.simTitle,
      onBack: s.closeSimulation,
      gap: 0,
      children: [
        Row(
          children: [
            for (var i = 0; i < simulationSteps.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  height: 6,
                  decoration: BoxDecoration(
                    color: i < s.simIndex ? C.emerald500 : (i == s.simIndex ? C.amber500 : C.stone200),
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        PhotoHero(
          photo: current.photo,
          height: 208,
          shadeFrom: op(C.stone950, 80),
          shadeVia: op(C.stone900, 20),
          topLeft: Pill(
            color: op(C.white, 90),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Text(current.phase, style: ts(Fs.x11, w: w7, c: C.stone800)),
          ),
          bottom: Text(current.title, style: ts(Fs.lg, w: w7, c: C.white, h: 1.375)),
        ),
        const SizedBox(height: 20),
        for (final opt in current.options) ...[
          if (opt != current.options.first) const SizedBox(height: 12),
          _SimOptionCard(opt: opt, selected: s.simSelected, onTap: () => s.pickSimOption(opt.id)),
        ],
        if (picked != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: picked.correct ? C.emerald50 : C.amber50,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(picked.correct ? 'Harika refleks!' : 'Dikkat etmelisin:',
                    style: ts(Fs.sm, w: w6, c: picked.correct ? C.emerald900 : C.amber950, h: 1.625)),
                const SizedBox(height: 4),
                Text(picked.feedback,
                    style: ts(Fs.sm, c: picked.correct ? C.emerald900 : C.amber950, h: 1.625)),
                const SizedBox(height: 16),
                BigButton(
                  label: last ? 'Simülasyonu Tamamla' : 'Sonraki Senaryoya Geç',
                  onTap: s.nextSimStep,
                  color: C.stone900,
                  radius: 12,
                  vertical: 12,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SimOptionCard extends StatelessWidget {
  const _SimOptionCard({required this.opt, required this.selected, required this.onTap});

  final SimOption opt;
  final String? selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    Color bg = C.white;
    Color fg = C.stone800;
    Border? border;
    List<BoxShadow>? shadow = Sh.card12;
    if (selected != null) {
      shadow = null;
      if (opt.correct) {
        bg = C.emerald50;
        fg = C.emerald950;
        border = Border.all(color: op(C.emerald500, 70), width: 2);
      } else if (selected == opt.id) {
        bg = C.rose50;
        fg = C.rose950;
        border = Border.all(color: op(C.rose400, 70), width: 2);
      } else {
        bg = op(C.white, 60);
        fg = C.stone400;
      }
    }
    return Pressable(
      onTap: onTap,
      pressScale: null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.all(border == null ? 16 : 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: border,
          boxShadow: shadow,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 2),
              width: 24,
              height: 24,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
              child: Text(opt.id.toUpperCase(), style: ts(Fs.xs, w: w7, c: C.stone700, h: 1)),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(opt.label, style: ts(Fs.sm, w: w5, c: fg, h: 1.625))),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// GÖNÜLLÜ MÜDAHALECİ OL
// ============================================================================

class VolunteerScreen extends StatelessWidget {
  const VolunteerScreen({super.key});

  static const _steps = [
    ('1', 'Becerilerini seç', 'İlk yardım, KPR, arama kurtarma veya psikolojik destek.'),
    ('2', 'Belgeni yükle', 'Sağlık veya AFAD gönüllülük sertifikan hızla doğrulanır.'),
    ('3', 'Çağrıyı kabul et', '500 metre çevrende biri yardım istediğinde anlık bildirim gelir.'),
  ];

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final up = s.volunteerDocUploaded;

    return SubPage(
      title: 'Gönüllü müdahaleci',
      onBack: () => s.setSubScreen(null),
      gap: 24,
      children: [
        PhotoHero(
          photo: Photos.volunteerBanner,
          height: 224,
          shadeFrom: op(C.stone950, 85),
          shadeVia: op(C.stone900, 30),
          bottomInset: 20,
          sideInset: 20,
          bottom: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Pill(
                color: op(C.emerald500, 90),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Lu.shieldCheck, size: 14, color: C.white),
                    const SizedBox(width: 6),
                    Text('Mahalle Dayanışma Ağı', style: ts(Fs.x11, w: w6, c: C.white)),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text('Yakınındakilere ilk sen ulaş',
                  style: ts(Fs.x2l, w: w7, c: C.white, h: 1.25, ls: tight(Fs.x2l))),
              const SizedBox(height: 6),
              Text(
                'Ekipler gelene kadar geçen ilk dakikalar hayat kurtarır. Eğitimin varsa yakınında yardım isteyen olduğunda sana haber verelim.',
                style: ts(Fs.xs, c: op(C.white, 85), h: 1.625),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Nasıl çalışır?'),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: whiteCard(24),
              child: VStack(gap: 20, children: [
                for (final st in _steps)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 2),
                        width: 28,
                        height: 28,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(color: C.emerald50, shape: BoxShape.circle),
                        child: Text(st.$1, style: ts(Fs.xs, w: w7, c: C.emerald700, h: 1)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(st.$2, style: ts(Fs.sm, w: w6)),
                            const SizedBox(height: 2),
                            Text(st.$3, style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                          ],
                        ),
                      ),
                    ],
                  ),
              ]),
            ),
          ],
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Becerilerin'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final skill in volunteerSkillOptions)
                  Pressable(
                    onTap: () => s.toggleSkill(skill),
                    pressScale: null,
                    hoverColor: s.volunteerSkills.contains(skill) ? null : C.stone100,
                    borderRadius: BorderRadius.circular(99),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: s.volunteerSkills.contains(skill) ? C.emerald600 : C.white,
                        borderRadius: BorderRadius.circular(99),
                        boxShadow: s.volunteerSkills.contains(skill) ? Sh.sm : null,
                      ),
                      child: Text(
                        '${s.volunteerSkills.contains(skill) ? '✓ ' : ''}$skill',
                        style: ts(Fs.xs, w: w6, c: s.volunteerSkills.contains(skill) ? C.white : C.stone600),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Pressable(
          onTap: () => _pickDocument(context, s),
          pressScale: null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: up ? C.emerald50 : C.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: up ? null : Sh.card12,
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(12)),
                  child: Icon(up ? Lu.checkCircle2 : Lu.upload, size: 20, color: up ? C.emerald600 : C.stone600),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(up ? '${s.volunteerDocType} belgesi' : 'Eğitim belgeni ekle',
                          style: ts(Fs.sm, w: w6, c: up ? C.emerald800 : C.stone700)),
                      Text(
                          up
                              ? (s.volunteerDocNumber.isEmpty
                                  ? 'Yetkili doğrulayacak'
                                  : 'Belge no: ${s.volunteerDocNumber}')
                              : 'Kızılay, AFAD veya Sağlık Bakanlığı belgesi',
                          style: ts(Fs.xs, c: C.stone500)),
                    ],
                  ),
                ),
                const Icon(Lu.chevronRight, size: 16, color: C.stone400),
              ],
            ),
          ),
        ),
        if (s.myApplication != null)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
            child: Row(
              children: [
                const Icon(Lu.clock, size: 16, color: C.stone500),
                const SizedBox(width: 8),
                Expanded(
                  child: Text('Başvuru durumun: ${applicationStatuses[s.myApplication!.status]}',
                      style: ts(Fs.xs, w: w6, c: C.stone600)),
                ),
              ],
            ),
          ),
        BigButton(
          label: s.isVolunteerRegistered ? 'Başvurumu Güncelle' : 'Gönüllü Müdahaleci Ol',
          icon: Lu.award,
          onTap: s.registerVolunteer,
          color: C.emerald600,
          shadow: Sh.lg(op(C.emerald600, 20)),
        ),
      ],
    );
  }
}

// ============================================================================
// EN YAKIN MÜDAHALECİ
// ============================================================================

class ResponderScreen extends StatelessWidget {
  const ResponderScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final call = s.myHelpCall;

    return SubPage(
      title: 'En yakın müdahaleci',
      onBack: () => s.setSubScreen(null),
      children: [
        const Call112Strip(),
        if (call != null)
          _HelpCallCard(call: call)
        else ...[
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Ne oldu?'),
              DividedCard(children: [
                for (final r in responderReasons) _ReasonRow(reason: r, active: s.selectedReason == r.id),
              ]),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _FocusBox(
                child: HzField(
                  controller: s.responderNote,
                  hint: 'Kısa not: örneğin "3. kat, merdiven yanında"',
                  minLines: 2,
                  maxLines: 2,
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Row(
                  children: [
                    const Icon(Lu.mapPin, size: 14, color: C.emerald600),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text('Çağrın ve notun yetkiliye, atanan gönüllüye iletilir.',
                          style: ts(Fs.xs, c: C.stone500)),
                    ),
                  ],
                ),
              ),
            ],
          ),
          BigButton(
            label: 'En yakın müdahaleciyi çağır',
            icon: Lu.bell,
            onTap: s.dispatchResponder,
            color: C.rose600,
            shadow: Sh.lg(op(C.rose600, 20)),
          ),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Onaylı gönüllüler'),
            if (s.volunteers.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: whiteCard(16, Sh.card12Light),
                child: Text('Henüz onaylı gönüllü yok. Eğitimin varsa "Gönüllü müdahaleci ol" ile başvurabilirsin.',
                    style: ts(Fs.xs, c: C.stone500, h: 1.625)),
              )
            else
              VStack(gap: 10, children: [
                for (final v in s.volunteers) _VolunteerCard(v: v),
              ]),
          ],
        ),
      ],
    );
  }
}

class _HelpCallCard extends StatelessWidget {
  const _HelpCallCard({required this.call});

  final EmergencyReport call;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final assigned = call.assignedName.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: C.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [cssShadow(4, 20, -6, const Color(0x2E10B981))],
      ),
      child: VStack(gap: 16, children: [
        Row(
          children: [
            SizedBox(
              width: 56,
              height: 56,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  assigned
                      ? InitialsAvatar(HzState.initialsOf(call.assignedName), size: 56, radius: 16,
                          bg: C.emerald50, fg: C.emerald700)
                      : Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(color: C.amber50, borderRadius: BorderRadius.circular(16)),
                          child: const Icon(Lu.clock, size: 24, color: C.amber600),
                        ),
                  Positioned(
                    right: -4,
                    bottom: -4,
                    child: Container(
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        color: assigned ? C.emerald500 : C.amber500,
                        shape: BoxShape.circle,
                        border: Border.all(color: C.white, width: 2),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text((assigned ? 'Gönüllü yönlendirildi' : 'Çağrın iletildi • ${hzAgo(call.at)}').toUpperCase(),
                      style: ts(Fs.x11, w: w7, c: assigned ? C.emerald600 : C.amber700, ls: wider(Fs.x11))),
                  Text(assigned ? call.assignedName : call.title, style: ts(Fs.base, w: w7)),
                  Text(
                    assigned
                        ? (call.assignedPhone.isEmpty ? 'AFAD koordinasyon' : formatPhone(call.assignedPhone))
                        : 'Yetkili en uygun gönüllüyü atıyor',
                    style: ts(Fs.xs, c: C.stone500),
                  ),
                ],
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(12)),
          child: Text(
            assigned
                ? 'Konumun ve durum notun gönüllüyle paylaşıldı. Sakin kal, müdahaleci yaklaşıyor.'
                : 'Çağrın AFAD koordinasyonuna ulaştı. Durumun kötüleşirse beklemeden 112’yi ara.',
            style: ts(Fs.xs, c: C.stone600, h: 1.625),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: BigButton(
                label: assigned && call.assignedPhone.isNotEmpty ? 'Mesaj Gönder' : '112’yi ara',
                onTap: assigned && call.assignedPhone.isNotEmpty
                    ? () => showNewMessageSheet(context, initialPhone: call.assignedPhone)
                    : s.call112,
                color: C.stone900,
                radius: 12,
                vertical: 12,
                fontSize: Fs.xs,
              ),
            ),
            const SizedBox(width: 10),
            Pressable(
              onTap: s.cancelHelpCall,
              pressScale: null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(12)),
                child: Text('İptal', style: ts(Fs.xs, w: w6, c: C.stone600)),
              ),
            ),
          ],
        ),
      ]),
    );
  }
}

class _VolunteerCard extends StatelessWidget {
  const _VolunteerCard({required this.v});

  final VolunteerProfile v;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final me = v.uid == s.uid;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: whiteCard(16, Sh.card12Light),
      child: Row(
        children: [
          InitialsAvatar(HzState.initialsOf(v.name), size: 48, radius: 16, bg: C.emerald50, fg: C.emerald700),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(me ? '${v.name} (sen)' : v.name,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.sm, w: w7)),
                    ),
                    const SizedBox(width: 6),
                    const Icon(Lu.checkCircle2, size: 14, color: C.emerald500),
                  ],
                ),
                Text(v.skills.join(' • '),
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.xs, c: C.stone500)),
              ],
            ),
          ),
          if (!me && v.phone.isNotEmpty) ...[
            const SizedBox(width: 10),
            Pressable(
              onTap: () => showNewMessageSheet(context, initialPhone: v.phone),
              pressScale: 0.95,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(color: C.emerald50, shape: BoxShape.circle),
                child: const Icon(Lu.messageSquare, size: 16, color: C.emerald700),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Eğitim belgesi türü ve numarası.
Future<void> _pickDocument(BuildContext context, HzState s) async {
  var type = s.volunteerDocType.isEmpty ? certificateTypes.first : s.volunteerDocType;
  final number = TextEditingController(text: s.volunteerDocNumber);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.transparent,
    barrierColor: op(C.stone950, 40),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Material(
              color: C.white,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: VStack(gap: 14, children: [
                  Text('Eğitim belgen', style: ts(Fs.lg, w: w7)),
                  Text('Belgeni veren kurumu seç ve belge numarasını yaz; yetkili doğrular.',
                      style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final t in certificateTypes)
                        FilterPill(label: t, active: type == t, onTap: () => setLocal(() => type = t)),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
                    child: HzField(controller: number, hint: 'Belge / sertifika numarası'),
                  ),
                  Pressable(
                    onTap: () {
                      s.setVolunteerDocument(type, number.text);
                      Navigator.of(ctx).pop();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: C.stone900, borderRadius: BorderRadius.circular(16)),
                      child: Text('Kaydet', style: ts(Fs.sm, w: w6, c: C.white)),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  number.dispose();
}

class _ReasonRow extends StatelessWidget {
  const _ReasonRow({required this.reason, required this.active});

  final ResponderReason reason;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return Pressable(
      onTap: () => s.selectReason(reason.id),
      pressScale: null,
      hoverColor: active ? null : op(C.stone50, 60),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        color: active ? op(C.rose50, 50) : C.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: active ? C.rose100 : C.stone100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(reason.icon, size: 20, color: active ? C.rose600 : C.stone600),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(reason.title, style: ts(Fs.sm, w: w6)),
                  const SizedBox(height: 2),
                  Text('${s.volunteersWithSkill(reason.skill)} ${reason.sub} becerili gönüllü kayıtlı',
                      style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Container(
              width: 20,
              height: 20,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active ? C.rose600 : C.transparent,
                border: Border.all(color: active ? C.rose600 : C.stone300, width: 2),
              ),
              child: active
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(color: C.white, shape: BoxShape.circle),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

/// Odaklanınca hafif halka çıkan beyaz yazı kutusu.
class _FocusBox extends StatefulWidget {
  const _FocusBox({required this.child, this.ring = C.rose500});

  final Widget child;
  final Color ring;

  @override
  State<_FocusBox> createState() => _FocusBoxState();
}

class _FocusBoxState extends State<_FocusBox> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (f) => setState(() => _focused = f),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: C.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            ...Sh.card12,
            if (_focused) BoxShadow(color: op(widget.ring, 30), spreadRadius: 2),
          ],
        ),
        child: widget.child,
      ),
    );
  }
}

// ============================================================================
// İLK YARDIM ASİSTANI
// ============================================================================

class FirstAidScreen extends StatelessWidget {
  const FirstAidScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final active = s.activeFirstAid;

    if (active != null) {
      return SubPage(
        title: active.title,
        onBack: () => s.openFirstAid(null),
        children: [
          PhotoHero(
            photo: active.photo,
            height: 192,
            shadeFrom: op(C.stone950, 75),
            shadeVia: op(C.stone900, 20),
            bottom: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Pill(
                  color: C.rose500,
                  child: Text('Adım Adım Rehber'.toUpperCase(),
                      style: ts(Fs.x10, w: w7, c: C.white, ls: wider(Fs.x10))),
                ),
                const SizedBox(height: 6),
                Text(active.title, style: ts(Fs.xl, w: w7, c: C.white)),
                const SizedBox(height: 2),
                Text(active.subtitle, style: ts(Fs.xs, c: op(C.white, 80))),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: whiteCard(24),
            child: VStack(gap: 16, children: [
              for (var i = 0; i < active.steps.length; i++)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 2),
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(color: C.rose50, shape: BoxShape.circle),
                      child: Text('${i + 1}', style: ts(Fs.xs, w: w7, c: C.rose600, h: 1)),
                    ),
                    const SizedBox(width: 14),
                    Expanded(child: Text(active.steps[i], style: ts(Fs.sm, c: C.stone700, h: 1.625))),
                  ],
                ),
            ]),
          ),
          BigButton(
            label: 'Yakınımdaki Eğitimli Gönüllüyü Çağır',
            onTap: s.callVolunteerFromFirstAid,
            color: C.stone900,
            vertical: 14,
          ),
        ],
      );
    }

    final q = s.firstAidQuery.text.trim().toLowerCase();
    final filtered = firstAidTopics
        .where((t) => q.isEmpty || t.title.toLowerCase().contains(q) || t.subtitle.toLowerCase().contains(q))
        .toList();
    final hayati = filtered.where((t) => t.group == 'hayati').toList();
    final diger = filtered.where((t) => t.group == 'diger').toList();

    return SubPage(
      title: 'İlk yardım asistanı',
      onBack: () => s.setSubScreen(null),
      children: [
        const Call112Strip(),
        _FocusBox(
          ring: C.emerald500,
          child: Row(
            children: [
              const Icon(Lu.search, size: 16, color: C.stone400),
              const SizedBox(width: 12),
              Expanded(child: HzField(controller: s.firstAidQuery, hint: 'Ne oldu? Örneğin "kolu kanıyor"')),
            ],
          ),
        ),
        if (hayati.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Hayati durumlar'),
              TwoColGrid(children: [
                for (final t in hayati)
                  HoverGroup(
                    child: Pressable(
                      onTap: () => s.openFirstAid(t),
                      child: Container(
                        decoration: whiteCard(24),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SizedBox(
                              height: 96,
                              child: Stack(
                                children: [
                                  Positioned.fill(child: SmartImage(t.photo, zoomOnHover: true)),
                                  Positioned(
                                    top: 10,
                                    left: 10,
                                    child: Pill(
                                      color: op(C.rose600, 90),
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      child: Text('Acil', style: ts(Fs.x10, w: w7, c: C.white)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(t.title, style: ts(Fs.sm, w: w7, h: 1.375)),
                                  const SizedBox(height: 4),
                                  Text(t.subtitle,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: ts(Fs.x11, c: C.stone500, h: 1.625)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ]),
            ],
          ),
        if (diger.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Diğer durumlar'),
              DividedCard(children: [
                for (final t in diger)
                  Pressable(
                    onTap: () => s.openFirstAid(t),
                    pressScale: null,
                    hoverColor: op(C.stone50, 70),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          SmartImage(t.photo, width: 48, height: 48, radius: BorderRadius.circular(16)),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.title, style: ts(Fs.sm, w: w7)),
                                const SizedBox(height: 2),
                                Text(t.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ts(Fs.xs, c: C.stone500)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Icon(Lu.chevronRight, size: 16, color: C.stone400),
                        ],
                      ),
                    ),
                  ),
              ]),
            ],
          ),
      ],
    );
  }
}

// ============================================================================
// İHTİYAÇ VE DESTEK
// ============================================================================

class NeedsScreen extends StatelessWidget {
  const NeedsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final total = s.supplyTotal;

    return SubPage(
      title: 'İhtiyaç ve destek',
      onBack: () => s.setSubScreen(null),
      gap: 24,
      children: [
        PhotoHero(
          photo: Photos.aidBoxes,
          height: 160,
          shadeFrom: op(C.stone950, 80),
          shadeVia: op(C.stone900, 25),
          bottom: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('AFAD Lojistik Koordinasyon'.toUpperCase(),
                  style: ts(Fs.x11, w: w6, c: C.emerald200, ls: wider(Fs.x11))),
              const SizedBox(height: 2),
              Text('Neye ihtiyacın var?', style: ts(Fs.lg, w: w7, c: C.white)),
              Text('Seçtiğin malzemeler bulunduğun toplanma alanına yönlendirilir.',
                  style: ts(Fs.xs, c: op(C.white, 80))),
            ],
          ),
        ),
        TwoColGrid(children: [
          for (final item in supplyItems) _SupplyTile(item: item, qty: s.supplyCart[item.id] ?? 0),
        ]),
        BigButton(
          label: total > 0 ? 'Talebi Gönder ($total parça)' : 'İhtiyaçlarını seç',
          icon: Lu.package,
          onTap: total > 0 ? s.submitNeeds : null,
          color: total > 0 ? C.emerald600 : C.stone200,
          textColor: total > 0 ? C.white : C.stone400,
          shadow: total > 0 ? Sh.lg(op(C.emerald600, 20)) : null,
        ),
        if (s.submittedRequests.isNotEmpty)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Aktif Taleplerin'),
              VStack(gap: 12, children: [
                for (final req in s.submittedRequests)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: whiteCard(24),
                    child: VStack(gap: 12, children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Pill(
                            color: C.emerald50,
                            child: Text(requestStages[req.statusIndex],
                                style: ts(Fs.xs, w: w7, c: C.emerald700)),
                          ),
                          Text('${req.id} • ${req.time}', style: ts(Fs.xs, c: C.stone400)),
                        ],
                      ),
                      Text(req.items, style: ts(Fs.sm, w: w6, c: C.stone800)),
                      Row(
                        children: [
                          for (var i = 0; i < requestStages.length; i++) ...[
                            if (i > 0) const SizedBox(width: 6),
                            Expanded(
                              child: Container(
                                height: 6,
                                decoration: BoxDecoration(
                                  color: i <= req.statusIndex ? C.emerald500 : C.stone100,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      Text(
                        req.statusIndex == requestStages.length - 1
                            ? 'Talebin teslim edildi.'
                            : 'Durumu AFAD lojistik ekibi güncelliyor.',
                        style: ts(Fs.xs, c: C.stone500),
                      ),
                    ]),
                  ),
              ]),
            ],
          ),
      ],
    );
  }
}

class _SupplyTile extends StatelessWidget {
  const _SupplyTile({required this.item, required this.qty});

  final SupplyItem item;
  final int qty;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final on = qty > 0;
    return Pressable(
      onTap: on ? () {} : () => s.adjustQty(item.id, 1),
      pressScale: null,
      hoverColor: on ? null : op(C.stone50, 70),
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: EdgeInsets.all(on ? 12 : 14),
        decoration: BoxDecoration(
          color: C.white,
          borderRadius: BorderRadius.circular(16),
          border: on ? Border.all(color: C.emerald500, width: 2) : null,
          boxShadow: on ? Sh.sm : Sh.card12Light,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: item.bg, borderRadius: BorderRadius.circular(12)),
                  child: Icon(item.icon, size: 20, color: item.fg),
                ),
                if (on)
                  Row(
                    children: [
                      _QtyButton(
                        icon: Lu.minus,
                        bg: C.stone100,
                        fg: C.stone700,
                        onTap: () => s.adjustQty(item.id, -1),
                      ),
                      SizedBox(
                        width: 28,
                        child: Text('$qty', textAlign: TextAlign.center, style: ts(Fs.xs, w: w7)),
                      ),
                      _QtyButton(
                        icon: Lu.plus,
                        bg: C.emerald600,
                        fg: C.white,
                        onTap: () => s.adjustQty(item.id, 1),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            Text(item.name, style: ts(Fs.sm, w: w6)),
            Text(on ? '$qty ${item.unit} seçildi' : 'Eklemek için dokun', style: ts(Fs.x11, c: C.stone400)),
          ],
        ),
      ),
    );
  }
}

class _QtyButton extends StatelessWidget {
  const _QtyButton({required this.icon, required this.bg, required this.fg, required this.onTap});

  final IconData icon;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: null,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
        child: Icon(icon, size: 14, color: fg),
      ),
    );
  }
}

// ============================================================================
// YAKINIMDAKİLER
// ============================================================================

class NearbyScreen extends StatelessWidget {
  const NearbyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final shown = s.nearbyCat == 'Tümü' ? nearbyPlaces : nearbyPlaces.where((p) => p.type == s.nearbyCat).toList();

    return SubPage(
      title: 'Yakınımdakiler',
      onBack: () => s.setSubScreen(null),
      children: [
        PhotoHero(
          photo: Photos.cityPark,
          height: 176,
          shadeFrom: op(C.stone950, 65),
          shadeVia: C.transparent,
          bottomInset: 14,
          bottom: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Çevrendeki Güvenli Noktalar', style: ts(Fs.sm, w: w7, c: C.white)),
              Text('Yürüme mesafesine göre sıralandı', style: ts(Fs.xs, c: op(C.white, 80))),
            ],
          ),
        ),
        Row(
          children: [
            for (final cat in const ['Tümü', 'Toplanma', 'Eczane', 'Hastane']) ...[
              if (cat != 'Tümü') const SizedBox(width: 8),
              FilterPill(label: cat, active: s.nearbyCat == cat, onTap: () => s.setNearbyCat(cat)),
            ],
          ],
        ),
        DividedCard(children: [
          for (final p in shown)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.type.toUpperCase(), style: ts(Fs.x10, w: w7, c: C.emerald600, ls: wider(Fs.x10))),
                        const SizedBox(height: 2),
                        Text(p.name, style: ts(Fs.sm, w: w7)),
                        const SizedBox(height: 2),
                        Text(p.status, style: ts(Fs.xs, c: C.stone500)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Pressable(
                    onTap: () => s.showToast('${p.name} için yürüme rotası açıldı.'),
                    pressScale: null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(color: C.emerald50, borderRadius: BorderRadius.circular(12)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(p.dist, style: ts(Fs.xs, w: w7, c: C.emerald700)),
                          Text(p.walk, style: ts(Fs.x10, w: w5, c: op(C.emerald600, 80))),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ]),
      ],
    );
  }
}

// ============================================================================
// TEHLİKE HARİTASI
// ============================================================================

class HazardScreen extends StatelessWidget {
  const HazardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return SubPage(
      title: 'Tehlike haritası',
      onBack: () => s.setSubScreen(null),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SectionLabel('Hızlı Tehlike Bildir', bottom: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in const ['Yol çöktü', 'Gaz kaçağı', 'Kopan elektrik teli', 'Hasarlı bina'])
                  Pressable(
                    onTap: () => s.quickHazard(item),
                    pressScale: 0.95,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: whiteCard(16, Sh.chip),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Lu.plus, size: 14, color: C.amber600),
                          const SizedBox(width: 6),
                          Text(item, style: ts(Fs.xs, w: w6, c: C.stone800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        DividedCard(children: [
          for (final h in s.hazards)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: h.high ? C.rose50 : C.amber50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Lu.alertTriangle, size: 20, color: h.high ? C.rose600 : C.amber600),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: Text(h.title, style: ts(Fs.sm, w: w7))),
                            const SizedBox(width: 8),
                            Text(h.time, style: ts(Fs.x11, c: C.stone400)),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text('${h.location} • ${h.distance}', style: ts(Fs.xs, c: C.stone500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ]),
      ],
    );
  }
}

// ============================================================================
// ALAN EKİPMANLARI
// ============================================================================

class EquipmentScreen extends StatelessWidget {
  const EquipmentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return SubPage(
      title: 'Alan ekipmanları',
      onBack: () => s.setSubScreen(null),
      children: [
        PhotoHero(
          photo: Photos.campShelter,
          height: 176,
          shadeFrom: op(C.stone950, 75),
          shadeVia: op(C.stone900, 20),
          bottom: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Millet Bahçesi Toplanma Alanı'.toUpperCase(),
                  style: ts(Fs.x11, w: w6, c: C.emerald200, ls: wider(Fs.x11))),
              const SizedBox(height: 2),
              Text('Anlık Altyapı ve Ekipman', style: ts(Fs.lg, w: w7, c: C.white)),
            ],
          ),
        ),
        DividedCard(children: [
          for (final e in equipmentList)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.name, style: ts(Fs.sm, w: w6)),
                        const SizedBox(height: 2),
                        Text(e.status, style: ts(Fs.xs, c: C.stone500)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(color: e.ok ? C.emerald500 : C.amber400, shape: BoxShape.circle),
                  ),
                ],
              ),
            ),
        ]),
      ],
    );
  }
}
