import 'package:flutter/material.dart';

// Gemini Canvas tasarımının (Tailwind) Flutter karşılıkları: renkler,
// gölgeler, yazı stilleri ve Lucide simgeleri.

const String hzFont = 'PlusJakartaSans';

/// Tailwind renk paleti (yalnızca tasarımda kullanılanlar).
class C {
  static const frameBg = Color(0xFFF7F6F2);
  static const outerBg = Color(0xFFECEAE4);
  static const white = Color(0xFFFFFFFF);
  static const transparent = Color(0x00000000);

  static const stone50 = Color(0xFFFAFAF9);
  static const stone100 = Color(0xFFF5F5F4);
  static const stone200 = Color(0xFFE7E5E4);
  static const stone300 = Color(0xFFD6D3D1);
  static const stone400 = Color(0xFFA8A29E);
  static const stone500 = Color(0xFF78716C);
  static const stone600 = Color(0xFF57534E);
  static const stone700 = Color(0xFF44403C);
  static const stone800 = Color(0xFF292524);
  static const stone900 = Color(0xFF1C1917);
  static const stone950 = Color(0xFF0C0A09);

  static const amber50 = Color(0xFFFFFBEB);
  static const amber100 = Color(0xFFFEF3C7);
  static const amber200 = Color(0xFFFDE68A);
  static const amber400 = Color(0xFFFBBF24);
  static const amber500 = Color(0xFFF59E0B);
  static const amber600 = Color(0xFFD97706);
  static const amber700 = Color(0xFFB45309);
  static const amber950 = Color(0xFF451A03);

  static const rose50 = Color(0xFFFFF1F2);
  static const rose100 = Color(0xFFFFE4E6);
  static const rose400 = Color(0xFFFB7185);
  static const rose500 = Color(0xFFF43F5E);
  static const rose600 = Color(0xFFE11D48);
  static const rose700 = Color(0xFFBE123C);
  static const rose900 = Color(0xFF881337);
  static const rose950 = Color(0xFF4C0519);

  static const emerald50 = Color(0xFFECFDF5);
  static const emerald100 = Color(0xFFD1FAE5);
  static const emerald200 = Color(0xFFA7F3D0);
  static const emerald500 = Color(0xFF10B981);
  static const emerald600 = Color(0xFF059669);
  static const emerald700 = Color(0xFF047857);
  static const emerald800 = Color(0xFF065F46);
  static const emerald900 = Color(0xFF064E3B);
  static const emerald950 = Color(0xFF022C22);

  static const sky50 = Color(0xFFF0F9FF);
  static const sky600 = Color(0xFF0284C7);
  static const indigo50 = Color(0xFFEEF2FF);
  static const indigo600 = Color(0xFF4F46E5);
  static const orange50 = Color(0xFFFFF7ED);
  static const orange600 = Color(0xFFEA580C);
  static const pink50 = Color(0xFFFDF2F8);
  static const pink600 = Color(0xFFDB2777);
  static const teal50 = Color(0xFFF0FDFA);
  static const teal600 = Color(0xFF0D9488);
  static const violet50 = Color(0xFFF5F3FF);
  static const violet600 = Color(0xFF7C3AED);
}

/// Rengi yüzde opaklıkla verir (Tailwind'deki `renk/80` gibi).
Color op(Color c, double percent) => c.withAlpha((percent * 2.55).round());

/// Tailwind yazı boyutu kısaltmaları.
class Fs {
  static const double x10 = 10;
  static const double x11 = 11;
  static const double xs = 12;
  static const double sm = 14;
  static const double base = 16;
  static const double lg = 18;
  static const double xl = 20;
  static const double x2l = 24;
}

/// Yazı stili. [h] satır yüksekliği oranıdır (CSS line-height / font-size).
TextStyle ts(
  double size, {
  FontWeight w = FontWeight.w400,
  Color c = C.stone900,
  double? h,
  double ls = 0,
  TextDecoration? deco,
}) {
  return TextStyle(
    fontFamily: hzFont,
    fontSize: size,
    fontWeight: w,
    color: c,
    height: h ?? _defaultLeading(size),
    letterSpacing: ls,
    decoration: deco,
    decorationColor: c,
  );
}

