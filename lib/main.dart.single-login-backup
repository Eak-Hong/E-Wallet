import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'services/settings_service.dart';
import 'services/language_service.dart';
import 'services/fcm_service.dart';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'screens/session_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await FcmService.initialize();

  if (!kIsWeb) {
    OneSignal.initialize(
      'bcdc90d6-30fe-4d64-a757-1ac53bb90c0f',
    );

    await OneSignal.Notifications.requestPermission(true);
  }

  runApp(const EWalletApp());
}

class EWalletApp extends StatelessWidget {
  const EWalletApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsService.darkModeNotifier,
      builder: (context, isDarkMode, child) {
        return ValueListenableBuilder<String>(
          valueListenable: LanguageService.languageNotifier,
          builder: (context, language, child) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'E-Wallet',

              theme: _lightTheme(),

              darkTheme: _darkTheme(),

              themeMode: isDarkMode
                  ? ThemeMode.dark
                  : ThemeMode.light,

              home: const SessionGate(),
            );
          },
        );
      },
    );
  }

  ThemeData _lightTheme() {
    return ThemeData(
      useMaterial3: true,

      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.light,
      ),

      scaffoldBackgroundColor: Colors.grey.shade50,

      cardColor: Colors.white,

      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
        centerTitle: false,
      ),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),

      textTheme: GoogleFonts.notoSansKhmerTextTheme(),
    );
  }

  ThemeData _darkTheme() {
    return ThemeData(
      useMaterial3: true,

      colorScheme: ColorScheme.fromSeed(
        seedColor: Colors.blue,
        brightness: Brightness.dark,
      ),

      scaffoldBackgroundColor:
          const Color(0xFF121212),

      cardColor:
          const Color(0xFF1E1E1E),

      appBarTheme: const AppBarTheme(
        backgroundColor:
            Color(0xFF121212),
        foregroundColor:
            Colors.white,
        elevation: 0,
        centerTitle: false,
      ),

      inputDecorationTheme:
          InputDecorationTheme(
        filled: true,
        fillColor:
            const Color(0xFF1E1E1E),
        border:
            OutlineInputBorder(
          borderRadius:
              BorderRadius.circular(12),
        ),
      ),

      textTheme:
          GoogleFonts.notoSansKhmerTextTheme(
        ThemeData.dark().textTheme,
      ),
    );
  }
}
