import 'package:go_router/go_router.dart';
import '../screens/welcome/welcome_screen.dart';
import '../screens/welcome/role_selection_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/registration_screen.dart';
import '../screens/dashboard/senior_dashboard_screen.dart';
import '../screens/dashboard/volunteer_dashboard_screen.dart';
import '../screens/emergency/emergency_sos_screen.dart';
import '../screens/senior/senior_assistance_screen.dart';
import '../screens/volunteer/volunteer_assistance_screen.dart';
import '../screens/volunteer/volunteer_active_tasks_screen.dart';
import '../screens/volunteer/volunteer_history_screen.dart';

/// -------------------------------------------------------
/// App Routes
/// -------------------------------------------------------

class AppRoutes {
  static const String welcome = '/';
  static const String roleSelection = '/role-selection';
  static const String login = '/login';
  static const String register = '/register';
  static const String seniorDashboard = '/senior-dashboard';
  static const String volunteerDashboard = '/volunteer-dashboard';
  static const String emergencySos = '/emergency-sos';

  // Senior Routes
  static const String seniorAssistance = '/senior-assistance';

  // Volunteer Routes
  static const String volunteerAssistance = '/volunteer-assistance';
  static const String volunteerActiveTasks = '/volunteer-active-tasks';
  static const String volunteerHistory = '/volunteer-history';

  static final GoRouter router = GoRouter(
    initialLocation: welcome,
    routes: [
      GoRoute(
        path: welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: roleSelection,
        builder: (context, state) => const RoleSelectionScreen(),
      ),
      GoRoute(
        path: login,
        builder: (context, state) {
          final role = state.uri.queryParameters['role'];
          return LoginScreen(initialRole: role);
        },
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
        path: seniorAssistance,
        builder: (context, state) => const SeniorAssistanceScreen(),
      ),
      GoRoute(
        path: volunteerAssistance,
        builder: (context, state) => const VolunteerAssistanceScreen(),
      ),
      GoRoute(
        path: volunteerActiveTasks,
        builder: (context, state) => const VolunteerActiveTasksScreen(),
      ),
      GoRoute(
        path: volunteerHistory,
        builder: (context, state) => const VolunteerHistoryScreen(),
      ),
    ],
  );
}