double _defaultLeading(double size) {
  if (size == Fs.xs) return 16 / 12;
  if (size == Fs.sm) return 20 / 14;
  if (size == Fs.base) return 24 / 16;
  if (size == Fs.lg) return 28 / 18;
  if (size == Fs.xl) return 28 / 20;
  if (size == Fs.x2l) return 32 / 24;
  return 1.5;
}

const FontWeight w5 = FontWeight.w500;
const FontWeight w6 = FontWeight.w600;
const FontWeight w7 = FontWeight.w700;

/// tracking-tight (-0.025em) ve tracking-wider (0.05em).
double tight(double size) => size * -0.025;
double wider(double size) => size * 0.05;

/// CSS gölgesini Flutter gölgesine çevirir.
/// CSS'te bulanıklık = 2 × sigma; Flutter'da sigma = r × 0.57735 + 0.5.
BoxShadow cssShadow(double y, double blur, double spread, Color color) {
  final r = ((blur / 2) - 0.5) / 0.57735;
  return BoxShadow(
    color: color,
    offset: Offset(0, y),
    blurRadius: r < 0 ? 0 : r,
    spreadRadius: spread,
  );
}

const Color _ink = Color(0xFF18181B);

class Sh {
  /// shadow-[0_2px_14px_-4px_rgba(24,24,27,0.06)]
  static final card = [cssShadow(2, 14, -4, _ink.withAlpha(15))];

  /// shadow-[0_2px_12px_-4px_rgba(24,24,27,0.06)]
  static final card12 = [cssShadow(2, 12, -4, _ink.withAlpha(15))];

  /// shadow-[0_2px_12px_-4px_rgba(24,24,27,0.05)]
  static final card12Light = [cssShadow(2, 12, -4, _ink.withAlpha(13))];

  /// shadow-[0_2px_10px_-3px_rgba(24,24,27,0.06)]
  static final chip = [cssShadow(2, 10, -3, _ink.withAlpha(15))];

  /// shadow-[0_2px_10px_-3px_rgba(24,24,27,0.08)]
  static final round = [cssShadow(2, 10, -3, _ink.withAlpha(20))];

  /// shadow-[0_4px_20px_-6px_rgba(24,24,27,0.08)]
  static final feature = [cssShadow(4, 20, -6, _ink.withAlpha(20))];

  /// shadow-[0_12px_32px_-12px_rgba(24,24,27,0.22)]
  static final hero = [cssShadow(12, 32, -12, _ink.withAlpha(56))];

  /// shadow-sm
  static final sm = [cssShadow(1, 2, 0, const Color(0x0D000000))];

  /// shadow-md (+ renk)
  static List<BoxShadow> md([Color? c]) => [
        cssShadow(4, 6, -1, c ?? const Color(0x1A000000)),
        cssShadow(2, 4, -2, c ?? const Color(0x1A000000)),
      ];

  /// shadow-lg (+ renk)
  static List<BoxShadow> lg([Color? c]) => [
        cssShadow(10, 15, -3, c ?? const Color(0x1A000000)),
        cssShadow(4, 6, -4, c ?? const Color(0x1A000000)),
      ];

  /// shadow-xl
  static final xl = [
    cssShadow(20, 25, -5, const Color(0x1A000000)),
    cssShadow(8, 10, -6, const Color(0x1A000000)),
  ];

  /// shadow-2xl
  static final x2l = [cssShadow(25, 50, -12, const Color(0x40000000))];

  /// Telefon çerçevesi: shadow-[0_28px_80px_-24px_rgba(24,24,27,0.22)]
  static final frame = [cssShadow(28, 80, -24, _ink.withAlpha(56))];
}

