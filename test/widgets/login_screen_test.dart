import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sunfound/providers/auth_provider.dart';
import 'package:sunfound/screens/login_screen.dart';

/// Wraps a screen with the providers and MaterialApp it expects in tests.
Widget makeTestApp(Widget screen) => ChangeNotifierProvider(
  create: (_) => AuthProvider(),
  child: MaterialApp(home: screen),
);

void main() {
  testWidgets('login blocks empty submission (FR-10)', (tester) async {
    await tester.pumpWidget(makeTestApp(const LoginScreen()));

    await tester.tap(find.text('Login'));
    await tester.pump();

    expect(find.text('Please enter your e-mail'), findsOneWidget);
    expect(find.text('Please enter your password'), findsOneWidget);
  });

  testWidgets('login screen shows app branding and a register link', (
    tester,
  ) async {
    await tester.pumpWidget(makeTestApp(const LoginScreen()));

    expect(find.text('SunFound'), findsOneWidget);
    expect(find.text('Register now'), findsOneWidget);
  });
}
