import 'package:go_router/go_router.dart';
import '../screens/welcome/welcome_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/registration_screen.dart';
import '../screens/dashboard/senior_dashboard_screen.dart';
import '../screens/dashboard/volunteer_dashboard_screen.dart';
import '../screens/emergency/emergency_sos_screen.dart';
import '../screens/volunteer/volunteer_assistance_screen.dart';

/// -------------------------------------------------------
/// App Routes
/// -------------------------------------------------------

class AppRoutes {
  static const String welcome = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String seniorDashboard = '/senior-dashboard';
  static const String volunteerDashboard = '/volunteer-dashboard';
  static const String emergencySos = '/emergency-sos';
  static const String volunteerAssistance = '/volunteer-assistance';

  static final GoRouter router = GoRouter(
    initialLocation: welcome,
    routes: [
      GoRoute(
        path: welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: register,
        builder: (context, state) => const RegistrationScreen(),
      ),
      GoRoute(
        path: seniorDashboard,
        builder: (context, state) => const SeniorDashboardScreen(),
      ),
      GoRoute(
        path: volunteerDashboard,
        builder: (context, state) => const VolunteerDashboardScreen(),
      ),
      GoRoute(
        path: emergencySos,
        builder: (context, state) => const EmergencySosScreen(),
      ),
      GoRoute(
        path: volunteerAssistance,
        builder: (context, state) => const VolunteerAssistanceScreen(),
      ),
    ],
  );
}