/// Lucide simgeleri (lucide-static yazı tipi, sürüm 1.94.0).
class Lu {
  static const _f = 'Lucide';
  static const shield = IconData(0xe158, fontFamily: _f);
  static const activity = IconData(0xe038, fontFamily: _f);
  static const messageSquare = IconData(0xe117, fontFamily: _f);
  static const user = IconData(0xe19f, fontFamily: _f);
  static const bell = IconData(0xe059, fontFamily: _f);
  static const chevronRight = IconData(0xe06f, fontFamily: _f);
  static const arrowLeft = IconData(0xe048, fontFamily: _f);
  static const check = IconData(0xe06c, fontFamily: _f);
  static const checkCircle2 = IconData(0xe226, fontFamily: _f);
  static const mapPin = IconData(0xe111, fontFamily: _f);
  static const phone = IconData(0xe133, fontFamily: _f);
  static const search = IconData(0xe151, fontFamily: _f);
  static const send = IconData(0xe152, fontFamily: _f);
  static const alertTriangle = IconData(0xe193, fontFamily: _f);
  static const heart = IconData(0xe0f2, fontFamily: _f);
  static const flame = IconData(0xe0d2, fontFamily: _f);
  static const droplets = IconData(0xe0b5, fontFamily: _f);
  static const volume2 = IconData(0xe1ab, fontFamily: _f);
  static const volumeX = IconData(0xe1ac, fontFamily: _f);
  static const flashlight = IconData(0xe0d3, fontFamily: _f);
  static const navigation = IconData(0xe123, fontFamily: _f);
  static const package = IconData(0xe129, fontFamily: _f);
  static const plus = IconData(0xe13d, fontFamily: _f);
  static const minus = IconData(0xe11c, fontFamily: _f);
  static const award = IconData(0xe04f, fontFamily: _f);
  static const users = IconData(0xe1a4, fontFamily: _f);
  static const x = IconData(0xe1b2, fontFamily: _f);
  static const radio = IconData(0xe142, fontFamily: _f);
  static const upload = IconData(0xe19e, fontFamily: _f);
  static const compass = IconData(0xe09b, fontFamily: _f);
  static const wrench = IconData(0xe1b1, fontFamily: _f);
  static const wifiOff = IconData(0xe1af, fontFamily: _f);
  static const fileText = IconData(0xe0cc, fontFamily: _f);
  static const home = IconData(0xe0f5, fontFamily: _f);
  static const thermometer = IconData(0xe186, fontFamily: _f);
  static const baby = IconData(0xe2ce, fontFamily: _f);
  static const pill = IconData(0xe3bd, fontFamily: _f);
  static const shirt = IconData(0xe1ca, fontFamily: _f);
  static const tent = IconData(0xe227, fontFamily: _f);
  static const utensils = IconData(0xe2f6, fontFamily: _f);
  static const sparkles = IconData(0xe412, fontFamily: _f);
  static const shieldCheck = IconData(0xe1ff, fontFamily: _f);
  static const play = IconData(0xe13c, fontFamily: _f);
  static const logOut = IconData(0xe10e, fontFamily: _f);
  static const megaphone = IconData(0xe235, fontFamily: _f);
  static const clock = IconData(0xe087, fontFamily: _f);
  static const truck = IconData(0xe194, fontFamily: _f);
  static const circleX = IconData(0xe084, fontFamily: _f);
  static const inbox = IconData(0xe0f7, fontFamily: _f);
  static const userCheck = IconData(0xe1a0, fontFamily: _f);
  static const siren = IconData(0xe2ef, fontFamily: _f);
  static const map = IconData(0xe110, fontFamily: _f);
  static const route = IconData(0xe53e, fontFamily: _f);
  static const locate = IconData(0xe1da, fontFamily: _f);
  static const locateFixed = IconData(0xe1db, fontFamily: _f);
  static const layers = IconData(0xe529, fontFamily: _f);
  static const construction = IconData(0xe3b4, fontFamily: _f);
  static const ban = IconData(0xe051, fontFamily: _f);
  static const building = IconData(0xe1cc, fontFamily: _f);
  static const building2 = IconData(0xe290, fontFamily: _f);
  static const wind = IconData(0xe1b0, fontFamily: _f);
  static const zap = IconData(0xe1b4, fontFamily: _f);
  static const waves = IconData(0xe283, fontFamily: _f);
  static const accessibility = IconData(0xe297, fontFamily: _f);
  static const bus = IconData(0xe1d4, fontFamily: _f);
  static const car = IconData(0xe1d5, fontFamily: _f);
  static const filter = IconData(0xe0dc, fontFamily: _f);
  static const list = IconData(0xe106, fontFamily: _f);
  static const navigation2 = IconData(0xe124, fontFamily: _f);
  static const flag = IconData(0xe0d1, fontFamily: _f);
  static const refreshCw = IconData(0xe145, fontFamily: _f);
  static const calendar = IconData(0xe063, fontFamily: _f);
  static const eye = IconData(0xe0ba, fontFamily: _f);
  static const signpost = IconData(0xe540, fontFamily: _f);
  static const footprints = IconData(0xe3b9, fontFamily: _f);
  static const trash2 = IconData(0xe18e, fontFamily: _f);
  static const info = IconData(0xe0f9, fontFamily: _f);
  static const cross = IconData(0xe1e5, fontFamily: _f);
  static const circleDot = IconData(0xe345, fontFamily: _f);
  static const circleAlert = IconData(0xe077, fontFamily: _f);
  static const mapPinPlus = IconData(0xe613, fontFamily: _f);
  static const chevronDown = IconData(0xe06d, fontFamily: _f);
  static const arrowRight = IconData(0xe049, fontFamily: _f);
  static const cornerUpRight = IconData(0xe0a8, fontFamily: _f);
  static const cornerUpLeft = IconData(0xe0a7, fontFamily: _f);
  static const arrowUp = IconData(0xe04a, fontFamily: _f);
  static const copy = IconData(0xe09e, fontFamily: _f);
  static const crosshair = IconData(0xe0ac, fontFamily: _f);
  static const share2 = IconData(0xe156, fontFamily: _f);
}

