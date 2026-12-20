import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'hz/hz_firebase.dart';
import 'theme.dart' show appFont;

/// Giriş ekranının açık renkleri. Uygulamanın geri kalanı koyu temadadır.
class _C {
  static const background = Color(0xFFF3F4F6);
  static const grid = Color(0xFFE7E9EC);
  static const card = Colors.white;
  static const cardFooter = Color(0xFFF9FAFB);
  static const border = Color(0xFFE5E7EB);
  static const field = Color(0xFFD1D5DB);
  static const text = Color(0xFF111827);
  static const muted = Color(0xFF6B7280);
  static const hint = Color(0xFF9CA3AF);
  static const tabTrack = Color(0xFFF3F4F6);
  static const red = Color(0xFFDC2626);
  static const redSoft = Color(0xFFFEF2F2);
  static const redBorder = Color(0xFFFCA5A5);
  static const amber = Color(0xFFB45309);
}

ThemeData _lightTheme(BuildContext context) {
  OutlineInputBorder border(Color c, [double w = 1.2]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c, width: w),
      );
  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: appFont,
    colorScheme: ColorScheme.fromSeed(seedColor: _C.text, brightness: Brightness.light).copyWith(
      primary: _C.text,
      onPrimary: Colors.white,
      surface: _C.card,
      onSurface: _C.text,
      error: _C.red,
    ),
    scaffoldBackgroundColor: _C.background,
  );
  return base.copyWith(
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      hintStyle: const TextStyle(color: _C.hint, fontSize: 15.5),
      prefixIconColor: _C.muted,
      suffixIconColor: _C.muted,
      border: border(_C.field),
      enabledBorder: border(_C.field),
      focusedBorder: border(_C.text, 1.6),
      errorBorder: border(_C.red),
      focusedErrorBorder: border(_C.red, 1.6),
      errorStyle: const TextStyle(color: _C.red, fontWeight: FontWeight.w600),
    ),
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? _C.text : Colors.white),
      side: const BorderSide(color: _C.field, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: _C.text),
    snackBarTheme: Theme.of(context).snackBarTheme,
  );
}

