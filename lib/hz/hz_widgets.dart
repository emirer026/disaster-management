import 'package:flutter/material.dart';

import 'hz_state.dart';
import 'hz_style.dart';

// Ekranların ortak parçaları.

/// Fare kartın üstüne gelince içindeki [SmartImage] (zoomOnHover) hafifçe büyür.
/// (Tailwind'deki `group` + `group-hover:scale-105`.)
class HoverGroup extends StatefulWidget {
  const HoverGroup({super.key, required this.child});

  final Widget child;

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_HoverScope>()?.hovered ?? false;

  @override
  State<HoverGroup> createState() => _HoverGroupState();
}

class _HoverGroupState extends State<HoverGroup> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: _HoverScope(hovered: _hovered, child: widget.child),
    );
  }
}

class _HoverScope extends InheritedWidget {
  const _HoverScope({required this.hovered, required super.child});

  final bool hovered;

  @override
  bool updateShouldNotify(_HoverScope old) => old.hovered != hovered;
}

/// Fotoğraf: yüklenemezse sıcak bir renk geçişi gösterir (SmartImage).
class SmartImage extends StatelessWidget {
  const SmartImage(
    this.src, {
    super.key,
    this.width,
    this.height,
    this.radius = BorderRadius.zero,
    this.zoomOnHover = false,
  });

  final String? src;
  final double? width;
  final double? height;
  final BorderRadius radius;
  final bool zoomOnHover;

  static const _fallback = DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [C.stone200, C.stone300],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = src;
    Widget img = url == null
        ? _fallback
        : Image.network(
            url,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            gaplessPlayback: true,
            webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
            errorBuilder: (_, __, ___) => _fallback,
          );
    if (zoomOnHover) {
      img = AnimatedScale(
        scale: HoverGroup.of(context) ? 1.05 : 1,
        duration: const Duration(milliseconds: 500),
        curve: const Cubic(0.4, 0, 0.2, 1),
        child: img,
      );
    }
    return SizedBox(
      width: width,
      height: height,
      child: ClipRRect(borderRadius: radius, child: img),
    );
  }
}

/// Dokunulabilir alan: basınca hafifçe küçülür (active:scale), fare üstündeyken
/// [hoverColor] verilmişse arka plan değişir.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.pressScale = 0.98,
    this.hoverColor,
    this.pressedColor,
    this.borderRadius = BorderRadius.zero,
  });

  final VoidCallback? onTap;
  final Widget child;
  final double? pressScale;
  final Color? hoverColor;
  final Color? pressedColor;
  final BorderRadius borderRadius;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    final overlay = _down && widget.pressedColor != null
        ? widget.pressedColor
        : (_hover ? widget.hoverColor : null);
    if (widget.hoverColor != null || widget.pressedColor != null) {
      child = Stack(
        children: [
          child,
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: overlay ?? C.transparent,
                  borderRadius: widget.borderRadius,
                ),
              ),
            ),
          ),
        ],
      );
    }
    if (widget.pressScale != null) {
      child = AnimatedScale(
        scale: _down ? widget.pressScale! : 1,
        duration: const Duration(milliseconds: 150),
        child: child,
      );
    }
    return MouseRegion(
      cursor: widget.onTap == null ? SystemMouseCursors.basic : SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _down = true),
        onTapUp: (_) => setState(() => _down = false),
        onTapCancel: () => setState(() => _down = false),
        onTap: widget.onTap,
        child: child,
      ),
    );
  }
}

/// Beyaz kart (rounded + yumuşak gölge).
BoxDecoration whiteCard(double radius, [List<BoxShadow>? shadow]) => BoxDecoration(
      color: C.white,
      borderRadius: BorderRadius.circular(radius),
      boxShadow: shadow ?? Sh.card,
    );

/// Kartın içindeki satırları ince çizgiyle ayırır (divide-y divide-stone-100).
class DividedCard extends StatelessWidget {
  const DividedCard({super.key, required this.children, this.radius = 24});

  final List<Widget> children;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) rows.add(const Divider(height: 1, thickness: 1, color: C.stone100));
      rows.add(children[i]);
    }
    return Container(
      decoration: whiteCard(radius),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows),
    );
  }
}

/// Küçük, büyük harfli bölüm etiketi (text-xs font-bold uppercase tracking-wider).
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.bottom = 12, this.color = C.stone400});

  final String text;
  final double bottom;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(4, 0, 4, bottom),
      child: Text(
        text.toUpperCase(),
        style: ts(Fs.xs, w: w7, c: color, ls: wider(Fs.xs)),
      ),
    );
  }
}

/// Alt ekran başlığı: geri düğmesi ve başlık.
class SubHeader extends StatelessWidget {
  const SubHeader({super.key, required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: op(C.frameBg, 90),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(
        children: [
          Pressable(
            onTap: onBack,
            pressScale: 0.95,
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: C.white, shape: BoxShape.circle, boxShadow: Sh.round),
              alignment: Alignment.center,
              child: const Icon(Lu.arrowLeft, size: 16, color: C.stone800),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(Fs.lg, w: w7, ls: tight(Fs.lg)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Yuvarlak hap (rounded-full).
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.child,
    required this.color,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    this.shadow,
  });

  final Widget child;
  final Color color;
  final EdgeInsets padding;
  final List<BoxShadow>? shadow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(999), boxShadow: shadow),
      child: child,
    );
  }
}

