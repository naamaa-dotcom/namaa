import 'package:flutter/material.dart';
import 'screens/app_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const NamaaApp());
}

class NamaaApp extends StatelessWidget {
  const NamaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD6AF55);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'نماء | Namaa',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF151515),
        colorScheme: ColorScheme.fromSeed(
          seedColor: gold,
          brightness: Brightness.dark,
          surface: const Color(0xFF202020),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF151515),
          foregroundColor: gold,
          centerTitle: false,
        ),
        cardTheme: CardTheme(
          color: const Color(0xFF252525),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF252525),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      home: const AppShell(),
    );
  }
}
