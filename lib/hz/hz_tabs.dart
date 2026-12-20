import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'hz_corridor.dart';
import 'hz_data.dart';
import 'hz_firebase.dart';
import 'hz_geo.dart';
import 'hz_style.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_widgets.dart';

// Beş ana sekme: Önce, Anında, Sonra, Mesajlar, Profil.

// ============================================================================
// ÖNCE
// ============================================================================

class OnceTab extends StatelessWidget {
  const OnceTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final ctx = s.contextInfo;
    final progress = s.completedModules / 3;

    return VStack(
      gap: 24,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // Selam + afet türü
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: VStack(gap: 16, children: [
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Pressable(
                      onTap: () => s.handleTabChange('profil'),
                      pressScale: null,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(color: C.white, width: 2),
                              boxShadow: Sh.sm,
                            ),
                            child: InitialsAvatar(s.initials, size: 44),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Afet gelmeden hazırlıklı ol', style: ts(Fs.xs, w: w5, c: C.stone500)),
                              Text('Merhaba ${s.firstName}',
                                  style: ts(17, w: w7, ls: tight(17), h: 1.375)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    SosButton(pulse: true, onTap: () => s.setSosOpen(true)),
                    const SizedBox(width: 8),
                    Pressable(
                      onTap: () => s.handleTabChange('mesajlar'),
                      pressScale: null,
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.round),
                        child: Stack(
                          children: [
                            const Center(child: Icon(Lu.bell, size: 18, color: C.stone700)),
                            if (s.unreadTotal > 0)
                              Positioned(
                                top: 6,
                                right: 8,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: C.rose500,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: C.white, width: 2),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                for (final d in disasterContexts) ...[
                  if (d != disasterContexts.first) const SizedBox(width: 8),
                  _DisasterPill(ctx: d, active: s.disasterType == d.id, onTap: () => s.setDisaster(d.id)),
                ],
              ],
            ),
          ]),
        ),

        // Fotoğraflı ana kart
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            height: 240,
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(28), boxShadow: Sh.hero),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(28),
              child: Stack(
                children: [
                  Positioned.fill(child: SmartImage(ctx.heroPhoto)),
                  BottomShade(from: op(C.stone950, 85), via: op(C.stone900, 30), to: op(C.stone900, 10)),
                  Positioned(
                    top: 16,
                    left: 16,
                    right: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Pill(
                            color: op(C.white, 20),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                            child: Text(ctx.eyebrow,
                                style: ts(Fs.x10, w: w7, c: C.white, ls: wider(Fs.x10))),
                            ),
                          ),
                        ),
                        Pill(
                          color: op(C.white, 95),
                          shadow: Sh.sm,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: Text('Hazırlık ${s.completedModules}/3', style: ts(Fs.xs, w: w7)),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 16,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(ctx.heroTitle,
                            style: ts(21, w: w7, c: C.white, h: 1.25, ls: tight(21))),
                        const SizedBox(height: 6),
                        Text(ctx.heroSub, style: ts(Fs.xs, c: op(C.white, 80), h: 1.625)),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: ThinBar(
                                value: progress < 0.12 ? 0.12 : progress,
                                track: op(C.white, 25),
                                fill: C.amber400,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Pressable(
                              onTap: () => s.setSubScreen(s.simulationDone || !s.hasSimulation ? 'bag' : 'simulation'),
                              pressScale: 0.95,
                              child: Pill(
                                color: C.white,
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                child: Text('Devam et', style: ts(Fs.xs, w: w7)),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Hazırlık adımları (yana kayan kartlar)
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('Hazırlık Adımların', style: ts(15, w: w7, ls: tight(15))),
                  Text('Kaydır →', style: ts(Fs.xs, w: w5, c: C.stone400)),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _StepCard(
                      photo: Photos.survivalGear,
                      onTap: () => s.setSubScreen('bag'),
                      chip: Pill(
                        color: op(C.white, 95),
                        shadow: Sh.sm,
                        child: Text('${s.bagCheckedCount}/${s.bagItems.length} hazır',
                            style: ts(Fs.x11, w: w7, c: C.amber700)),
                      ),
                      title: ctx.bagTitle,
                      sub: 'Hanene ve evcil hayvanına göre özelleştirilmiş liste',
                      bar: s.bagCheckedCount / s.bagItems.length,
                    ),
                    if (s.hasSimulation) const SizedBox(width: 14),
                    if (s.hasSimulation)
                    _StepCard(
                      photo: s.disasterType == 'yangin' ? Photos.fireRescue : Photos.cprRescue,
                      onTap: () => s.setSubScreen('simulation'),
                      chip: Pill(
                        color: s.simulationDone ? C.emerald500 : op(C.white, 95),
                        shadow: Sh.sm,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: s.simulationDone
                              ? [
                                  const Icon(Lu.check, size: 12, color: C.white),
                                  const SizedBox(width: 4),
                                  Text('Tamamlandı', style: ts(Fs.x11, w: w7, c: C.white)),
                                ]
                              : [
                                  const PlayFilled(size: 12, color: C.stone800),
                                  const SizedBox(width: 4),
                                  Text('2 dk pratik', style: ts(Fs.x11, w: w7, c: C.stone800)),
                                ],
                        ),
                      ),
                      title: ctx.simTitle,
                      sub: ctx.simSub,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        // Pratik rehberler
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Senin İçin Pratik Rehberler', style: ts(15, w: w7, ls: tight(15))),
              const SizedBox(height: 12),
              DividedCard(children: [
                _GuideRow(
                  photo: Photos.parkAerial,
                  title: 'Toplanma alanını önceden tanı',
                  sub: s.map.places.isEmpty
                      ? 'Yakınındaki toplanma alanlarını ve hastaneleri gör'
                      : (s.map.myPoint == null
                          ? s.map.places.first.name
                          : '${s.map.placesByDistance.first.name} • '
                              '${distanceText(metersBetween(s.map.myPoint!, s.map.placesByDistance.first.point))}'),
                  onTap: () => s.setSubScreen('nearby'),
                ),
                _GuideRow(
                  photo: Photos.firstAid,
                  title: ctx.tipTitle,
                  sub: ctx.tipSub,
                  onTap: () => s.setSubScreen('firstAid'),
                ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

class _DisasterPill extends StatelessWidget {
  const _DisasterPill({required this.ctx, required this.active, required this.onTap});

  final DisasterContext ctx;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = active ? C.white : C.stone600;
    return Pressable(
      onTap: onTap,
      pressScale: null,
      hoverColor: active ? null : op(C.stone100, 80),
      borderRadius: BorderRadius.circular(99),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? C.stone900 : C.white,
          borderRadius: BorderRadius.circular(99),
          boxShadow: active ? Sh.sm : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ctx.icon, size: 14, color: fg),
            const SizedBox(width: 6),
            Text(ctx.label, style: ts(Fs.xs, w: w6, c: fg)),
          ],
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this.photo,
    required this.onTap,
    required this.chip,
    required this.title,
    required this.sub,
    this.bar,
  });

  final String photo;
  final VoidCallback onTap;
  final Widget chip;
  final String title;
  final String sub;
  final double? bar;

  @override
  Widget build(BuildContext context) {
    return HoverGroup(
      child: Pressable(
        onTap: onTap,
        child: Container(
          width: 240,
          decoration: whiteCard(24, Sh.feature),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                height: 128,
                child: Stack(
                  children: [
                    const Positioned.fill(child: SizedBox()),
                    Positioned.fill(child: SmartImage(photo, zoomOnHover: true)),
                    Positioned(top: 12, left: 12, child: chip),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: ts(Fs.sm, w: w7)),
                    const SizedBox(height: 4),
                    Text(sub, style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                    if (bar != null) ...[
                      const SizedBox(height: 12),
                      ThinBar(value: bar!, track: C.stone100, fill: C.amber500),
                    ],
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

class _GuideRow extends StatelessWidget {
  const _GuideRow({required this.photo, required this.title, required this.sub, required this.onTap});

  final String photo;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: null,
      hoverColor: op(C.stone50, 70),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            SmartImage(photo, width: 56, height: 56, radius: BorderRadius.circular(16)),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ts(Fs.sm, w: w7)),
                  const SizedBox(height: 2),
                  Text(sub, style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            const Icon(Lu.chevronRight, size: 16, color: C.stone400),
          ],
        ),
      ),
    );
  }
}

/// SOS hapı (rose-50 zemin, kırmızı nokta).
class SosButton extends StatelessWidget {
  const SosButton({super.key, required this.onTap, this.pulse = false});

  final VoidCallback onTap;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: pulse ? 0.95 : null,
      child: Pill(
        color: C.rose50,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            pulse
                ? const PulseDot(color: C.rose500)
                : Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(color: C.rose500, shape: BoxShape.circle),
                  ),
            const SizedBox(width: 6),
            Text('SOS', style: ts(Fs.xs, w: w7, c: C.rose600)),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// ANINDA
// ============================================================================

class AnindaTab extends StatelessWidget {
  const AnindaTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final safe = s.isSafeReported;

    return VStack(
      gap: 20,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Pill(
                      color: C.rose50,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const PingDot(color: C.rose500),
                          const SizedBox(width: 8),
                          Text('Afet Anı Modu', style: ts(Fs.x11, w: w7, c: C.rose700)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text('Sakin ol, önce kendini güvene al',
                        style: ts(Fs.xl, w: w7, ls: tight(Fs.xl))),
                  ],
                ),
              ),
              Pressable(
                onTap: s.call112,
                pressScale: 0.95,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: C.rose600,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: Sh.md(op(C.rose600, 20)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Lu.phone, size: 14, color: C.white),
                      const SizedBox(width: 6),
                      Text('112', style: ts(Fs.xs, w: w7, c: C.white)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        // Binadan çıktım / güvendeyim
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Pressable(
            onTap: s.handleToggleSafe,
            pressScale: 0.99,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: safe ? C.emerald600 : C.white,
                borderRadius: BorderRadius.circular(26),
                border: safe ? null : Border.all(color: op(C.emerald500, 40), width: 2),
                boxShadow: safe ? Sh.lg(op(C.emerald600, 20)) : Sh.sm,
              ),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: safe ? op(C.white, 20) : C.emerald50,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(Lu.checkCircle2, size: 24, color: safe ? C.white : C.emerald600),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(safe ? 'Binadan çıktım, güvendeyim' : 'Binadan çıktım bildir',
                            style: ts(Fs.base, w: w7, c: safe ? C.white : C.stone900, h: 1.25)),
                        const SizedBox(height: 4),
                        Text(
                          safe
                              ? 'Bildirildi (${s.safeTime}) • Ailene ve AFAD\'a iletildi'
                              : 'Tek dokunuşla ailene ve AFAD ekiplerine konum gönder',
                          style: ts(Fs.xs, c: safe ? C.emerald100 : C.stone500),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Pill(
                    color: safe ? op(C.white, 20) : C.emerald600,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    child: Text(safe ? 'Geri al' : 'Bildir', style: ts(Fs.xs, w: w7, c: C.white)),
                  ),
                ],
              ),
            ),
          ),
        ),

        // En yakın toplanma alanı
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Pressable(
            onTap: () => s.setSubScreen('nearby'),
            pressScale: 0.99,
            child: Container(
              decoration: whiteCard(26, Sh.feature),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    height: 144,
                    child: Stack(
                      children: [
                        const Positioned.fill(child: SmartImage(Photos.parkAerial)),
                        BottomShade(from: op(C.stone950, 60), via: C.transparent),
                        Center(
                          child: Pill(
                            color: op(C.white, 95),
                            shadow: Sh.md(),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Lu.mapPin, size: 14, color: C.emerald700),
                                const SizedBox(width: 6),
                                Text('Millet Bahçesi', style: ts(Fs.xs, w: w7, c: C.emerald700)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('En Yakın Toplanma Alanı'.toUpperCase(),
                                  style: ts(Fs.x11, w: w7, c: C.emerald600, ls: wider(Fs.x11))),
                              const SizedBox(height: 2),
                              Text('Toplanma alanı • 1,2 km (yürüyerek ~15 dk)', style: ts(Fs.sm, w: w7)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          width: 36,
                          height: 36,
                          decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                          child: const Icon(Lu.navigation, size: 16, color: C.stone700),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Acil yardım bildir
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Acil Yardım Bildir', style: ts(15, w: w7)),
                  Text('Konum otomatik eklenir', style: ts(Fs.xs, c: C.stone400)),
                ],
              ),
              const SizedBox(height: 12),
              TwoColGrid(children: [
                for (final act in emergencyActions)
                  Pressable(
                    onTap: () => s.setTriage(act),
                    pressScale: 0.97,
                    child: Container(
                      constraints: const BoxConstraints(minHeight: 126),
                      padding: const EdgeInsets.all(16),
                      decoration: whiteCard(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration:
                                    BoxDecoration(color: act.bg, borderRadius: BorderRadius.circular(16)),
                                child: Icon(act.icon, size: 20, color: act.fg),
                              ),
                              Pill(
                                color: C.rose50,
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                child: Text('ACİL', style: ts(Fs.x10, w: w7, c: C.rose600)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(act.title, style: ts(Fs.sm, w: w7)),
                              const SizedBox(height: 2),
                              Text(act.sub, style: ts(Fs.xs, c: C.stone500)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ]),
            ],
          ),
        ),

        // Düdük ve fener
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TwoColGrid(children: [
            Pressable(
              onTap: s.toggleWhistle,
              pressScale: null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: s.whistleActive ? C.amber500 : C.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: s.whistleActive ? Sh.md(op(C.amber500, 25)) : Sh.card12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: s.whistleActive ? op(C.white, 20) : C.amber50,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(s.whistleActive ? Lu.volumeX : Lu.volume2,
                          size: 20, color: s.whistleActive ? C.white : C.amber600),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.whistleActive ? 'Düdüğü Durdur' : 'Acil Düdük',
                              style: ts(Fs.sm, w: w7, c: s.whistleActive ? C.white : C.stone800)),
                          Text('Yüksek sesli sinyal',
                              style: ts(Fs.x11, c: s.whistleActive ? C.amber100 : C.stone500)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Pressable(
              onTap: () => s.setFlashlight(true),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: whiteCard(16, Sh.card12),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(12)),
                      child: const Icon(Lu.flashlight, size: 20, color: C.stone700),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Ekran Feneri', style: ts(Fs.sm, w: w7, c: C.stone800)),
                          Text('Tam parlak ışık', style: ts(Fs.x11, c: C.stone500)),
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
    );
  }
}

// ============================================================================
// SONRA
// ============================================================================

class SonraTab extends StatelessWidget {
  const SonraTab({super.key});

  static const _tools = [
    ('needs', 'İhtiyaç ve destek', 'Su, bebek bezi, battaniye, gıda iste', Lu.package, C.emerald50, C.emerald600),
    ('nearby', 'Yakınımdakiler', 'Toplanma alanı, nöbetçi eczane, hastane', Lu.mapPin, C.sky50, C.sky600),
    ('map', 'Canlı afet haritası', 'Kapalı yol, enkaz, gaz kaçağı bildir • güvenli rota', Lu.map, C.rose50, C.rose600),
    ('corridor', 'Erişilebilir ulaşım', 'Tahliye koridoru, nakil talebi, araç sağla', Lu.accessibility, C.teal50, C.teal600),
    ('equipment', 'Alan ekipmanları', 'Toplanma alanlarında çadır, su, şarj durumu', Lu.wrench, C.indigo50, C.indigo600),
  ];

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);

    return VStack(
      gap: 24,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Toparlanma, yardım ve destek', style: ts(Fs.xs, w: w6, c: C.emerald600)),
                    const SizedBox(height: 2),
                    Text('Dayanışma Merkezi', style: ts(Fs.xl, w: w7, ls: tight(Fs.xl))),
                  ],
                ),
              ),
              SosButton(onTap: () => s.setSosOpen(true)),
            ],
          ),
        ),

        // Araç sahibine atanan nakil görevi
        if (s.map.driverTransports.any((t) => t.status == 1))
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Pressable(
              onTap: () => s.setSubScreen('corridor'),
              pressScale: 0.98,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: C.sky50, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    const Icon(Lu.truck, size: 20, color: C.sky600),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Aracına nakil görevi atandı. Ayrıntı ve rota için dokun.',
                        style: ts(Fs.xs, w: w7, c: C.sky600),
                      ),
                    ),
                    const Icon(Lu.chevronRight, size: 16, color: C.sky600),
                  ],
                ),
              ),
            ),
          ),

        // Onaylı gönüllüye düşen yardım çağrıları
        if (s.isApprovedVolunteer)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: _HelpCallsSection(),
          ),

        // İki fotoğraflı kart
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TwoColGrid(gap: 14, children: [
            _FeatureCard(
              photo: Photos.avatarParamedic,
              chip: s.volunteers.isEmpty ? 'Gönüllü bekleniyor' : '${s.volunteers.length} onaylı gönüllü',
              chipColor: C.emerald700,
              title: 'En yakın müdahaleci',
              sub: 'Eğitimli gönüllüyü çağır',
              onTap: () => s.setSubScreen('nearestResponder'),
            ),
            _FeatureCard(
              photo: Photos.firstAid,
              chip: 'Çevrimdışı',
              chipColor: C.rose600,
              title: 'İlk yardım asistanı',
              sub: 'Kanama, kırık, yanık',
              onTap: () => s.setSubScreen('firstAid'),
            ),
          ]),
        ),

        // Gönüllü müdahaleci ol
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Pressable(
            onTap: () => s.setSubScreen('volunteer'),
            pressScale: 0.99,
            child: Container(
              height: 144,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                boxShadow: [cssShadow(6, 24, -8, const Color(0x4010B981))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Stack(
                  children: [
                    const Positioned.fill(child: SmartImage(Photos.reliefTeam)),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [op(C.emerald950, 90), op(C.emerald900, 65), C.transparent],
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: LayoutBuilder(
                        builder: (context, box) => Align(
                          alignment: Alignment.centerLeft,
                          child: SizedBox(
                            width: box.maxWidth * 0.78,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Lu.award, size: 14, color: C.emerald200),
                                      const SizedBox(width: 4),
                                      Text(
                                        (s.isVolunteerRegistered ? 'Aktif Gönüllüsün' : 'Eğitimin Varsa Katıl')
                                            .toUpperCase(),
                                        style: ts(Fs.x10, w: w7, c: C.emerald200, ls: wider(Fs.x10)),
                                      ),
                                    ],
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Gönüllü müdahaleci ol',
                                          style: ts(Fs.base, w: w7, c: C.white, h: 1.375)),
                                      const SizedBox(height: 2),
                                      Text('Yakınındakilere ilk dakikalarda destek ver',
                                          style: ts(Fs.xs, c: op(C.emerald100, 90))),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.sm),
                        child: const Icon(Lu.chevronRight, size: 16, color: C.emerald700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // Çevren ve lojistik destek
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Çevren ve Lojistik Destek'),
              DividedCard(radius: 26, children: [
                for (final t in _tools)
                  Pressable(
                    onTap: () => s.setSubScreen(t.$1),
                    pressScale: null,
                    hoverColor: op(C.stone50, 70),
                    pressedColor: C.stone50,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(color: t.$5, borderRadius: BorderRadius.circular(16)),
                            child: Icon(t.$4, size: 20, color: t.$6),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(t.$2, style: ts(Fs.sm, w: w7)),
                                const SizedBox(height: 2),
                                Text(t.$3,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: ts(Fs.xs, c: C.stone500)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 14),
                          const Icon(Lu.chevronRight, size: 16, color: C.stone300),
                        ],
                      ),
                    ),
                  ),
              ]),
            ],
          ),
        ),
      ],
    );
  }
}

