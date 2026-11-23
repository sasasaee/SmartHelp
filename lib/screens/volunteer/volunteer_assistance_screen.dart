import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../models/help_request_model.dart';
import '../../providers/assistance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';

/// -------------------------------------------------------
/// Frontend Screen: Volunteer Assistance Screen (Available Requests)
/// -------------------------------------------------------

class VolunteerAssistanceScreen extends StatefulWidget {
  const VolunteerAssistanceScreen({super.key});

  @override
  State<VolunteerAssistanceScreen> createState() =>
      _VolunteerAssistanceScreenState();
}

class _VolunteerAssistanceScreenState extends State<VolunteerAssistanceScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRequests();
    });
  }

  void _loadRequests() {
    context.read<AssistanceProvider>().loadAvailableRequests();
  }

  Future<void> _handleAccept(HelpRequestModel req) async {
    final authProvider = context.read<AuthProvider>();
    final assistanceProvider = context.read<AssistanceProvider>();
    final user = authProvider.user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in as a volunteer.')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Accept This Request?'),
        content: Text(
          'Are you ready to assist ${req.seniorName} with ${req.category}?',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.secondaryColor,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Accept & Help',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final success = await assistanceProvider.acceptRequest(
      requestId: req.id,
      volunteerId: user.id,
      volunteerName: user.fullName.isNotEmpty ? user.fullName : 'Volunteer',
    );

    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Request accepted! Saved to Supabase and added to Active Tasks.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppTheme.secondaryColor,
          action: SnackBarAction(
            label: 'View Tasks',
            textColor: Colors.white,
            onPressed: () => context.push(AppRoutes.volunteerActiveTasks),
          ),
        ),
      );
    } else {
      // Refresh available list to reflect real database status (e.g. taken by another volunteer)
      _loadRequests();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            assistanceProvider.error ?? 'Failed to accept request in Supabase.',
            style: const TextStyle(fontSize: 16),
          ),
          backgroundColor: AppTheme.emergencyColor,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final requests = assistanceProvider.availableRequests;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Available Requests'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 26),
            tooltip: 'Refresh',
            onPressed: _loadRequests,
          ),
        ],
      ),
      body: SafeArea(
        child: assistanceProvider.isLoading && requests.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : assistanceProvider.error != null && requests.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 64,
                        color: AppTheme.emergencyColor,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Unable to Load Requests',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        assistanceProvider.error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton.icon(
                        onPressed: _loadRequests,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              )
            : requests.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withValues(alpha: 0.18),
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.done_all_rounded,
                            size: 52,
                            color: Color(0xFFC48E00),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'All Caught Up!',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'There are no pending requests right now in Supabase. Tap Refresh or check back shortly.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 16,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 28),
                      CustomButton(
                        text: 'Refresh Requests',
                        onPressed: _loadRequests,
                        icon: Icons.refresh_rounded,
                        height: 58,
                      ),
                    ],
                  ),
                ),
              )
            : RefreshIndicator(
                onRefresh: () async => _loadRequests(),
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 16,
                  ),
                  itemCount: requests.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 14),
                  itemBuilder: (context, index) {
                    final req = requests[index];
                    return _buildAvailableRequestCard(req);
                  },
                ),
              ),
      ),
    );
  }

  Widget _buildAvailableRequestCard(HelpRequestModel req) {
    Color urgencyColor;
    switch (req.urgency.toLowerCase()) {
      case 'immediate':
        urgencyColor = const Color(0xFFD32F2F);
        break;
      case 'high':
        urgencyColor = const Color(0xFFF57C00);
        break;
      case 'medium':
        urgencyColor = const Color(0xFFFFA000);
        break;
      case 'low':
      default:
        urgencyColor = const Color(0xFF4CAF50);
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFEBE7DE), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppTheme.primaryColor.withValues(
                      alpha: 0.25,
                    ),
                    radius: 20,
                    child: const Icon(
                      Icons.person_rounded,
                      color: Color(0xFF9E7100),
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        req.seniorName,
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Category: ${req.category}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: urgencyColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: urgencyColor, width: 1.2),
                ),
                child: Text(
                  req.urgency.toUpperCase(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: urgencyColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF9F5),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              req.description,
              style: const TextStyle(
                fontSize: 16,
                color: AppTheme.textPrimary,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 16),
          CustomButton(
            text: 'Accept Request',
            onPressed: () => _handleAccept(req),
            icon: Icons.check_circle_outline_rounded,
            backgroundColor: AppTheme.primaryColor,
            textColor: AppTheme.buttonTextColor,
            height: 56,
          ),
        ],
      ),
    );
  }
}
