import 'package:flutter/material.dart';

/// Renkler: beton grisi zemin, koyu yazı ve düğmeler, acil durum turuncu-kırmızı
class _AppColors {
  static const background = Color(0xFFE6E8E9);
  static const text = Color(0xFF1B2328);
  static const muted = Color(0xFF4A555C);
  static const border = Color(0xFFC3C9CC);
  static const primary = Color(0xFF1B2328);
  static const emergency = Color(0xFFD2470F);
  static const error = Color(0xFFA3360A);
}

/// Giriş ekranı: kullanıcı adı, e-posta ve şifre alır.
///
/// Kullanım:
///   final credentials = await LoginScreen.show(context);
///   // credentials: {'username': ..., 'phone': ..., 'password': ...}
///   // Kullanıcı geri tuşuyla çıkarsa null döner.
class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    this.onLogin,
    this.onEmergency,
    this.onSignUp,
    this.onForgotPassword,
  });

  /// Verilirse "Giriş yap"a basılınca girilenler buraya gelir.
  /// Verilmezse ekran kapanır ve girilenleri Navigator ile döndürür.
  final void Function(Map<String, String> credentials)? onLogin;

  /// "Giriş yapmadan acil durum" düğmesine basılınca çalışır.
  final VoidCallback? onEmergency;
  final VoidCallback? onSignUp;
  final VoidCallback? onForgotPassword;

  /// Ekranı açar, "Giriş yap"a basılınca girilenleri Map olarak döndürür.
  static Future<Map<String, String>?> show(
    BuildContext context, {
    VoidCallback? onEmergency,
    VoidCallback? onSignUp,
    VoidCallback? onForgotPassword,
  }) {
    return Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(
        builder: (_) => LoginScreen(
          onEmergency: onEmergency,
          onSignUp: onSignUp,
          onForgotPassword: onForgotPassword,
        ),
      ),
    );
  }

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _username = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _username.dispose();
    _phone.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final Map<String, String> credentials = {
      'username': _username.text.trim(),
      'phone': _phone.text.trim(),
      'password': _password.text,
    };
    if (widget.onLogin != null) {
      widget.onLogin!(credentials);
    } else {
      Navigator.of(context).pop(credentials);
    }
  }

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$feature henüz hazır değil')),
    );
  }

  InputDecoration _fieldDecoration({Widget? suffix}) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: color, width: 2),
        );
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: border(_AppColors.border),
      focusedBorder: border(_AppColors.primary),
      errorBorder: border(_AppColors.error),
      focusedErrorBorder: border(_AppColors.error),
      errorStyle: const TextStyle(
        color: _AppColors.error,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
      suffixIcon: suffix,
    );
  }

  Widget _fieldLabel(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: _AppColors.text,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    const fieldTextStyle = TextStyle(fontSize: 17, color: _AppColors.text);

    return Scaffold(
      backgroundColor: _AppColors.background,
      body: SafeArea(
        bottom: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Logo ve başlık
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 56,
                        height: 56,
                        decoration: BoxDecoration(
                          color: _AppColors.primary,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.check_rounded,
                            color: Colors.white, size: 36),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Hazır',
                      style: TextStyle(
                        fontSize: 44,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        color: _AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Afetten önce, afet anında ve sonrasında yanında.',
                      style: TextStyle(
                          fontSize: 17, height: 1.4, color: _AppColors.muted),
                    ),
                    const SizedBox(height: 24),

                    // Kullanıcı adı
                    _fieldLabel('Kullanıcı adı'),
                    TextFormField(
                      controller: _username,
                      style: fieldTextStyle,
                      decoration: _fieldDecoration(),
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.username],
                      validator: (v) => (v == null || v.trim().isEmpty)
                          ? 'Kullanıcı adını yaz'
                          : null,
                    ),
                    const SizedBox(height: 14),

                    // Telefon
                    _fieldLabel('Telefon numarası'),
                    TextFormField(
                      controller: _phone,
                      style: fieldTextStyle,
                      decoration: _fieldDecoration().copyWith(hintText: '05xx xxx xx xx'),
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.telephoneNumber],
                      validator: (v) {
                        final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                        if (digits.isEmpty) return 'Telefon numaranı yaz';
                        if (digits.length < 10 || digits.length > 12) {
                          return 'Geçerli bir telefon numarası yaz';
                        }
                        return null;
                      },
                    ),
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Afet anında konumunu ekiplere iletmek için kullanılır.',
                        style: TextStyle(fontSize: 13, color: _AppColors.muted),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Şifre
                    _fieldLabel('Şifre'),
                    TextFormField(
                      controller: _password,
                      style: fieldTextStyle,
                      obscureText: _obscurePassword,
                      decoration: _fieldDecoration(
                        suffix: IconButton(
                          tooltip:
                              _obscurePassword ? 'Şifreyi göster' : 'Şifreyi gizle',
                          color: _AppColors.muted,
                          icon: Icon(_obscurePassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined),
                          onPressed: () =>
                              setState(() => _obscurePassword = !_obscurePassword),
                        ),
                      ),
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      onFieldSubmitted: (_) => _submit(),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Şifreni yaz';
                        if (v.length < 6) {
                          return 'Şifre en az 6 karakter olmalı';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    // Giriş düğmesi
                    FilledButton(
                      onPressed: _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: _AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        textStyle: const TextStyle(
                            fontSize: 19, fontWeight: FontWeight.w800),
                      ),
                      child: const Text('Giriş yap'),
                    ),
                    const SizedBox(height: 4),

                    // Bağlantılar
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: widget.onForgotPassword ??
                              () => _showComingSoon('Şifre yenileme'),
                          style: TextButton.styleFrom(
                            foregroundColor: _AppColors.primary,
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            textStyle: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('Şifremi unuttum'),
                        ),
                        TextButton(
                          onPressed:
                              widget.onSignUp ?? () => _showComingSoon('Kayıt'),
                          style: TextButton.styleFrom(
                            foregroundColor: _AppColors.primary,
                            minimumSize: const Size(44, 44),
                            padding: EdgeInsets.zero,
                            textStyle: const TextStyle(
                                fontSize: 15, fontWeight: FontWeight.w700),
                          ),
                          child: const Text('Kayıt ol'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Acil durumda giriş yapman gerekmez.',
                      style: TextStyle(fontSize: 14, color: _AppColors.muted),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),

      // Altta her zaman görünen kırmızı acil durum düğmesi
      bottomNavigationBar: Material(
        color: _AppColors.emergency,
        child: InkWell(
          onTap: widget.onEmergency ?? () => _showComingSoon('Acil durum ekranı'),
          child: SafeArea(
            top: false,
            child: SizedBox(
              height: 68,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.warning_amber_rounded,
                      color: Colors.white, size: 28),
                  SizedBox(width: 10),
                  Text(
                    'Giriş yapmadan acil durum',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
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
