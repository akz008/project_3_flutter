import 'package:flutter/material.dart';
import 'package:project_3/database/database_helper.dart';
import 'package:project_3/screens/register_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database;
  await DatabaseHelper.instance.seedProducts();
  runApp(const TokoYayangApp());
}

class TokoYayangApp extends StatelessWidget {
  const TokoYayangApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toko Yayang',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1A6B6B)),
        useMaterial3: true,
        fontFamily: 'Serif',
      ),
      home: const SignInScreen(),
    );
  }
}