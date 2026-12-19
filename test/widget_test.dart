import 'package:flutter_test/flutter_test.dart';

import 'package:afad/main.dart';

void main() {
  testWidgets('Uygulama giriş ekranıyla açılır', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());
    expect(find.text('Giriş yap'), findsOneWidget);
    expect(find.text('Giriş yapmadan acil durum'), findsOneWidget);
  });
}