/// Gönüllü paneli: bekleyen çağrılar ve üstlenilenler.
class _HelpCallsSection extends StatelessWidget {
  const _HelpCallsSection();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final open = s.openHelpCalls;
    final mine = s.myAcceptedCalls;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: C.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: Sh.card,
        border: open.isEmpty ? null : Border.all(color: op(C.rose400, 50), width: 1.5),
      ),
      child: VStack(gap: 12, children: [
        Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: open.isEmpty ? C.emerald50 : C.rose50, borderRadius: BorderRadius.circular(12)),
              child: Icon(Lu.bell, size: 18, color: open.isEmpty ? C.emerald600 : C.rose600),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Gönüllü çağrıları', style: ts(Fs.sm, w: w7)),
                  Text(open.isEmpty ? 'Şu an bekleyen çağrı yok' : '${open.length} çağrı yanıt bekliyor',
                      style: ts(Fs.xs, c: open.isEmpty ? C.stone500 : C.rose600, w: w6)),
                ],
              ),
            ),
            if (open.isNotEmpty) const PulseDot(color: C.rose500),
          ],
        ),
        for (final r in mine) _HelpCallRow(call: r, mine: true),
        for (final r in open) _HelpCallRow(call: r, mine: false),
        const Divider(height: 4, color: C.stone100),
        Text('Teslimat görevlerin', style: ts(Fs.sm, w: w7)),
        const AssignmentList(),
      ]),
    );
  }
}

