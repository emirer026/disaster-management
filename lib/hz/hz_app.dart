import 'dart:math';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'hz_corridor.dart';
import 'hz_firebase.dart';
import 'hz_map_page.dart';
import 'hz_mesh_screen.dart';
import 'hz_messages.dart';
import 'hz_state.dart';
import 'hz_style.dart';
import 'hz_subscreens.dart';
import 'hz_tabs.dart';
import 'hz_widgets.dart';

/// Uygulamanın tek durumu.
final HzState hzState = HzState();

/// Akım uygulaması: telefon çerçevesi, sekmeler, alt menü ve acil katmanları.
class HzApp extends StatefulWidget {
  const HzApp({super.key, this.initialTab});

  /// Açılışta gösterilecek sekme (örneğin giriş ekranındaki "Acil Yardım" için 'aninda').
  final String? initialTab;

  @override
  State<HzApp> createState() => _HzAppState();
}

class _HzAppState extends State<HzApp> {
  @override
  void initState() {
    super.initState();
    final user = HzFirebase.user;
    if (user != null) hzState.attach(user);
    final tab = widget.initialTab;
    if (tab != null) hzState.handleTabChange(tab);
  }

  @override
  Widget build(BuildContext context) {
    return HzScope(
      notifier: hzState,
      child: Theme(
        data: hzTheme(),
        child: const Scaffold(body: HzFrame(child: _AppBody())),
      ),
    );
  }
}

ThemeData hzTheme() => ThemeData(
      useMaterial3: true,
      fontFamily: hzFont,
      scaffoldBackgroundColor: C.outerBg,
      colorScheme: ColorScheme.fromSeed(seedColor: C.stone900, surface: C.frameBg),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: C.stone800,
        selectionColor: op(C.amber200, 60),
        selectionHandleColor: C.stone800,
      ),
    );

/// Telefonda tam ekran; geniş ekranda (sm ve üstü) ortada telefon çerçevesi.
class HzFrame extends StatelessWidget {
  const HzFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 640;
        if (!wide) {
          return ColoredBox(color: C.frameBg, child: SafeArea(child: child));
        }
        final width = min(430.0, box.maxWidth - 32);
        final height = min(852.0, box.maxHeight - 48);
        return ColoredBox(
          color: C.outerBg,
          child: Center(
            child: Container(
              width: width,
              height: height,
              decoration: BoxDecoration(
                color: C.frameBg,
                borderRadius: BorderRadius.circular(40),
                border: Border.all(color: const Color(0x0F000000)),
                boxShadow: Sh.frame,
              ),
              child: ClipRRect(borderRadius: BorderRadius.circular(39), child: child),
            ),
          ),
        );
      },
    );
  }
}

class _AppBody extends StatelessWidget {
  const _AppBody();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return DefaultTextStyle(
      style: ts(Fs.sm),
      child: Material(
        color: C.frameBg,
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: HzFadeIn(key: ValueKey(s.viewKey), child: const _Content())),
                if (s.openChatId == null && s.openDmId == null) const _BottomNav(),
              ],
            ),
            if (s.toastMsg != null) const HzToast(),
            if (s.sosOpen) const _SosSheet(),
            if (s.triageModal != null) const _TriageSheet(),
            if (s.flashlightActive) const _Flashlight(),
          ],
        ),
      ),
    );
  }
}

/// İçerik yönlendirici (VIEW ROUTER).
class _Content extends StatelessWidget {
  const _Content();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    if (s.openDmId != null) return const DmChatView();
    switch (s.subScreen) {
      case 'bag':
        return const BagScreen();
      case 'simulation':
        return const SimulationScreen();
      case 'volunteer':
        return const VolunteerScreen();
      case 'nearestResponder':
        return const ResponderScreen();
      case 'firstAid':
        return const FirstAidScreen();
      case 'needs':
        return const NeedsScreen();
      case 'nearby':
        return const NearbyPlacesScreen();
      case 'map':
      case 'hazard':
        return MapPage(
          admin: false,
          onBack: () {
            s.map.setMode('browse');
            s.setSubScreen(null);
          },
        );
      case 'corridor':
        return const CorridorScreen();
      case 'mesh':
        return const MeshScreen();
      case 'equipment':
        return const EquipmentScreen();
    }
    if (s.activeTab == 'mesajlar' && s.openChatId != null) return const ChatView();
    final Widget tab = switch (s.activeTab) {
      'aninda' => const AnindaTab(),
      'sonra' => const SonraTab(),
      'mesajlar' => const MesajlarTab(),
      'profil' => const ProfilTab(),
      _ => const OnceTab(),
    };
    return ScrollFrame(child: tab);
  }
}

