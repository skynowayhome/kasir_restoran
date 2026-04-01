import 'package:flutter/material.dart';
import 'screens/login_screen.dart'; 

void main() {
  runApp(const PosApp());
}

class PosApp extends StatelessWidget {
  const PosApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Restaurant POS',
      theme: ThemeData(
        primarySwatch: Colors.teal,
        useMaterial3: true,
      ),
      // Langsung buka layar login
      home: const LoginScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}