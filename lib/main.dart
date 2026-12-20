import 'package:flutter/material.dart';

import 'hz/hz_admin.dart';
import 'hz/hz_app.dart';
import 'hz/hz_firebase.dart';
import 'login.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await HzFirebase.init();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Akım',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      home: const LoginGate(),
    );
  }
}

/// Uygulama açılınca: "Beni hatırla" ile açık bir Firebase oturumu varsa
/// doğrudan ana ekrana geçer, yoksa giriş ekranını gösterir.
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
    final user = HzFirebase.user;
    if (user != null) {
      try {
        await HzFirebase.ensureProfile(user);
        if (mounted) _openHome();
        return;
      } catch (_) {
        // İnternet yoksa giriş ekranı gösterilir; oturum açık kalır.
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
      // Yetkili paneli: yalnızca users/{uid}.isAdmin = true olan hesaplar.
      onAdmin: () => Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AdminApp()),
      ),
    );
  }
}
