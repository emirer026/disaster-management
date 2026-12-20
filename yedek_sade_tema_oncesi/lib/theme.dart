import 'package:flutter/material.dart';

/// Hazır tasarım sistemi: açık, sakin, yumuşak renkler.
///
/// Zemin hafif gri, kartlar beyaz; ayrım ince çizgilerle yapılır, gölge yok.
/// Renkler doygun değil, yumuşak; yalnızca anlam taşıdığında kullanılır:
/// mavi (hazırlık, ana eylem), kırmızı (acil), yeşil (güvende).
/// Yazı: Barlow; sade ve okunaklı.
class AppColors {
  // ---- Yüzeyler ----
  static const background = Color(0xFFF4F5F3);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceHigh = Color(0xFFF0F2EF);

  /// Yazı kutuları.
  static const inset = Color(0xFFFFFFFF);
  static const track = Color(0xFFE6E9E5);

  // ---- Yazı (dört seviye) ----
  static const text = Color(0xFF1F2523);
  static const textSecondary = Color(0xFF474F4C);
  static const muted = Color(0xFF6A726F);
  static const faint = Color(0xFF9AA19E);

  // ---- Çizgiler ----
  static const hairline = Color(0xFFE4E7E3);
  static const border = Color(0xFFD6DAD5);
  static const borderStrong = Color(0xFFB8BEB9);

  // ---- Anlam renkleri (yumuşak) ----
  /// Sakin mavi: hazırlık ve ana eylem.
  static const primary = Color(0xFF3B78AD);
  static const emergency = Color(0xFFD14545);
  static const emergencySoft = Color(0xFFFBECEB);
  static const safe = Color(0xFF3A8A5A);
  static const safeSoft = Color(0xFFE8F3EC);
  static const warning = Color(0xFFB0761E);
  static const warningSoft = Color(0xFFFBF2E1);
  static const info = Color(0xFF3B78AD);
  static const infoSoft = Color(0xFFE7EFF7);

  /// İkaz şeridi (yalnızca çizimlerde).
  static const hazard = Color(0xFFF2C230);
  static const hazardDark = Color(0xFF1F2523);

  // ---- Bölüm renkleri ----
  static const before = primary;
  static const during = emergency;
  static const after = safe;

  /// Bölüm renklerinin yumuşak zemini.
  static Color soft(Color c) => Color.alphaBlend(c.withAlpha(28), surface);

  /// Çizimlerdeki insan figürü.
  static const figure = Color(0xFF2B3330);

  // Eski adlar (bazı ekranlar kullanıyor).
  static const night = background;
  static const nightCard = surface;
  static const nightText = text;
  static const nightMuted = muted;
}

/// Renkli zemin üstünde okunur yazı/simge rengi: sarı gibi açık
/// zeminlerde koyu, diğerlerinde beyaz (en az 3:1 kontrast).
Color onColor(Color background) =>
    background.computeLuminance() > 0.45 ? AppColors.hazardDark : Colors.white;

/// Köşe yuvarlaklıkları: tabelalar gibi az yuvarlak.
class AppRadius {
  static const double sm = 6; // etiket, küçük kutu
  static const double md = 10; // kart, düğme, yazı kutusu
  static const double lg = 16; // kart, alttan açılan pencere
}

