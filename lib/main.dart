import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'config/app_routes.dart';
import 'config/app_theme.dart';
import 'providers/assistance_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/sos_provider.dart';
import 'services/supabase_service.dart';

/// -------------------------------------------------------
/// SmartHelp - Main Entry Point
/// -------------------------------------------------------

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  await SupabaseService.initialize();

  runApp(const SmartHelpApp());
}

class SmartHelpApp extends StatelessWidget {
  const SmartHelpApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => AssistanceProvider()),
        ChangeNotifierProvider(create: (_) => SosProvider()),
      ],
      child: MaterialApp.router(
        title: 'SmartHelp',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: AppRoutes.router,
      ),
    );
  }
}