/// "Sonra" sekmesinin ilk yardım çantası simgesi (tasarımdaki özel SVG).
class FirstAidKitIcon extends StatelessWidget {
  const FirstAidKitIcon({super.key, this.size = 21, required this.color, this.strokeWidth = 1.9});

  final double size;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _FirstAidKitPainter(color, strokeWidth),
    );
  }
}

class _FirstAidKitPainter extends CustomPainter {
  _FirstAidKitPainter(this.color, this.strokeWidth);

  final Color color;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24;
    canvas.scale(s);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawRRect(
      RRect.fromRectAndRadius(const Rect.fromLTWH(3, 7, 18, 13), const Radius.circular(3)),
      p,
    );
    final handle = Path()
      ..moveTo(8, 7)
      ..lineTo(8, 5)
      ..arcToPoint(const Offset(10, 3), radius: const Radius.circular(2))
      ..lineTo(14, 3)
      ..arcToPoint(const Offset(16, 5), radius: const Radius.circular(2))
      ..lineTo(16, 7);
    canvas.drawPath(handle, p);
    canvas.drawLine(const Offset(12, 10.5), const Offset(12, 16.5), p);
    canvas.drawLine(const Offset(9, 13.5), const Offset(15, 13.5), p);
  }

  @override
  bool shouldRepaint(_FirstAidKitPainter old) => old.color != color || old.strokeWidth != strokeWidth;
}

/// İçi dolu oynat üçgeni (Lucide Play + fill-current).
class PlayFilled extends StatelessWidget {
  const PlayFilled({super.key, this.size = 12, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size.square(size), painter: _PlayPainter(color));
  }
}

class _PlayPainter extends CustomPainter {
  _PlayPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final path = Path()
      ..moveTo(6, 3)
      ..lineTo(20, 12)
      ..lineTo(6, 21)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PlayPainter old) => old.color != color;
}
