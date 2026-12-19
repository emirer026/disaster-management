import 'package:flutter/material.dart';

import 'app_state.dart';
import 'models.dart';
import 'modules.dart';
import 'screens/hazard_map_screen.dart';
import 'screens/needs_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/responders_screen.dart';
import 'screens/seasonal_screen.dart';
import 'screens/status_screen.dart';
import 'theme.dart';
import 'widgets.dart';

/// Her bölümün rengi.
Color phaseColor(Phase phase) => switch (phase) {
      Phase.before => AppColors.before,
      Phase.during => AppColors.during,
      Phase.after => AppColors.after,
    };

void _open(BuildContext context, WidgetBuilder builder) {
  Navigator.of(context).push(MaterialPageRoute(builder: builder));
}

List<AppModule> _modulesFor(Phase phase, Disaster disaster, {Set<String> except = const {}}) {
  return appModules
      .where((m) =>
          m.phases.contains(phase) && m.disasters.contains(disaster) && !except.contains(m.id))
      .toList();
}

/// Ana ekran. Üstte afet türü ve Önce / Anında / Sonra zaman çizgisi.
/// Her bölüm tek bir soruya cevap verir:
/// Önce "Hazır mısın?", Anında "Güvende misin?", Sonra "Neye ihtiyacın var?".
/// Anında bölümünde ekran kararır.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  late final PageController _pages = PageController(initialPage: appState.phase.index);

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _goTo(Phase phase) {
    appState.setPhase(phase);
    _pages.animateToPage(
      phase.index,
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _pickDisaster() async {
    final picked = await showModalBottomSheet<Disaster>(
      context: context,
      showDragHandle: true,
      backgroundColor: AppColors.surface,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Afet türü',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              ),
            ),
            for (final d in Disaster.values)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                leading: Icon(d.icon, color: AppColors.text),
                title: Text(d.label,
                    style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                trailing: d == appState.disaster
                    ? const Icon(Icons.check, color: AppColors.text)
                    : null,
                onTap: () => Navigator.of(sheetContext).pop(d),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
    if (picked != null) appState.setDisaster(picked);
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final dark = state.phase == Phase.during;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 350),
      color: dark ? AppColors.night : AppColors.background,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
                child: Row(
                  children: [
                    _DisasterButton(disaster: state.disaster, dark: dark, onTap: _pickDisaster),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Profilim',
                      iconSize: 30,
                      color: dark ? AppColors.nightText : AppColors.text,
                      icon: const Icon(Icons.account_circle_outlined),
                      onPressed: () => _open(context, (_) => const ProfileScreen()),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
                child: _PhaseTimeline(current: state.phase, dark: dark, onSelect: _goTo),
              ),
              Expanded(
                child: PageView(
                  controller: _pages,
                  onPageChanged: (i) => appState.setPhase(Phase.values[i]),
                  children: const [_BeforePage(), _DuringPage(), _AfterPage()],
                ),
              ),
            ],
          ),
        ),
        bottomNavigationBar: dark ? null : const _EmergencyBar(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Üst kısım
// ---------------------------------------------------------------------------

class _DisasterButton extends StatelessWidget {
  const _DisasterButton({required this.disaster, required this.dark, required this.onTap});

  final Disaster disaster;
  final bool dark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = dark ? AppColors.nightText : AppColors.text;
    return Semantics(
      button: true,
      label: 'Afet türü: ${disaster.label}. Değiştirmek için dokun.',
      excludeSemantics: true,
      child: Material(
        color: dark ? AppColors.nightCard : AppColors.surface,
        shape: StadiumBorder(
          side: BorderSide(color: dark ? AppColors.nightCard : AppColors.hairline),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 9, 10, 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(disaster.icon, size: 18, color: fg),
                const SizedBox(width: 8),
                Text(disaster.label,
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: fg)),
                const SizedBox(width: 2),
                Icon(Icons.expand_more,
                    size: 20, color: dark ? AppColors.nightMuted : AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Önce, Anında, Sonra: bir çizgi üzerinde üç nokta.
class _PhaseTimeline extends StatelessWidget {
  const _PhaseTimeline({required this.current, required this.dark, required this.onSelect});

  final Phase current;
  final bool dark;
  final ValueChanged<Phase> onSelect;

  @override
  Widget build(BuildContext context) {
    final accent = phaseColor(current);
    final idle = dark ? AppColors.nightCard : AppColors.track;
    return Row(
      children: [
        for (final phase in Phase.values)
          Expanded(
            child: Semantics(
              button: true,
              selected: phase == current,
              label: phase.label,
              excludeSemantics: true,
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => onSelect(phase),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 20,
                        child: Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 3,
                                color: phase.index == 0
                                    ? Colors.transparent
                                    : (phase.index <= current.index ? accent : idle),
                              ),
                            ),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 250),
                              width: phase == current ? 20 : 10,
                              height: phase == current ? 20 : 10,
                              decoration: BoxDecoration(
                                color: phase.index <= current.index ? accent : idle,
                                shape: BoxShape.circle,
                                border: phase == current
                                    ? Border.all(
                                        color: dark ? AppColors.night : AppColors.background,
                                        width: 4,
                                      )
                                    : null,
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 3,
                                color: phase.index == Phase.values.length - 1
                                    ? Colors.transparent
                                    : (phase.index < current.index ? accent : idle),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        phase.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: phase == current ? FontWeight.w800 : FontWeight.w600,
                          color: phase == current
                              ? (dark ? AppColors.nightText : AppColors.text)
                              : (dark ? AppColors.nightMuted : AppColors.muted),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Ortak parçalar
// ---------------------------------------------------------------------------

class _Question extends StatelessWidget {
  const _Question(this.text, {this.color = AppColors.text});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 34,
        height: 1.1,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
        color: color,
      ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text, {this.dark = false});

  final String text;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 26, bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: dark ? AppColors.nightMuted : AppColors.muted,
        ),
      ),
    );
  }
}

/// Açık zeminde satır şeklinde modül.
class _ModuleRow extends StatelessWidget {
  const _ModuleRow({required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.hairline),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _open(context, module.builder),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: AppColors.track,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(module.icon, color: AppColors.text),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(module.title,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(module.subtitle,
                          style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EmergencyBar extends StatelessWidget {
  const _EmergencyBar();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.emergency),
          onPressed: () => _open(context, (_) => const StatusScreen()),
          icon: const Icon(Icons.warning_amber_rounded),
          label: const Text('Acil durum'),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Önce: Hazır mısın?
// ---------------------------------------------------------------------------

class _ReadyItem {
  const _ReadyItem(this.title, this.subtitle, this.done, this.builder);

  final String title;
  final String subtitle;
  final bool done;
  final WidgetBuilder builder;
}

class _BeforePage extends StatelessWidget {
  const _BeforePage();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final season = Season.fromDate(DateTime.now());
    final items = <_ReadyItem>[
      _ReadyItem('Aileni ekle', 'Birbirinizin adına bildirim yapın', state.family.isNotEmpty,
          (_) => const ProfileScreen()),
      _ReadyItem('İlaç ve evcil hayvan bilgisi', 'Ekipler ve ailen bilsin',
          state.pets.isNotEmpty || state.medicines.isNotEmpty, (_) => const ProfileScreen()),
      _ReadyItem('${season.label} hazırlığı', season.headline, state.seasonalDone.isNotEmpty,
          (_) => const SeasonalScreen()),
      _ReadyItem('Gönüllü müdahaleci ol', 'Eğitimliysen yakındakilere yardım et',
          state.isVolunteer, (_) => const VolunteerScreen()),
    ];
    final done = items.where((i) => i.done).length;
    final remaining = items.length - done;
    final learn = _modulesFor(Phase.before, state.disaster,
        except: const {'seasonal', 'profile', 'volunteer'});

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        const _Question('Hazır mısın?'),
        const SizedBox(height: 18),
        Panel(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              _ReadinessRing(value: done / items.length),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      remaining == 0 ? 'Hazırsın' : '$remaining adım kaldı',
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text('Afet gelmeden yapabileceklerin',
                        style: TextStyle(fontSize: 14, color: AppColors.muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Panel(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                if (i > 0) const Divider(indent: 58),
                _ReadyRow(item: items[i]),
              ],
            ],
          ),
        ),
        if (learn.isNotEmpty) ...[
          const _Label('Öğren'),
          for (final m in learn) _ModuleRow(module: m),
        ],
      ],
    );
  }
}

class _ReadinessRing extends StatelessWidget {
  const _ReadinessRing({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: value),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (context, v, _) => CircularProgressIndicator(
                value: v,
                strokeWidth: 8,
                color: AppColors.before,
                backgroundColor: AppColors.track,
                strokeCap: StrokeCap.round,
              ),
            ),
          ),
          Text('%${(value * 100).round()}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _ReadyRow extends StatelessWidget {
  const _ReadyRow({required this.item});

  final _ReadyItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => _open(context, item.builder),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Icon(
              item.done ? Icons.check_circle : Icons.radio_button_unchecked,
              color: item.done ? AppColors.safe : AppColors.border,
              size: 26,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: item.done ? AppColors.muted : AppColors.text,
                    ),
                  ),
                  Text(item.subtitle,
                      style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Anında: Güvende misin?
// ---------------------------------------------------------------------------

class _DuringPage extends StatelessWidget {
  const _DuringPage();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final tools = _modulesFor(Phase.during, state.disaster);
    final safeCount = state.family.where((m) => m.status == FamilyStatus.safe).length;
    final otherCount = state.family.length - safeCount;
    final reportedSafe = state.myStatus == FamilyStatus.safe;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      children: [
        Text(
          '${state.disaster.label} anı',
          style: const TextStyle(
              fontSize: 15, fontWeight: FontWeight.w700, color: AppColors.during),
        ),
        const SizedBox(height: 6),
        const _Question('Güvende misin?', color: AppColors.nightText),
        const SizedBox(height: 22),
        if (reportedSafe)
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
            decoration: BoxDecoration(
              color: AppColors.safe,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white, size: 30),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Güvende olduğunu ailene ve ekiplere bildirdik',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(foregroundColor: Colors.white),
                  onPressed: () => state.setMyStatus(FamilyStatus.unknown),
                  child: const Text('Geri al'),
                ),
              ],
            ),
          )
        else
          _BigAction(
            label: 'Güvendeyim',
            icon: Icons.verified_user,
            background: AppColors.safe,
            foreground: Colors.white,
            onTap: () => state.setMyStatus(FamilyStatus.safe),
          ),
        const SizedBox(height: 10),
        _BigAction(
          label: 'Yardım lazım',
          icon: Icons.warning_amber_rounded,
          background: AppColors.during,
          foreground: AppColors.night,
          onTap: () => _open(context, (_) => const StatusScreen()),
        ),
        if (tools.isNotEmpty) ...[
          const _Label('Araçlar', dark: true),
          LayoutBuilder(
            builder: (context, box) {
              final width = (box.maxWidth - 10) / 2;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final m in tools) SizedBox(width: width, child: _DarkTool(module: m)),
                ],
              );
            },
          ),
        ],
        if (state.family.isNotEmpty) ...[
          const SizedBox(height: 14),
          Material(
            color: AppColors.nightCard,
            borderRadius: BorderRadius.circular(20),
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _open(context, (_) => const ProfileScreen()),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.groups, color: AppColors.nightText),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text('Ailem',
                          style: TextStyle(
                              color: AppColors.nightText,
                              fontSize: 16,
                              fontWeight: FontWeight.w700)),
                    ),
                    Text('$safeCount güvende',
                        style: const TextStyle(
                            color: Color(0xFF7FD1A4), fontWeight: FontWeight.w700)),
                    if (otherCount > 0) ...[
                      const SizedBox(width: 12),
                      Text('$otherCount kontrol et',
                          style: const TextStyle(
                              color: Color(0xFFFFB08A), fontWeight: FontWeight.w700)),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _BigAction extends StatelessWidget {
  const _BigAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: SizedBox(
          height: 84,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Row(
              children: [
                Icon(icon, size: 32, color: foreground),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(label,
                      style: TextStyle(
                          fontSize: 23, fontWeight: FontWeight.w800, color: foreground)),
                ),
                Icon(Icons.arrow_forward, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DarkTool extends StatelessWidget {
  const _DarkTool({required this.module});

  final AppModule module;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.nightCard,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _open(context, module.builder),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 100),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(module.icon, color: AppColors.during, size: 26),
                const SizedBox(height: 12),
                Text(module.title,
                    style: const TextStyle(
                        color: AppColors.nightText, fontSize: 15, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Sonra: Neye ihtiyacın var?
// ---------------------------------------------------------------------------

class _AfterPage extends StatelessWidget {
  const _AfterPage();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final latest = state.needs.isEmpty ? null : state.needs.first;
    final others = _modulesFor(Phase.after, state.disaster, except: const {'needs', 'hazards'});

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        const _Question('Neye ihtiyacın var?'),
        const SizedBox(height: 18),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in NeedsScreen.items.take(6))
              ActionChip(
                label: Text(item),
                onPressed: () => _open(context, (_) => const NeedsScreen()),
              ),
            ActionChip(
              avatar: const Icon(Icons.add, size: 18),
              label: const Text('Diğer'),
              onPressed: () => _open(context, (_) => const NeedsScreen()),
            ),
          ],
        ),
        if (latest != null) ...[
          const SizedBox(height: 14),
          _NeedSummary(request: latest),
        ],
        const SizedBox(height: 14),
        _HazardSummary(count: state.hazards.length),
        if (others.isNotEmpty) ...[
          const _Label('Diğer'),
          for (final m in others) _ModuleRow(module: m),
        ],
      ],
    );
  }
}

class _NeedSummary extends StatelessWidget {
  const _NeedSummary({required this.request});

  final NeedRequest request;

  @override
  Widget build(BuildContext context) {
    final step = request.status.index;
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _open(context, (_) => const NeedsScreen()),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text('${request.quantity} × ${request.item}',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
                  ),
                  Text(request.status.label,
                      style: const TextStyle(color: AppColors.safe, fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (var i = 0; i < NeedStatus.values.length; i++)
                    Expanded(
                      child: Container(
                        height: 5,
                        margin: EdgeInsets.only(right: i == NeedStatus.values.length - 1 ? 0 : 4),
                        decoration: BoxDecoration(
                          color: i <= step ? AppColors.safe : AppColors.track,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HazardSummary extends StatelessWidget {
  const _HazardSummary({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _open(context, (_) => const HazardMapScreen()),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.emergencySoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.report_problem, color: AppColors.emergency),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      count == 0 ? 'Çevrende tehlike işareti yok' : 'Çevrende $count tehlike işaretli',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    const Text('Yol çöktü, gaz kaçağı gördüysen işaretle',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ],
          ),
        ),
      ),
    );
  }
}
