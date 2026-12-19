import 'package:flutter/material.dart';

import 'app_state.dart';
import 'home_page.dart';
import 'login.dart';
import 'screens/status_screen.dart';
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

/// Uygulama açılınca giriş ekranını gösterir.
/// Giriş yapılınca ana sayfaya geçer.
class LoginGate extends StatelessWidget {
  const LoginGate({super.key});

  @override
  Widget build(BuildContext context) {
    return LoginScreen(
      onLogin: (profile_map) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => MainPage(profile_map: profile_map)),
        );
      },
      // Giriş yapmadan acil durum ekranı açılır.
      onEmergency: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const StatusScreen()),
      ),
    );
  }
}

/// Giriş yapıldıktan sonraki ana sayfa.
/// Giriş ekranından gelen bilgileri saklar ve modüllü ana ekranı açar.
class MainPage extends StatelessWidget {
  const MainPage({super.key, required this.profile_map});

  final Map<String, String> profile_map;

  @override
  Widget build(BuildContext context) {
    appState.user = profile_map;
    return const HomeShell();
  }
}
