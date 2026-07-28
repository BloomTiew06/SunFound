import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunfound/main.dart';
import 'package:sunfound/providers/auth_provider.dart';
import 'package:sunfound/providers/report_provider.dart';

/// Boots the real application widget (theme, routing, providers) to catch
/// wiring regressions early.
void main() {
  setUpAll(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('app starts on the login screen when logged out', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ReportProvider()),
        ],
        child: const SunFoundApp(initialRoute: '/login'),
      ),
    );
    expect(find.text('SunFound'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('register route is reachable from login', (tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AuthProvider()),
          ChangeNotifierProvider(create: (_) => ReportProvider()),
        ],
        child: const SunFoundApp(initialRoute: '/login'),
      ),
    );
    await tester.ensureVisible(find.text('Register now'));
    await tester.tap(find.text('Register now'));
    await tester.pumpAndSettle();
    expect(find.text('Sign up'), findsOneWidget);
  });
}
