import 'package:flutter/material.dart';

import 'app_state.dart';
import 'hz/hz_admin.dart';
import 'hz/hz_app.dart';
import 'login.dart';
import 'services/api_client.dart';
import 'services/session_store.dart';
import 'theme.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AppScope(
      notifier: appState,
      child: MaterialApp(
        title: 'Hazır',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const LoginGate(),
      ),
    );
  }
}

/// Uygulama açılınca: "Beni hatırla" ile kayıtlı oturum varsa doğrudan ana
/// ekrana geçer, yoksa giriş ekranını gösterir.
class LoginGate extends StatefulWidget {
  const LoginGate({super.key});

  @override
  State<LoginGate> createState() => _LoginGateState();
}

class _LoginGateState extends State<LoginGate> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _tryRememberedSession();
  }

  Future<void> _tryRememberedSession() async {
    final token = await SessionStore.token();
    if (token != null) {
      try {
        final json = await Api.post('/auth/session', {'token': token}) as Map<String, dynamic>;
        await appState.signIn(json, token: token);
        if (mounted) _openHome();
        return;
      } on ApiException catch (e) {
        // Anahtar geçersizse sil; sunucu kapalıysa sakla, sonra tekrar denenir.
        if (!e.offline) await SessionStore.clearToken();
      }
    }
    if (mounted) setState(() => _checking = false);
  }

  void _openHome() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HzApp()),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, size: 56, color: AppColors.before),
              SizedBox(height: 16),
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Hesabın açılıyor...', style: TextStyle(color: AppColors.muted)),
            ],
          ),
        ),
      );
    }
    return LoginScreen(
      onLoggedIn: _openHome,
      // Giriş yapmadan acil durum ekranı açılır.
      onEmergency: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const HzApp(initialTab: 'aninda')),
      ),
      // Yetkili paneli. Yetki kontrolü (isAdmin) Firebase'e geçince eklenecek.
      onAdmin: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const AdminApp()),
      ),
    );
  }
}