class _HelpCallRow extends StatelessWidget {
  const _HelpCallRow({required this.call, required this.mine});

  final EmergencyReport call;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final r = call;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: mine ? C.emerald50 : C.stone50, borderRadius: BorderRadius.circular(16)),
      child: VStack(gap: 8, children: [
        Row(
          children: [
            Expanded(child: Text(r.title, style: ts(Fs.sm, w: w7))),
            Text(hzAgo(r.at), style: ts(Fs.x11, c: C.stone400)),
          ],
        ),
        Text('${r.person} • ${r.detail} • ${r.location}', style: ts(Fs.xs, c: C.stone600)),
        if (r.note.isNotEmpty) Text('“${r.note}”', style: ts(Fs.xs, w: w5, c: C.amber950)),
        Row(
          children: [
            if (!mine)
              Expanded(
                child: Pressable(
                  onTap: () => s.acceptHelpCall(r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.rose600, borderRadius: BorderRadius.circular(12)),
                    child: Text('Kabul et, yola çıkıyorum', style: ts(Fs.xs, w: w7, c: C.white)),
                  ),
                ),
              )
            else
              Expanded(
                child: Pressable(
                  onTap: () => s.finishHelpCall(r),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: C.emerald600, borderRadius: BorderRadius.circular(12)),
                    child: Text('Tamamlandı', style: ts(Fs.xs, w: w7, c: C.white)),
                  ),
                ),
              ),
            if (r.phone.isNotEmpty) ...[
              const SizedBox(width: 8),
              _RoundIcon(icon: Lu.phone, onTap: () => s.dial(r.phone)),
              _RoundIcon(icon: Lu.messageSquare, onTap: () => showNewMessageSheet(context, initialPhone: r.phone)),
            ],
          ],
        ),
      ]),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  const _FeatureCard({
    required this.photo,
    required this.chip,
    required this.chipColor,
    required this.title,
    required this.sub,
    required this.onTap,
  });

  final String photo;
  final String chip;
  final Color chipColor;
  final String title;
  final String sub;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return HoverGroup(
      child: Pressable(
        onTap: onTap,
        child: Container(
          decoration: whiteCard(24, Sh.feature),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                height: 112,
                child: Stack(
                  children: [
                    Positioned.fill(child: SmartImage(photo, zoomOnHover: true)),
                    Positioned(
                      top: 10,
                      left: 10,
                      child: Pill(
                        color: op(C.white, 95),
                        shadow: Sh.sm,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                        child: Text(chip, style: ts(Fs.x10, w: w7, c: chipColor)),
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
                    Text(title, style: ts(Fs.sm, w: w7, h: 1.375)),
                    const SizedBox(height: 4),
                    Text(sub, style: ts(Fs.x11, c: C.stone500)),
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

// ============================================================================
// MESAJLAR
// ============================================================================

class MesajlarTab extends StatelessWidget {
  const MesajlarTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final family = s.familyMembers;
    return VStack(
      gap: 20,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Telefon numarasıyla mesajlaş', style: ts(Fs.xs, w: w5, c: C.stone500)),
                    const SizedBox(height: 2),
                    Text('Mesajlar', style: ts(Fs.xl, w: w7, ls: tight(Fs.xl))),
                  ],
                ),
              ),
              const NewMessageButton(),
            ],
          ),
        ),

        // İnternetsiz mesajlaşma
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Pressable(
            onTap: () => s.setSubScreen('mesh'),
            pressScale: 0.98,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.sky50, borderRadius: BorderRadius.circular(22)),
              child: Row(
                children: [
                  const Icon(Lu.radio, size: 22, color: C.sky600),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('İnternet yok mu? Bluetooth ile mesajlaş', style: ts(Fs.sm, w: w7, c: C.stone900)),
                        Text(
                          s.mesh.active
                              ? '${s.mesh.connectedCount} kişiye bağlısın'
                              : 'Şebeke olmadan yakındaki Akım kullanıcılarına ulaş',
                          style: ts(Fs.xs, c: C.stone600),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Lu.chevronRight, size: 16, color: C.sky600),
                ],
              ),
            ),
          ),
        ),

        // Aile durumu
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: whiteCard(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Aile Durumu'.toUpperCase(),
                        style: ts(Fs.xs, w: w7, c: C.stone400, ls: wider(Fs.xs))),
                    Text(_familySummary(s), style: ts(Fs.xs, w: w6, c: C.emerald600)),
                  ],
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _FamilyBubble(name: 'Sen', initials: s.initials, safe: s.isSafeReported, onTap: null),
                      for (final m in family) ...[
                        const SizedBox(width: 16),
                        _FamilyBubble(
                          name: m.name.split(' ').first,
                          initials: HzState.initialsOf(m.name),
                          safe: s.familyStatus[m.phone]?.safe ?? false,
                          registered: s.familyStatus.containsKey(m.phone),
                          onTap: m.phone.isEmpty ? null : () => showNewMessageSheet(context, initialPhone: m.phone),
                        ),
                      ],
                    ],
                  ),
                ),
                if (family.isEmpty) ...[
                  const SizedBox(height: 10),
                  Text('Profilinden ailenin telefon numaralarını eklersen durumlarını burada görürsün.',
                      style: ts(Fs.xs, c: C.stone500, h: 1.625)),
                ],
              ],
            ),
          ),
        ),

        // Sohbetler
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: ConversationList(),
        ),
      ],
    );
  }

  static String _familySummary(HzState s) {
    final known = s.familyMembers.where((m) => s.familyStatus.containsKey(m.phone)).toList();
    if (known.isEmpty) return s.isSafeReported ? 'Güvendesin' : '';
    final safe = known.where((m) => s.familyStatus[m.phone]!.safe).length;
    return safe == known.length && s.isSafeReported ? 'Herkes güvende' : '$safe/${known.length} güvende';
  }
}