/// Ekran değişince yumuşak giriş (fadeIn: opaklık + 6 px yukarı kayma).
class HzFadeIn extends StatelessWidget {
  const HzFadeIn({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
      builder: (context, t, child) => Opacity(
        opacity: t,
        child: Transform.translate(offset: Offset(0, 6 * (1 - t)), child: child),
      ),
      child: child,
    );
  }
}

// ---------------------------------------------------------------- alt menü

class _NavItem {
  const _NavItem(this.id, this.label, this.activeColor, this.indicator, {this.icon});

  final String id;
  final String label;
  final Color activeColor;
  final Color indicator;
  final IconData? icon;
}

class _BottomNav extends StatelessWidget {
  const _BottomNav();

  static const _items = [
    _NavItem('once', 'Önce', C.amber600, C.amber500, icon: Lu.shield),
    _NavItem('aninda', 'Anında', C.rose600, C.rose500, icon: Lu.activity),
    _NavItem('sonra', 'Sonra', C.emerald600, C.emerald500),
    _NavItem('mesajlar', 'Mesajlar', C.stone900, C.stone900, icon: Lu.messageSquare),
    _NavItem('profil', 'Profil', C.stone900, C.stone900, icon: Lu.user),
  ];

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: op(C.white, 95),
            border: Border(top: BorderSide(color: op(C.stone200, 70))),
          ),
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  for (final item in _items)
                    Expanded(child: _NavButton(item: item, active: s.activeTab == item.id)),
                ],
              ),
              const SizedBox(height: 6),
              Container(
                width: 112,
                height: 4,
                decoration: BoxDecoration(color: op(C.stone200, 90), borderRadius: BorderRadius.circular(99)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatefulWidget {
  const _NavButton({required this.item, required this.active});

  final _NavItem item;
  final bool active;

  @override
  State<_NavButton> createState() => _NavButtonState();
}

class _NavButtonState extends State<_NavButton> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final item = widget.item;
    final active = widget.active;
    final color = active ? item.activeColor : (_hover ? C.stone600 : C.stone400);
    final badge = switch (item.id) {
      'mesajlar' => s.unreadTotal,
      'sonra' => s.isApprovedVolunteer ? s.openHelpCalls.length : 0,
      _ => 0,
    };

    final Widget icon = item.icon == null
        ? FirstAidKitIcon(size: 21, color: color, strokeWidth: active ? 2.2 : 1.8)
        : Icon(item.icon, size: 21, color: color);

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => s.handleTabChange(item.id),
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 10, bottom: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      icon,
                      if (badge > 0)
                        Positioned(
                          top: -8,
                          right: -12,
                          child: Container(
                            constraints: const BoxConstraints(minWidth: 21),
                            height: 21,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: C.rose500,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: C.white, width: 2),
                            ),
                            child: Text('$badge', style: ts(Fs.x10, w: w7, c: C.white, h: 1)),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  AnimatedDefaultTextStyle(
                    duration: const Duration(milliseconds: 150),
                    style: ts(Fs.x11, w: active ? w7 : w5, c: color, ls: tight(Fs.x11)),
                    child: Text(item.label),
                  ),
                ],
              ),
            ),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: active ? 1 : 0,
              child: Container(
                width: 40,
                height: 2.5,
                decoration: BoxDecoration(color: item.indicator, borderRadius: BorderRadius.circular(99)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- katmanlar

class HzToast extends StatelessWidget {
  const HzToast({super.key});

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return Positioned(
      top: 16,
      left: 16,
      right: 16,
      child: HzFadeIn(
        key: ValueKey(s.toastMsg),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: op(C.stone900, 95),
                borderRadius: BorderRadius.circular(16),
                boxShadow: Sh.xl,
              ),
              child: Row(
                children: [
                  Expanded(child: Text(s.toastMsg ?? '', style: ts(Fs.xs, w: w5, c: C.white))),
                  const SizedBox(width: 12),
                  Pressable(
                    onTap: s.closeToast,
                    pressScale: null,
                    child: const Icon(Lu.x, size: 14, color: C.stone400),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Alttan açılan pencere: arka plan kararır ve hafif bulanıklaşır.
class _Sheet extends StatelessWidget {
  const _Sheet({required this.onClose, required this.child});

  final VoidCallback onClose;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: HzFadeIn(
        child: Stack(
          children: [
            Positioned.fill(
              child: GestureDetector(
                onTap: onClose,
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
                  child: ColoredBox(color: op(C.stone950, 40)),
                ),
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                decoration: BoxDecoration(
                  color: C.white,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
                  boxShadow: Sh.x2l,
                ),
                child: child,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CloseCircle extends StatelessWidget {
  const _CloseCircle({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      pressScale: null,
      child: Container(
        width: 36,
        height: 36,
        decoration: const BoxDecoration(color: C.stone100, shape: BoxShape.circle),
        child: const Icon(Lu.x, size: 16, color: C.stone600),
      ),
    );
  }
}

class _SosSheet extends StatelessWidget {
  const _SosSheet();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final whistle = s.whistleActive;
    return _Sheet(
      onClose: () => s.setSosOpen(false),
      child: VStack(gap: 16, children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hızlı Acil Erişim'.toUpperCase(),
                      style: ts(Fs.xs, w: w7, c: C.rose600, ls: wider(Fs.xs))),
                  const SizedBox(height: 2),
                  Text('Acil Durum Araçları', style: ts(Fs.lg, w: w7)),
                ],
              ),
            ),
            _CloseCircle(onTap: () => s.setSosOpen(false)),
          ],
        ),
        BigButton(
          label: '112 Acil Çağrı’yı Ara',
          icon: Lu.phone,
          onTap: () {
            s.setSosOpen(false);
            s.call112();
          },
          color: C.rose600,
          weight: w7,
          shadow: Sh.lg(op(C.rose600, 20)),
        ),
        TwoColGrid(children: [
          Pressable(
            onTap: s.toggleWhistle,
            pressScale: null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: whistle ? C.amber500 : C.stone100,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Lu.volume2, size: 20, color: whistle ? C.white : C.stone800),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(whistle ? 'Sesi Kapat' : 'Acil Düdük',
                            style: ts(Fs.xs, w: w7, c: whistle ? C.white : C.stone800)),
                        Opacity(
                          opacity: 0.8,
                          child: Text('2950 Hz sinyal',
                              style: ts(Fs.x10, c: whistle ? C.white : C.stone800)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Pressable(
            onTap: () {
              s.setSosOpen(false);
              s.setFlashlight(true);
            },
            pressScale: null,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(16)),
              child: Row(
                children: [
                  const Icon(Lu.flashlight, size: 20, color: C.stone800),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Ekran Feneri', style: ts(Fs.xs, w: w7, c: C.stone800)),
                        Text('Tam beyaz ışık', style: ts(Fs.x10, c: C.stone500)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ]),
        BigButton(
          label: 'Afet Anı Ekranına Geç →',
          onTap: () {
            s.setSosOpen(false);
            s.handleTabChange('aninda');
          },
          color: C.stone900,
          vertical: 14,
          fontSize: Fs.xs,
        ),
      ]),
    );
  }
}

class _TriageSheet extends StatelessWidget {
  const _TriageSheet();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    final t = s.triageModal!;
    return _Sheet(
      onClose: () => s.setTriage(null),
      child: VStack(gap: 16, children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Pill(
                    color: C.rose50,
                    child: Text('Acil Konum Bildirimi'.toUpperCase(), style: ts(Fs.x10, w: w7, c: C.rose600)),
                  ),
                  const SizedBox(height: 8),
                  Text(t.title, style: ts(Fs.lg, w: w7)),
                  const SizedBox(height: 2),
                  Text(t.sub, style: ts(Fs.xs, c: C.stone500)),
                ],
              ),
            ),
            _CloseCircle(onTap: () => s.setTriage(null)),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: C.stone50, borderRadius: BorderRadius.circular(16)),
          child: Text(
            'GPS koordinatların, pil durumun ve tıbbi kimliğin (Kan grubu ${s.bloodLabel}) AFAD koordinasyon merkezine ve en yakın müdahalecilere iletilecektir.',
            style: ts(Fs.xs, c: C.stone600, h: 1.625),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: BigButton(
                label: 'Hemen Gönder',
                onTap: s.sendTriage,
                color: C.rose600,
                vertical: 14,
                weight: w7,
                shadow: Sh.md(op(C.rose600, 20)),
              ),
            ),
            const SizedBox(width: 10),
            Pressable(
              onTap: () => s.setTriage(null),
              pressScale: null,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                decoration: BoxDecoration(color: C.stone100, borderRadius: BorderRadius.circular(16)),
                child: Text('Vazgeç', style: ts(Fs.sm, w: w6, c: C.stone600)),
              ),
            ),
          ],
        ),
      ]),
    );
  }
}

class _Flashlight extends StatelessWidget {
  const _Flashlight();

  @override
  Widget build(BuildContext context) {
    final s = hzOf(context);
    return Positioned.fill(
      child: HzFadeIn(
        child: ColoredBox(
          color: C.white,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Acil Ekran Feneri Aktif'.toUpperCase(),
                    style: ts(Fs.xs, w: w7, c: C.stone400, ls: Fs.xs * 0.1)),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(color: op(C.amber100, 70), shape: BoxShape.circle),
                  child: const Icon(Lu.flashlight, size: 36, color: C.amber600),
                ),
                Pressable(
                  onTap: () => s.setFlashlight(false),
                  pressScale: null,
                  child: Pill(
                    color: C.stone900,
                    shadow: Sh.lg(),
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                    child: Text('Feneri Kapat', style: ts(Fs.sm, w: w6, c: C.white)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