/// Fotoğraf üstünde aşağıdan yukarı koyulaşan geçiş (bg-gradient-to-t).
class BottomShade extends StatelessWidget {
  const BottomShade({super.key, required this.from, required this.via, this.to = C.transparent});

  final Color from;
  final Color via;
  final Color to;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [from, via, to],
            ),
          ),
        ),
      ),
    );
  }
}

/// İnce ilerleme çubuğu.
class ThinBar extends StatelessWidget {
  const ThinBar({super.key, required this.value, required this.track, required this.fill, this.height = 6});

  final double value;
  final Color track;
  final Color fill;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: SizedBox(
        height: height,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: track)),
            AnimatedFractionallySizedBox(
              duration: const Duration(milliseconds: 500),
              alignment: Alignment.centerLeft,
              widthFactor: value.clamp(0.0, 1.0),
              heightFactor: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(99)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// İki sütunlu ızgara (grid-cols-2); satırdaki kartlar aynı yükseklikte.
class TwoColGrid extends StatelessWidget {
  const TwoColGrid({super.key, required this.children, this.gap = 12});

  final List<Widget> children;
  final double gap;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (var i = 0; i < children.length; i += 2) {
      if (i > 0) rows.add(SizedBox(height: gap));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(child: children[i]),
            SizedBox(width: gap),
            Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox()),
          ],
        ),
      ));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }
}

/// Dikey boşluklu sütun (space-y-*).
class VStack extends StatelessWidget {
  const VStack({super.key, required this.gap, required this.children, this.padding = EdgeInsets.zero});

  final double gap;
  final List<Widget> children;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final out = <Widget>[];
    for (final c in children) {
      if (out.isNotEmpty) out.add(SizedBox(height: gap));
      out.add(c);
    }
    return Padding(
      padding: padding,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: out),
    );
  }
}

/// Yanıp sönen nokta (animate-pulse).
class PulseDot extends StatefulWidget {
  const PulseDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  State<PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<PulseDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = _c.value;
        final o = t < 0.5 ? 1 - t : t; // 1 → 0.5 → 1
        return Opacity(
          opacity: o,
          child: Container(
            width: widget.size,
            height: widget.size,
            decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
          ),
        );
      },
    );
  }
}

/// Büyüyüp kaybolan nokta (animate-ping).
class PingDot extends StatefulWidget {
  const PingDot({super.key, required this.color, this.size = 8});

  final Color color;
  final double size;

  @override
  State<PingDot> createState() => _PingDotState();
}

class _PingDotState extends State<PingDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = const Cubic(0, 0, 0.2, 1).transform(_c.value);
          final active = _c.value < 0.75;
          final p = active ? t / const Cubic(0, 0, 0.2, 1).transform(0.75) : 1.0;
          return OverflowBox(
            maxWidth: widget.size * 2,
            maxHeight: widget.size * 2,
            child: Transform.scale(
              scale: active ? 1 + p : 2,
              child: Opacity(
                opacity: active ? 1 - p : 0,
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(color: widget.color, shape: BoxShape.circle),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Uygulama içi yazı kutusu (çerçevesiz).
class HzField extends StatelessWidget {
  const HzField({
    super.key,
    required this.controller,
    required this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.onSubmitted,
    this.textStyle,
    this.hintColor = C.stone400,
    this.keyboardType,
  });

  final TextInputType? keyboardType;
  final TextEditingController controller;
  final String hint;
  final int minLines;
  final int maxLines;
  final ValueChanged<String>? onSubmitted;
  final TextStyle? textStyle;
  final Color hintColor;

  @override
  Widget build(BuildContext context) {
    final style = textStyle ?? ts(Fs.sm, c: C.stone800);
    return TextField(
      controller: controller,
      minLines: minLines,
      maxLines: maxLines,
      onSubmitted: onSubmitted,
      keyboardType: keyboardType,
      cursorColor: C.stone800,
      style: style,
      textInputAction: onSubmitted == null ? null : TextInputAction.send,
      decoration: InputDecoration.collapsed(
        hintText: hint,
        hintStyle: style.copyWith(color: hintColor),
      ),
    );
  }
}

/// Baş harflerden oluşan profil simgesi (kullanıcının fotoğrafı yokken).
class InitialsAvatar extends StatelessWidget {
  const InitialsAvatar(this.text, {super.key, required this.size, this.radius, this.bg = C.amber100, this.fg = C.amber700});

  final String text;
  final double size;
  final double? radius;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius ?? size / 2),
      ),
      child: Text(text, style: ts(size * 0.36, w: w7, c: fg, h: 1)),
    );
  }
}

/// Kısayol: durum nesnesi.
HzState hzOf(BuildContext context) => HzScope.of(context);