class _FamilyBubble extends StatelessWidget {
  const _FamilyBubble({
    required this.name,
    required this.initials,
    required this.safe,
    required this.onTap,
    this.registered = true,
  });

  final String name;
  final String initials;
  final bool safe;
  final bool registered;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: onTap == null ? null : 0.95,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: safe ? C.emerald500 : C.stone200, width: 2),
            ),
            child: InitialsAvatar(initials, size: 48,
                bg: registered ? C.amber100 : C.stone100, fg: registered ? C.amber700 : C.stone500),
          ),
          const SizedBox(height: 6),
          Text(name, style: ts(Fs.xs, w: w5, c: C.stone700)),
          Text(safe ? 'Güvende' : (registered ? 'Bildirmedi' : 'Kayıtlı değil'),
              style: ts(Fs.x10, w: w6, c: safe ? C.emerald600 : C.stone400)),
        ],
      ),
    );
  }
}

/// Açık sohbet: üstte başlık, ortada mesajlar, altta hızlı yanıtlar ve yazı kutusu.
class ChatView extends StatelessWidget {
  const ChatView({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final chat = s.conversations.firstWhere((c) => c.id == s.openChatId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: op(C.white, 90),
            border: const Border(bottom: BorderSide(color: C.stone100)),
          ),
          child: Row(
            children: [
              Pressable(
                onTap: s.closeChat,
                pressScale: null,
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
                  child: const Icon(Lu.arrowLeft, size: 16, color: C.stone700),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(chat.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: ts(Fs.sm, w: w7)),
                    Text(chat.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(Fs.x11, w: w5, c: C.emerald600)),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (chat.messages.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 24),
                  child: Text('Henüz mesaj yok.', textAlign: TextAlign.center, style: ts(Fs.xs, c: C.stone400)),
                ),
              for (final m in chat.messages) ...[
                if (m != chat.messages.first) const SizedBox(height: 12),
                ChatBubble(m),
              ],
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: const BoxDecoration(
            color: C.white,
            border: Border(top: BorderSide(color: C.stone100)),
          ),
          child: Row(
            children: [
              const Icon(Lu.shieldCheck, size: 16, color: C.stone400),
              const SizedBox(width: 8),
              Expanded(
                child: Text('Bu kanal yalnızca AFAD duyuruları içindir.',
                    style: ts(Fs.xs, w: w5, c: C.stone500)),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// PROFİL
// ============================================================================

class ProfilTab extends StatelessWidget {
  const ProfilTab({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return VStack(
      gap: 24,
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: C.white, width: 2),
                  boxShadow: Sh.sm,
                ),
                child: InitialsAvatar(s.initials, size: 64, radius: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.userName, style: ts(Fs.xl, w: w7, ls: tight(Fs.xl))),
                    const SizedBox(height: 2),
                    Text('${formatPhone(s.phone)} • Hazırlık ${s.completedModules}/3',
                        style: ts(Fs.xs, c: C.stone500)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Pill(
                          color: C.rose50,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                          child: Text('Kan: ${s.bloodLabel}', style: ts(Fs.x11, w: w7, c: C.rose700)),
                        ),
                        if (s.isApprovedVolunteer) ...[
                          const SizedBox(width: 8),
                          Pill(
                            color: C.emerald50,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                            child: Text('✓ Gönüllü', style: ts(Fs.x11, w: w7, c: C.emerald700)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Acil tıbbi kimlik
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Pressable(
            onTap: () => _editMedical(context, s),
            pressScale: 0.99,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: whiteCard(26),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Lu.fileText, size: 16, color: C.rose500),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Acil Tıbbi Kimlik', style: ts(Fs.sm, w: w7))),
                      Text('Düzenle', style: ts(Fs.x11, w: w6, c: C.emerald600)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TwoColGrid(children: [
                    _InfoTile('Alerjiler', s.allergies.isEmpty ? 'Belirtilmedi' : s.allergies),
                    _InfoTile('Düzenli İlaç', s.medication.isEmpty ? 'Kayıtlı ilaç yok' : s.medication),
                  ]),
                  const SizedBox(height: 10),
                  _InfoTile('Ev adresim', s.homeAddress.isEmpty ? 'Adres eklenmedi — eklemek için dokun' : s.homeAddress),
                ],
              ),
            ),
          ),
        ),

        // Ailem ve evcil hayvanlarım
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: VStack(gap: 12, children: [
            SectionLabel('Ailem ve Evcil Hayvanlarım (${s.familyMembers.length})', bottom: 0),
            if (s.familyMembers.isNotEmpty)
              DividedCard(radius: 26, children: [
                for (final m in s.familyMembers)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m.name, style: ts(Fs.sm, w: w7)),
                              const SizedBox(height: 2),
                              Text(
                                m.phone.isEmpty
                                    ? '${m.relation} • ${m.note}'
                                    : '${formatPhone(m.phone)} • ${s.familyStatus.containsKey(m.phone) ? (s.familyStatus[m.phone]!.safe ? 'Güvende' : 'Akım kullanıcısı') : 'Akım\'a kayıtlı değil'}',
                                style: ts(Fs.xs, c: C.stone500),
                              ),
                              if (m.address.isNotEmpty)
                                Text('Adres: ${m.address}', style: ts(Fs.xs, c: C.stone500)),
                              if (m.verified)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Lu.shieldCheck, size: 12, color: C.emerald600),
                                      const SizedBox(width: 4),
                                      Text('Numara doğrulandı', style: ts(Fs.x11, w: w7, c: C.emerald700)),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (s.familyStatus.containsKey(m.phone))
                          _RoundIcon(
                            icon: Lu.messageSquare,
                            onTap: () => showNewMessageSheet(context, initialPhone: m.phone),
                          ),
                        _RoundIcon(icon: Lu.x, onTap: () => s.removeFamilyMember(m)),
                      ],
                    ),
                  ),
              ]),
            if (s.pendingFamily != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: C.emerald50,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: C.emerald100),
                ),
                child: VStack(gap: 10, children: [
                  Text('${s.pendingFamily!.name} için doğrulama', style: ts(Fs.sm, w: w7, c: C.emerald900)),
                  Text(
                    '6 haneli kod, ${formatPhone(s.pendingFamily!.phone)} numaralı kişinin Akım mesaj kutusuna '
                    'gönderildi. Kişiden kodu öğrenip buraya yaz.',
                    style: ts(Fs.xs, c: C.emerald800, h: 1.45),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: C.white, borderRadius: BorderRadius.circular(14)),
                          child: HzField(
                            controller: s.familyCode,
                            hint: 'Doğrulama kodu',
                            keyboardType: TextInputType.number,
                            onSubmitted: (_) => s.verifyFamilyCode(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Pressable(
                        onTap: s.verifyFamilyCode,
                        pressScale: 0.95,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(color: C.emerald600, borderRadius: BorderRadius.circular(14)),
                          child: Text('Doğrula', style: ts(Fs.xs, w: w7, c: C.white, h: 20 / 12)),
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Pressable(
                        onTap: s.resendFamilyCode,
                        pressScale: 0.97,
                        child: Text('Kodu yeniden gönder', style: ts(Fs.xs, w: w7, c: C.emerald700)),
                      ),
                      const Spacer(),
                      Pressable(
                        onTap: s.cancelFamilyVerification,
                        pressScale: 0.97,
                        child: Text('Vazgeç', style: ts(Fs.xs, w: w6, c: C.stone500)),
                      ),
                    ],
                  ),
                ]),
              )
            else
              Container(
                padding: const EdgeInsets.all(12),
                decoration: whiteCard(20, Sh.card12Light),
                child: VStack(gap: 8, children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
                    child: HzField(controller: s.newMemberName, hint: 'Aile üyesi veya evcil hayvan adı'),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
                    child: HzField(controller: s.newMemberAddress, hint: 'Adresi (mahalle, sokak, no, daire)'),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
                          child: HzField(
                            controller: s.newMemberPhone,
                            hint: 'Telefonu (isteğe bağlı)',
                            keyboardType: TextInputType.phone,
                            onSubmitted: (_) => s.addFamilyMember(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Pressable(
                        onTap: s.addFamilyMember,
                        pressScale: 0.95,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          decoration: BoxDecoration(color: C.stone900, borderRadius: BorderRadius.circular(14)),
                          child: s.familyBusy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: C.white),
                                )
                              : Text('Ekle', style: ts(Fs.xs, w: w7, c: C.white, h: 20 / 12)),
                        ),
                      ),
                    ],
                  ),
                  Text(
                    'Telefon yazarsan kişinin Akım mesaj kutusuna doğrulama kodu gider; kod girilince eklenir. '
                    'Telefonsuz (çocuk, evcil hayvan) kayıtlar doğrudan eklenir.',
                    style: ts(Fs.x11, c: C.stone400, h: 1.45),
                  ),
                ]),
              ),
          ]),
        ),

        // Gönüllülük durumu
        if (s.myApplication != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: whiteCard(26),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: C.emerald50, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Lu.award, size: 20, color: C.emerald600),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gönüllü başvurun', style: ts(Fs.sm, w: w7)),
                        Text(s.myApplication!.skills.join(', '), style: ts(Fs.xs, c: C.stone500)),
                      ],
                    ),
                  ),
                  Pill(
                    color: s.myApplication!.status == 1
                        ? C.emerald50
                        : (s.myApplication!.status == 2 ? C.stone100 : C.amber50),
                    child: Text(
                      applicationStatuses[s.myApplication!.status],
                      style: ts(Fs.x11,
                          w: w7,
                          c: s.myApplication!.status == 1
                              ? C.emerald700
                              : (s.myApplication!.status == 2 ? C.stone600 : C.amber700)),
                    ),
                  ),
                ],
              ),
            ),
          ),

        // Hesaptan çık
        Center(
          child: Pressable(
            onTap: () async {
              await s.signOut();
              if (context.mounted) Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
            },
            pressScale: 0.95,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Lu.logOut, size: 14, color: C.stone500),
                  const SizedBox(width: 6),
                  Text('Hesaptan çık', style: ts(Fs.xs, w: w6, c: C.stone500)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: 0.9,
      child: Container(
        width: 36,
        height: 36,
        margin: const EdgeInsets.only(left: 4),
        decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
        child: Icon(icon, size: 15, color: C.stone600),
      ),
    );
  }
}

