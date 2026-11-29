// Registration screen is merged into LoginScreen (tab=0).
// This file keeps the class name for backwards router compatibility.
import 'package:flutter/material.dart';
import 'login_screen.dart';

class RegistrationScreen extends StatelessWidget {
  const RegistrationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Show the combined auth screen in Register tab
    return const LoginScreen(initialRole: 'senior');
  }
}
