import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../models/help_request_model.dart';
import '../../providers/assistance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/category_icon_widget.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state.dart';

/// -------------------------------------------------------
/// Frontend Screen: Volunteer Assistance Screen (Figma Redesign)
/// All loadAvailableRequests() and acceptRequest() logic preserved.
/// -------------------------------------------------------

class VolunteerAssistanceScreen extends StatefulWidget {
  const VolunteerAssistanceScreen({super.key});

  @override
  State<VolunteerAssistanceScreen> createState() =>
      _VolunteerAssistanceScreenState();
}

class _VolunteerAssistanceScreenState extends State<VolunteerAssistanceScreen> {
  final _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRequests();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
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
        title: Text('Accept This Request?',
            style: AppTheme.display(size: 18, weight: FontWeight.w700)),
        content: Text(
          'Are you ready to assist ${req.seniorName} with ${req.category}?',
          style: AppTheme.body(size: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Now'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.teal,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 44),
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
            'Request accepted! Added to My Active Tasks.',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.teal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          action: SnackBarAction(
            label: 'View Tasks',
            textColor: Colors.white,
            onPressed: () => context.push(AppRoutes.volunteerActiveTasks),
          ),
        ),
      );
    } else {
      _loadRequests();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            assistanceProvider.error ?? 'Failed to accept request.',
            style: const TextStyle(fontSize: 15),
          ),
          backgroundColor: AppTheme.coral,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final allRequests = assistanceProvider.availableRequests;

    final query = _searchCtrl.text.trim().toLowerCase();
    final filtered = allRequests.where((r) {
      final matchesCat = _selectedCategory == 'All' ||
          r.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesQuery = query.isEmpty ||
          r.description.toLowerCase().contains(query) ||
          r.seniorName.toLowerCase().contains(query) ||
          r.category.toLowerCase().contains(query);
      return matchesCat && matchesQuery;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => context.pop(),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Icon(Icons.arrow_back_rounded,
                          color: AppTheme.ink, size: 20),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Available Requests',
                            style: AppTheme.display(
                                size: 19, weight: FontWeight.w800)),
                        Text(
                          '${filtered.length} ${filtered.length == 1 ? 'person needs' : 'people need'} help',
                          style: AppTheme.body(size: 12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _loadRequests,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppTheme.line),
                      ),
                      child: const Icon(Icons.refresh_rounded,
                          color: AppTheme.teal, size: 20),
                    ),
                  ),
                ],
              ),
            ),

            // ── Search box ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (_) => setState(() {}),
                style: AppTheme.body(size: 14, color: AppTheme.ink),
                decoration: InputDecoration(
                  hintText: 'Search requests, categories, or names...',
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppTheme.muted, size: 20),
                  suffixIcon: _searchCtrl.text.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() {});
                          },
                          child: const Icon(Icons.close_rounded,
                              color: AppTheme.muted, size: 18),
                        )
                      : null,
                ),
              ),
            ),

            // ── Category filter chips ──
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
              child: Row(
                children:
                    ['All', 'Groceries', 'Medicine', 'Errands', 'Other'].map((c) {
                  final active = _selectedCategory == c;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _selectedCategory = c),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? AppTheme.teal : Colors.white,
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: active ? AppTheme.teal : AppTheme.line,
                          ),
                        ),
                        child: Text(
                          c,
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w600,
                            color: active ? Colors.white : AppTheme.muted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // ── Body ──
            Expanded(
              child: assistanceProvider.isLoading && allRequests.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.teal),
                    )
                  : assistanceProvider.error != null && allRequests.isEmpty
                      ? EmptyState(
                          title: 'Unable to Load Requests',
                          subtitle: assistanceProvider.error!,
                          icon: Icons.error_outline_rounded,
                          actionLabel: 'Retry',
                          onAction: _loadRequests,
                        )
                      : allRequests.isEmpty
                          ? EmptyState(
                              title: 'All Caught Up!',
                              subtitle:
                                  'There are no pending requests right now. Tap Refresh or check back shortly.',
                              icon: Icons.done_all_rounded,
                              actionLabel: 'Refresh Requests',
                              onAction: _loadRequests,
                            )
                          : filtered.isEmpty
                              ? const EmptyState(
                                  title: 'No Matching Requests',
                                  subtitle:
                                      'Try clearing your search or selecting another category.',
                                  icon: Icons.search_off_rounded,
                                )
                              : RefreshIndicator(
                                  color: AppTheme.teal,
                                  onRefresh: () async => _loadRequests(),
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 8, 20, 28),
                                    itemCount: filtered.length,
                                    separatorBuilder: (_, _) =>
                                        const SizedBox(height: 14),
                                    itemBuilder: (context, index) =>
                                        _buildAvailableRequestCard(
                                            filtered[index]),
                                  ),
                                ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvailableRequestCard(HelpRequestModel req) {
    Color urgencyBg;
    Color urgencyText;
    switch (req.urgency.toLowerCase()) {
      case 'immediate':
        urgencyBg = AppTheme.cancelledBg;
        urgencyText = AppTheme.coral;
        break;
      case 'high':
        urgencyBg = AppTheme.sandSoft;
        urgencyText = AppTheme.sandInk;
        break;
      case 'medium':
        urgencyBg = AppTheme.pendingBg;
        urgencyText = AppTheme.pendingText;
        break;
      case 'low':
      default:
        urgencyBg = AppTheme.completedBg;
        urgencyText = AppTheme.completedText;
        break;
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIconWidget(category: req.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            req.seniorName,
                            style: AppTheme.display(
                                size: 15, weight: FontWeight.w700),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 5),
                        const Icon(Icons.verified_rounded,
                            size: 14, color: AppTheme.teal),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      req.category,
                      style: AppTheme.body(size: 12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: urgencyBg,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  req.urgency,
                  style: AppTheme.body(
                    size: 11,
                    weight: FontWeight.w700,
                    color: urgencyText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.paper,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              req.description,
              style: AppTheme.body(size: 14, color: AppTheme.ink, height: 1.4),
            ),
          ),
          const SizedBox(height: 14),
          CustomButton(
            text: 'Accept Request',
            onPressed: () => _handleAccept(req),
            icon: const Icon(Icons.check_circle_outline_rounded,
                color: Colors.white, size: 18),
            height: 48,
          ),
        ],
      ),
    );
  }
}