/// Kan grubu, alerji ve ilaç bilgisini düzenleme penceresi.
Future<void> _editMedical(BuildContext context, HzState s) async {
  final blood = TextEditingController(text: s.bloodType);
  final allergy = TextEditingController(text: s.allergies);
  final meds = TextEditingController(text: s.medication);
  final address = TextEditingController(text: s.homeAddress);
  Widget field(String label, TextEditingController c, String hint) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ts(Fs.xs, w: w6, c: C.stone500)),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(14)),
            child: HzField(controller: c, hint: hint),
          ),
        ],
      );
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: C.transparent,
    barrierColor: op(C.stone950, 40),
    builder: (ctx) => Padding(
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
                Text('Acil Tıbbi Kimlik', style: ts(Fs.lg, w: w7)),
                Text('Acil bildirim gönderdiğinde bu bilgiler ve adresin yetkililere iletilir.',
                    style: ts(Fs.xs, c: C.stone500)),
                field('Kan grubu', blood, 'Örneğin A Rh+'),
                field('Alerjiler', allergy, 'Örneğin penisilin alerjisi'),
                field('Düzenli ilaçlar', meds, 'Örneğin tansiyon ilacı'),
                field('Ev adresim', address, 'Mahalle, sokak, bina no, kat, daire'),
                Pressable(
                  onTap: () {
                    s.updateMedical(
                      blood: blood.text,
                      allergy: allergy.text,
                      meds: meds.text,
                      address: address.text,
                    );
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
  );
  blood.dispose();
  allergy.dispose();
  meds.dispose();
  address.dispose();
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: ts(Fs.x11, c: C.stone400)),
          const SizedBox(height: 2),
          Text(value, style: ts(Fs.xs, w: w6, c: C.stone800)),
        ],
      ),
    );
  }
}
