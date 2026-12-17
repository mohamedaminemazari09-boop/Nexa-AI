import 'package:flutter/material.dart';
import 'features/auth/auth_screen.dart';

void main() => runApp(const NexaAIApp());

class NexaAIApp extends StatelessWidget {
  const NexaAIApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Nexa AI',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF83B8FF),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
      scaffoldBackgroundColor: const Color(0xFF0B0D12),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(14)),
        ),
      ),
    ),
    home: const Directionality(
      textDirection: TextDirection.rtl,
      child: AuthScreen(),
    ),
  );
}
