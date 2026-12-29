// lib/main.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'data/database.dart';
import 'providers/theme_provider.dart';
import 'providers/settings_provider.dart';
import 'providers/auth_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/main_navigation.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MinhajApp());
}

class MinhajApp extends StatelessWidget {
  const MinhajApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()..load()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()..load()),
        ChangeNotifierProvider(create: (_) => AuthProvider()..load()),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, tp, _) {
          final t = tp.theme;
          final dark = t.bg.computeLuminance() < 0.5;
          return MaterialApp(
            title: 'منهاج | Minhaj Study Book',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: ThemeData(
              useMaterial3: true,
              brightness: dark ? Brightness.dark : Brightness.light,
              scaffoldBackgroundColor: t.bg,
              colorScheme: ColorScheme(
                brightness: dark ? Brightness.dark : Brightness.light,
                primary: t.btn,
                onPrimary: t.bg,
                secondary: t.icon,
                onSecondary: t.bg,
                error: const Color(0xFFEF4444),
                onError: Colors.white,
                surface: t.card,
                onSurface: t.text,
              ),
              // ⭐ Card theme محسّن
              cardTheme: CardThemeData(
                color: t.card,
                elevation: 4,
                shadowColor: t.btn.withOpacity(0.3),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: t.sub.withOpacity(0.5)),
                ),
              ),
              // ⭐ Dialog theme محسّن
              dialogTheme: DialogThemeData(
                backgroundColor: t.card,
                elevation: 12,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: t.sub.withOpacity(0.5)),
                ),
              ),
              // ⭐ SnackBar theme
              snackBarTheme: SnackBarThemeData(
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              // ⭐ AppBar theme
              appBarTheme: AppBarTheme(
                backgroundColor: t.card,
                foregroundColor: t.text,
                elevation: 2,
                shadowColor: t.btn.withOpacity(0.3),
                centerTitle: true,
              ),
              // ⭐ ElevatedButton theme
              elevatedButtonTheme: ElevatedButtonThemeData(
                style: ElevatedButton.styleFrom(
                  backgroundColor: t.btn,
                  foregroundColor: t.bg,
                  elevation: 3,
                  shadowColor: t.btn.withOpacity(0.5),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
              // ⭐ OutlineButton theme
              outlinedButtonTheme: OutlinedButtonThemeData(
                style: OutlinedButton.styleFrom(
                  foregroundColor: t.text,
                  side: BorderSide(color: t.sub),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                ),
              ),
              // ⭐ InputDecoration theme
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: t.card,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: t.sub),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: t.btn, width: 2),
                ),
                labelStyle: TextStyle(color: t.sub),
                hintStyle: TextStyle(color: t.sub),
              ),
              // ⭐ FloatingActionButton
              floatingActionButtonTheme: FloatingActionButtonThemeData(
                backgroundColor: t.btn,
                foregroundColor: t.bg,
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              // ⭐ Chip
              chipTheme: ChipThemeData(
                backgroundColor: t.card,
                selectedColor: t.btn,
                labelStyle: TextStyle(color: t.text),
                side: BorderSide(color: t.sub),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              ),
            ),
            builder: (ctx, child) => Directionality(
              textDirection: TextDirection.rtl,
              child: child!,
            ),
            routes: {
              '/home': (_) => const MainNavigation(),
            },
            home: const SplashScreen(),
          );
        },
      ),
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(seconds: 2), _navigate);
  }

  Future<void> _navigate() async {
    if (!mounted) return;
    final db = AppDatabase();
    bool onboardingDone = false;
    bool loggedIn = false;
    try {
      onboardingDone = await db.getSetting<bool>('onboarding_done', false);
      loggedIn = await db.getSetting<bool>('auth_logged_in', false);
    } catch (_) {}
    if (!mounted) return;

    if (!onboardingDone) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    } else if (!loggedIn) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const LoginScreen()),
      );
    } else {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainNavigation()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.watch<ThemeProvider>().theme;
    return Scaffold(
      backgroundColor: t.bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: t.card,
                shape: BoxShape.circle,
                border: Border.all(color: t.btn, width: 3),
                boxShadow: [
                  BoxShadow(color: t.btn.withOpacity(0.3), blurRadius: 30, spreadRadius: 5),
                ],
              ),
              child: Icon(Icons.school, size: 80, color: t.btn),
            ),
            const SizedBox(height: 24),
            Text('منهاج',
                style: TextStyle(color: t.text, fontSize: 48, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Text('Minhaj | Study Book',
                style: TextStyle(color: t.icon, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text('طريقك الواضح للتفوق', style: TextStyle(color: t.sub, fontSize: 14)),
            const SizedBox(height: 48),
            SizedBox(
              width: 200,
              child: LinearProgressIndicator(
                color: t.btn,
                backgroundColor: t.card,
                minHeight: 6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}