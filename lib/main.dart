import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ruangpendidik/providers/card_settings_provider.dart';
import 'package:ruangpendidik/providers/journal_settings_provider.dart';
import 'package:ruangpendidik/providers/sort_settings_provider.dart';
import 'package:ruangpendidik/screens/splash_screen.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await Supabase.initialize(
    url: 'https://wpqggfwiyvmqmedvamsv.supabase.co',
    anonKey: 'REDACTED_JWT',
  );

  // Initialize date formatting for Indonesian locale
  await initializeDateFormatting('id_ID', null); 
  runApp(const TeacherDashboardApp());
}

// Global Supabase client instance
final supabase = Supabase.instance.client;

class TeacherDashboardApp extends StatelessWidget {
  const TeacherDashboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (context) => CardSettingsProvider()),
        ChangeNotifierProvider(create: (context) => JournalSettingsProvider()),
        ChangeNotifierProvider(create: (_) => SortSettingsProvider()),
      ],
      child: MaterialApp(
        title: 'Dashboard Guru',
        theme: ThemeData(
          primarySwatch: Colors.lightBlue,
          scaffoldBackgroundColor: Colors.lightBlue[50],
          fontFamily: 'Montserrat',
        ),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate, // Corrected from GlobalWidgetsDelegations
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('id', 'ID'),
        ],
        home: const SplashScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