/// Boşluklar: 4'ün katları.
class AppSpace {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

const String appFont = 'Barlow';

ThemeData buildAppTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.primary,
    brightness: Brightness.light,
  ).copyWith(
    primary: AppColors.primary,
    onPrimary: Colors.white,
    secondary: AppColors.info,
    onSecondary: Colors.white,
    secondaryContainer: AppColors.surfaceHigh,
    onSecondaryContainer: AppColors.text,
    surface: AppColors.surface,
    onSurface: AppColors.text,
    onSurfaceVariant: AppColors.muted,
    surfaceContainerLowest: AppColors.surface,
    surfaceContainerLow: AppColors.background,
    surfaceContainer: AppColors.surfaceHigh,
    surfaceContainerHigh: AppColors.surfaceHigh,
    surfaceContainerHighest: AppColors.surfaceHigh,
    surfaceTint: Colors.transparent,
    outline: AppColors.border,
    outlineVariant: AppColors.hairline,
    error: AppColors.emergency,
    onError: Colors.white,
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md));
  OutlineInputBorder inputBorder(Color color, [double width = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: color, width: width),
      );
  final base = ThemeData(useMaterial3: true, brightness: Brightness.light, fontFamily: appFont);
  return base.copyWith(
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
    textTheme: base.textTheme.apply(
      fontFamily: appFont,
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: AppColors.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: AppColors.hairline)),
      titleTextStyle: TextStyle(
        fontFamily: appFont,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: AppColors.text,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        disabledBackgroundColor: AppColors.track,
        disabledForegroundColor: AppColors.faint,
        minimumSize: const Size.fromHeight(54),
        shape: rounded,
        textStyle: const TextStyle(fontFamily: appFont, fontSize: 17, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size.fromHeight(54),
        side: const BorderSide(color: AppColors.border),
        shape: rounded,
        textStyle: const TextStyle(fontFamily: appFont, fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        textStyle: const TextStyle(fontFamily: appFont, fontWeight: FontWeight.w600),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.inset,
      labelStyle: const TextStyle(color: AppColors.muted),
      hintStyle: const TextStyle(color: AppColors.faint),
      border: inputBorder(AppColors.border),
      enabledBorder: inputBorder(AppColors.border),
      focusedBorder: inputBorder(AppColors.primary, 1.6),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.infoSoft,
      side: const BorderSide(color: AppColors.border),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.sm)),
      showCheckmark: false,
      labelStyle: const TextStyle(
          fontFamily: appFont, color: AppColors.text, fontWeight: FontWeight.w600),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? Colors.white : AppColors.borderStrong),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.safe : AppColors.track),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.primary : AppColors.surface),
      side: const BorderSide(color: AppColors.borderStrong, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: const BorderSide(color: AppColors.border),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      dragHandleColor: AppColors.borderStrong,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.text,
      contentTextStyle: const TextStyle(fontFamily: appFont, color: Colors.white, fontSize: 15),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.md)),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.primary,
      linearTrackColor: AppColors.track,
    ),
    dividerTheme: const DividerThemeData(color: AppColors.hairline, thickness: 1, space: 1),
  );
}

/// İmza öğesi: sarı-siyah ikaz şeridi. Afet anı ekranlarının üstünde durur.
class HazardStripe extends StatelessWidget {
  const HazardStripe({super.key, this.height = 8});

  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: const CustomPaint(painter: _HazardPainter()),
    );
  }
}

class _HazardPainter extends CustomPainter {
  const _HazardPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = AppColors.hazardDark);
    final yellow = Paint()..color = AppColors.hazard;
    final w = size.height * 1.6;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width + size.height; x += w * 2) {
      final path = Path()
        ..moveTo(x, size.height)
        ..lineTo(x + size.height, 0)
        ..lineTo(x + size.height + w, 0)
        ..lineTo(x + w, size.height)
        ..close();
      canvas.drawPath(path, yellow);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sade kart: beyaz zemin, ince çizgi, gölge yok.
/// accent verilirse yalnızca dokununca dalga rengi olarak kullanılır.
class SignCard extends StatelessWidget {
  const SignCard({
    super.key,
    required this.child,
    this.accent,
    this.onTap,
    this.padding = const EdgeInsets.all(AppSpace.lg),
    this.color = AppColors.surface,
    this.borderColor = AppColors.hairline,
  });

  final Widget child;
  final Color? accent;
  final VoidCallback? onTap;
  final EdgeInsets padding;
  final Color color;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    final accent = this.accent;
    return Material(
      color: color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: borderColor),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        splashColor: accent?.withAlpha(30),
        highlightColor: accent?.withAlpha(16),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Simge kutusu: rengin yumuşak tonu üzerinde renkli simge.
class SignIcon extends StatelessWidget {
  const SignIcon(this.icon, {super.key, required this.color, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.soft(color),
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Icon(icon, color: color, size: size * 0.54),
    );
  }
}
