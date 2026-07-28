import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart' show kIsWeb, kReleaseMode;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'models/item_report.dart';
import 'theme/app_colors.dart';
import 'providers/auth_provider.dart';
import 'providers/report_provider.dart';
import 'screens/admin/admin_shell.dart';
import 'screens/claim_quiz_screen.dart';
import 'screens/home_feed_screen.dart';
import 'screens/image_gallery_screen.dart';
import 'screens/item_detail_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';
import 'screens/my_reports_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/register_screen.dart';
import 'screens/report_form_screen.dart';

import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:flutter/gestures.dart';

/// SunFound — A Digital Lost & Found Management Platform for
/// Sunway University (CSC2074 Final Project).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://siiccnwzoevuchvijibr.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InNpaWNjbnd6b2V2dWNodmlqaWJyIiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODQ1Mzg5NzcsImV4cCI6MjEwMDExNDk3N30.W_P2kI_I5xyTy8USpKKZ53MgcQPOZ6GAWPTxUG0RR0k',
  );

  // On the web there is no native SQLite; use the WebAssembly-backed
  // factory instead (development convenience — Android is the real target).
  // if (kIsWeb) {
  //   databaseFactory = databaseFactoryFfiWeb;
  // }

  final auth = AuthProvider();
  // Restore the persisted session BEFORE runApp so the initial route is
  // decided correctly (FR-03; see report BUG-05).
  await auth.tryRestoreSession();
  final initialRoute = !auth.isLoggedIn
      ? '/login'
      : auth.isAdmin
      ? '/admin'
      : '/main';
  runApp(
    // device_preview shows a selectable on-screen phone frame in debug so
    // the app can be previewed as a real device in Chrome; it is disabled
    // in release builds.
    DevicePreview(
      enabled: !kReleaseMode,
      builder: (context) => MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: auth),
          ChangeNotifierProvider(create: (_) => ReportProvider()),
        ],
        child: SunFoundApp(initialRoute: initialRoute),
      ),
    ),
  );
}

class SunFoundApp extends StatelessWidget {
  final String initialRoute;

  const SunFoundApp({super.key, required this.initialRoute});

  ThemeData _buildTheme() {
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        secondary: AppColors.primary,
        error: AppColors.danger,
      ),
      scaffoldBackgroundColor: Colors.white,
    );
    return base.copyWith(
      textTheme: GoogleFonts.interTextTheme(
        base.textTheme,
      ).apply(bodyColor: AppColors.textDark, displayColor: AppColors.textDark),
      // White app bars with a centred semibold title, as in the design.
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: AppColors.textDark,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.primary),
        titleTextStyle: GoogleFonts.inter(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: AppColors.textDark,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.cardSoft,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        indicatorColor: AppColors.primary.withValues(alpha: 0.12),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textGrey,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? AppColors.primary
                : AppColors.textGrey,
          ),
        ),
      ),
      // White outlined inputs with a hairline border (labels sit above).
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.primary, width: 1.8),
        ),
        hintStyle: GoogleFonts.inter(color: AppColors.textGrey, fontSize: 14),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.inter(
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
        linearTrackColor: AppColors.cardSoft,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scrollBehavior: MyCustomScrollBehavior(),
      home: const HomeFeedScreen(),
      title: 'SunFound',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(),
      // device_preview provides the locale/media-query overrides in debug.
      locale: DevicePreview.locale(context),
      initialRoute: initialRoute,
      onGenerateRoute: AppRouter.generate,
      builder: (context, child) {
        var content = child!;
        if (!kReleaseMode) {
          // Debug: device_preview draws the selectable device frame.
          content = DevicePreview.appBuilder(context, content);
        } else if (kIsWeb) {
          // Release web: keep a simple centred phone frame so the app is
          // not stretched full-width in the browser.
          content = _WebPhoneFrame(child: content);
        }
        return content;
      },
    );
  }
}

/// Wraps the app in a phone-shaped frame when it runs in a desktop
/// browser, so Chrome shows a mobile preview rather than a full-width
/// web page. On narrow windows (a real phone browser) it is a no-op.
class _WebPhoneFrame extends StatelessWidget {
  final Widget child;

  const _WebPhoneFrame({required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // On a narrow window (a real phone browser) fill the screen.
        if (constraints.maxWidth < 550) return child;
        const frameWidth = 400.0;
        final frameHeight = (constraints.maxHeight - 40).clamp(560.0, 900.0);
        final media = MediaQuery.of(context);
        return ColoredBox(
          color: const Color(0xFFE3EBF6),
          child: Center(
            child: Container(
              width: frameWidth,
              height: frameHeight,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.18),
                    blurRadius: 40,
                    offset: const Offset(0, 16),
                  ),
                ],
              ),
              // Report a phone-sized MediaQuery so the app lays out for a
              // phone rather than the full desktop window.
              child: MediaQuery(
                data: media.copyWith(
                  size: Size(frameWidth, frameHeight),
                  padding: EdgeInsets.zero,
                  viewPadding: EdgeInsets.zero,
                  viewInsets: EdgeInsets.zero,
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Centralised named-route table: every route string and its argument
/// type lives here, keeping the whole navigation flow auditable in one
/// place (report Table 6).
abstract final class AppRouter {
  static Route<dynamic>? generate(RouteSettings settings) {
    switch (settings.name) {
      case '/login':
        return _page(const LoginScreen(), settings);
      case '/register':
        return _page(const RegisterScreen(), settings);
      case '/main':
        return _page(const MainShell(), settings);
      case '/admin':
        return _page(const AdminShell(), settings);
      case '/home':
        return _page(const HomeFeedScreen(), settings);
      case '/item-detail':
        //final report = settings.arguments as ItemReport;
        /*return _page(ItemDetailScreen(report: report), settings);*/
        final report = settings.arguments;
        if (report is! ItemReport) {
          return _page(const HomeFeedScreen(), settings);
        }
        return _page(ItemDetailScreen(report: report), settings);
      case '/report':
        return _page(const ReportFormScreen(), settings);
      case '/edit-report':
        //final report = settings.arguments as ItemReport;
        //return _page(ReportFormScreen(existing: report), settings);
        final report = settings.arguments;
        if (report is! ItemReport) {
          return _page(const HomeFeedScreen(), settings);
        }
        return _page(ReportFormScreen(existing: report), settings);
      case '/my-reports':
        return _page(const MyReportsScreen(), settings);
      case '/profile':
        return _page(const ProfileScreen(), settings);
      case '/claim-quiz':
        final report = settings.arguments as ItemReport;
        return _page(ClaimQuizScreen(report: report), settings);
      case '/gallery':
        final args = settings.arguments as GalleryArgs;
        return _page(ImageGalleryScreen(args: args), settings);
      default:
        return null;
    }
  }

  static MaterialPageRoute<void> _page(Widget screen, RouteSettings settings) =>
      MaterialPageRoute(builder: (_) => screen, settings: settings);
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
    PointerDeviceKind.unknown,
  };
}