/// Giriş ve kayıt ekranı. Telefon numarası ve şifreyle çalışır.
///
/// Bilgiler DIS MAN API'ye gider; şifre telefonda saklanmaz.
/// "Beni hatırla" seçilirse sunucunun verdiği oturum anahtarı saklanır ve
/// uygulama bir dahaki açılışta doğrudan ana ekrana geçer.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, required this.onLoggedIn, this.onEmergency, this.onAdmin});

  /// Giriş ya da kayıt başarılı olunca çalışır (Firebase oturumu açılmıştır).
  final VoidCallback onLoggedIn;

  /// "Acil Yardım" düğmesi: giriş yapmadan acil durum ekranı.
  final VoidCallback? onEmergency;

  /// "Yetkili girişi" başarılı olunca (users/{uid}.isAdmin = true) çalışır.
  final VoidCallback? onAdmin;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _password2 = TextEditingController();

  bool _register = false;
  bool _remember = true;
  bool _obscure = true;
  bool _busy = false;
  bool _adminMode = false;
  String? _error;

  /// null: kontrol ediliyor, '': sunucu hazır, dolu: sorun metni.
  String? _server;

  @override
  void initState() {
    super.initState();
    _restoreForm();
    _checkServer();
  }

  Future<void> _restoreForm() async {
    final phone = await HzFirebase.lastPhone();
    final remember = await HzFirebase.remember();
    if (!mounted) return;
    setState(() {
      if (phone != null && _phone.text.isEmpty) _phone.text = phone;
      _remember = remember;
    });
  }

  /// Firebase'e geçildi; ayrı sunucu kontrolü yok.
  Future<void> _checkServer() async {
    if (mounted) setState(() => _server = '');
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _password.dispose();
    _password2.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final user = (_register && !_adminMode)
          ? await HzFirebase.register(
              name: _name.text.trim(),
              phone: _phone.text,
              password: _password.text,
              remember: _remember,
            )
          : await HzFirebase.signIn(phone: _phone.text, password: _password.text, remember: _remember);
      final admin = await HzFirebase.ensureProfile(user);
      if (!mounted) return;
      if (_adminMode) {
        if (!admin) {
          await HzFirebase.signOut();
          if (mounted) setState(() => _error = 'Bu hesabın yetkili izni yok.');
          return;
        }
        widget.onAdmin?.call();
      } else {
        widget.onLoggedIn();
      }
    } on HzAuthException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on FirebaseException catch (e) {
      if (mounted) {
        setState(() => _error = e.code == 'permission-denied'
            ? 'Firestore kuralları izin vermiyor. firestore.rules yayımlandı mı?'
            : 'Firebase hatası: ${e.code}');
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Bağlantı kurulamadı. İnternetini kontrol edip tekrar dene.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _switchMode(bool register) {
    if (_register == register || _busy) return;
    setState(() {
      if (register) _adminMode = false;
      _register = register;
      _error = null;
      _password2.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: _lightTheme(context),
      child: Scaffold(
        backgroundColor: _C.background,
        body: Stack(
          children: [
            const Positioned.fill(child: CustomPaint(painter: _GridPainter())),
            // Arkadaki büyük, soluk logo
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: FractionallySizedBox(
                    widthFactor: 0.95,
                    child: Opacity(
                      opacity: 0.05,
                      child: Image.asset('assets/logo.png', fit: BoxFit.contain),
                    ),
                  ),
                ),
              ),
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, box) => SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: box.maxHeight - 48),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: _card(),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card() {
    return Container(
      decoration: BoxDecoration(
        color: _C.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _C.border),
        boxShadow: const [
          BoxShadow(color: Color(0x14000000), blurRadius: 30, offset: Offset(0, 12)),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(26, 30, 26, 22),
            child: AutofillGroup(
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(child: Image.asset('assets/logo.png', width: 60, height: 60)),
                    const SizedBox(height: 12),
                    const Text('Akım',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 32, fontWeight: FontWeight.w800, color: _C.text, height: 1.1)),
                    const SizedBox(height: 6),
                    const Text('Afetten önce, afet anında ve sonrasında yanında.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 15, color: _C.muted)),
                    const SizedBox(height: 24),
                    _tabs(),
                    const SizedBox(height: 22),
                    ..._fields(),
                    const SizedBox(height: 6),
                    _rememberRow(),
                    if (_adminMode) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.verified_user_outlined, size: 18, color: Color(0xFF047857)),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text('Yetkili girişi: AFAD koordinasyon hesabınla giriş yap.',
                                  style: TextStyle(fontSize: 13.5, color: Color(0xFF065F46))),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      const SizedBox(height: 8),
                      _errorBox(_error!),
                    ],
                    const SizedBox(height: 14),
                    _submitButton(),
                    const SizedBox(height: 18),
                    _orDivider(),
                    const SizedBox(height: 18),
                    _emergencyButton(),
                    const SizedBox(height: 10),
                    const Text('Acil durumda giriş yapman gerekmez.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13.5, color: _C.muted)),
                    if (widget.onAdmin != null) ...[
                      const SizedBox(height: 6),
                      Center(
                        child: TextButton.icon(
                          onPressed: _busy
                              ? null
                              : () => setState(() {
                                    _adminMode = !_adminMode;
                                    _register = false;
                                    _error = null;
                                  }),
                          style: TextButton.styleFrom(foregroundColor: _C.text),
                          icon: Icon(_adminMode ? Icons.arrow_back : Icons.verified_user_outlined, size: 18),
                          label: Text(_adminMode ? 'Vatandaş girişine dön' : 'Yetkili girişi',
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                    _serverStatus(),
                  ],
                ),
              ),
            ),
          ),
          Container(
            decoration: const BoxDecoration(
              color: _C.cardFooter,
              border: Border(top: BorderSide(color: _C.border)),
            ),
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_register ? 'Hesabın var mı? ' : 'Hesabın yok mu? ',
                    style: const TextStyle(fontSize: 15, color: _C.muted)),
                InkWell(
                  onTap: () => _switchMode(!_register),
                  child: Text(
                    _register ? 'Giriş yap' : 'Kayıt ol',
                    style: const TextStyle(
                      fontSize: 15,
                      color: _C.text,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _fields() {
    const fieldText = TextStyle(fontSize: 16, color: _C.text);
    return [
      if (_register) ...[
        _label('Ad soyad'),
        TextFormField(
          controller: _name,
          style: fieldText,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          autofillHints: const [AutofillHints.name],
          decoration: const InputDecoration(hintText: 'Adın ve soyadın'),
          validator: (v) => (v == null || v.trim().isEmpty) ? 'Adını yaz' : null,
        ),
        const SizedBox(height: 16),
      ],
      _label('Telefon numarası'),
      TextFormField(
        controller: _phone,
        style: fieldText,
        keyboardType: TextInputType.phone,
        textInputAction: TextInputAction.next,
        autofillHints: const [AutofillHints.telephoneNumber],
        decoration: const InputDecoration(
          prefixIcon: Icon(Icons.phone_outlined, size: 20),
          hintText: '05xx xxx xx xx',
        ),
        validator: (v) {
          final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
          if (digits.isEmpty) return 'Telefon numaranı yaz';
          if (HzFirebase.normalizePhone(digits).length != 12) {
            return 'Geçerli bir numara yaz (örn. 0532 123 45 67)';
          }
          return null;
        },
      ),
      const Padding(
        padding: EdgeInsets.only(top: 6),
        child: Text('Afet anında konumunu ekiplere iletmek için kullanılır.',
            style: TextStyle(fontSize: 13, color: _C.muted)),
      ),
      const SizedBox(height: 16),
      Row(
        children: [
          Expanded(child: _label('Şifre')),
          if (!_register)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: InkWell(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Şifre yenileme SMS servisi bağlanınca açılacak.')),
                ),
                child: const Text('Şifremi unuttum?',
                    style: TextStyle(fontSize: 14, color: _C.text, fontWeight: FontWeight.w500)),
              ),
            ),
        ],
      ),
      TextFormField(
        controller: _password,
        style: fieldText,
        obscureText: _obscure,
        textInputAction: _register ? TextInputAction.next : TextInputAction.done,
        autofillHints: [_register ? AutofillHints.newPassword : AutofillHints.password],
        onFieldSubmitted: (_) {
          if (!_register && !_busy) _submit();
        },
        decoration: InputDecoration(
          hintText: 'Şifreniz',
          suffixIcon: IconButton(
            tooltip: _obscure ? 'Şifreyi göster' : 'Şifreyi gizle',
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
        ),
        validator: (v) {
          if (v == null || v.isEmpty) return 'Şifreni yaz';
          if (v.length < 6) return 'Şifre en az 6 karakter olmalı';
          return null;
        },
      ),
      if (_register) ...[
        const SizedBox(height: 16),
        _label('Şifre tekrar'),
        TextFormField(
          controller: _password2,
          style: fieldText,
          obscureText: _obscure,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) {
            if (!_busy) _submit();
          },
          decoration: const InputDecoration(hintText: 'Şifreni tekrar yaz'),
          validator: (v) => v != _password.text ? 'Şifreler aynı değil' : null,
        ),
      ],
    ];
  }

  Widget _tabs() {
    Widget tab(String text, bool register) {
      final selected = _register == register;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          child: GestureDetector(
            onTap: () => _switchMode(register),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(9),
                boxShadow: selected
                    ? const [BoxShadow(color: Color(0x1A000000), blurRadius: 4, offset: Offset(0, 1))]
                    : null,
              ),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? _C.text : _C.muted,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _C.tabTrack,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(children: [tab('Giriş Yap', false), tab('Kayıt Ol', true)]),
    );
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: _C.text)),
      );

  Widget _rememberRow() {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _remember = !_remember),
      child: Row(
        children: [
          Checkbox(
            value: _remember,
            onChanged: (v) => setState(() => _remember = v ?? false),
            visualDensity: VisualDensity.compact,
          ),
          const Text('Beni hatırla',
              style: TextStyle(fontSize: 14.5, color: _C.text, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _submitButton() {
    return FilledButton(
      onPressed: _busy ? null : _submit,
      style: FilledButton.styleFrom(
        backgroundColor: _C.text,
        foregroundColor: Colors.white,
        disabledBackgroundColor: const Color(0xFF4B5563),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
      ),
      child: _busy
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
            )
          : Text(_adminMode ? 'Yetkili Girişi Yap' : (_register ? 'Kayıt Ol' : 'Giriş Yap')),
    );
  }

  Widget _orDivider() {
    return const Row(
      children: [
        Expanded(child: Divider(color: _C.border, thickness: 1)),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('veya', style: TextStyle(fontSize: 13.5, color: _C.muted)),
        ),
        Expanded(child: Divider(color: _C.border, thickness: 1)),
      ],
    );
  }

  Widget _emergencyButton() {
    return Semantics(
      button: true,
      label: 'Acil Yardım: giriş yapmadan hızlı ihbar ve SOS',
      excludeSemantics: true,
      child: Material(
        color: _C.redSoft,
        shape: const StadiumBorder(side: BorderSide(color: _C.redBorder, width: 1.2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: widget.onEmergency,
          child: const Padding(
            padding: EdgeInsets.symmetric(vertical: 13, horizontal: 16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.notifications_active_outlined, color: _C.red, size: 22),
                    SizedBox(width: 8),
                    Text('Acil Yardım',
                        style: TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w600, color: _C.red)),
                  ],
                ),
                SizedBox(height: 2),
                Text('Giriş yapmadan hızlı ihbar ve SOS',
                    style: TextStyle(fontSize: 14, color: _C.red)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _errorBox(String text) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _C.redSoft,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: _C.redBorder),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: _C.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(text,
                style: const TextStyle(color: _C.red, fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        ],
      ),
    );
  }

  /// Sunucu sorunu varsa küçük bir satır; her şey yolundaysa hiçbir şey göstermez.
  Widget _serverStatus() {
    final server = _server;
    if (server == null || server.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 18, color: _C.amber),
          const SizedBox(width: 8),
          Expanded(
            child: Text(server, style: const TextStyle(fontSize: 13, color: _C.amber)),
          ),
          TextButton(onPressed: _checkServer, child: const Text('Tekrar dene')),
        ],
      ),
    );
  }
}

/// Arka plandaki ince kareli desen.
class _GridPainter extends CustomPainter {
  const _GridPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = _C.grid
      ..strokeWidth = 1;
    const step = 48.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
