import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/help_request_model.dart';
import '../../providers/assistance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/category_icon_widget.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';

/// -------------------------------------------------------
/// Frontend Screen: Volunteer Active Tasks Screen (Figma Redesign)
/// Preserves _loadActiveTasks(), senior contact details, and
/// completion instruction banner.
/// -------------------------------------------------------

class VolunteerActiveTasksScreen extends StatefulWidget {
  const VolunteerActiveTasksScreen({super.key});

  @override
  State<VolunteerActiveTasksScreen> createState() =>
      _VolunteerActiveTasksScreenState();
}

class _VolunteerActiveTasksScreenState
    extends State<VolunteerActiveTasksScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadActiveTasks();
    });
  }

  void _loadActiveTasks() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      context.read<AssistanceProvider>().loadActiveTasks(user.id);
      context.read<AssistanceProvider>().loadHistory(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final activeTasks = assistanceProvider.activeTasks;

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
                        Text('My Active Tasks',
                            style: AppTheme.display(
                                size: 19, weight: FontWeight.w800)),
                        Text(
                          '${activeTasks.length} in progress',
                          style: AppTheme.body(size: 12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  GestureDetector(
                    onTap: _loadActiveTasks,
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

            // ── Body ──
            Expanded(
              child: assistanceProvider.isLoading && activeTasks.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.teal),
                    )
                  : assistanceProvider.error != null && activeTasks.isEmpty
                      ? EmptyState(
                          title: 'Unable to Load Active Tasks',
                          subtitle: assistanceProvider.error!,
                          icon: Icons.error_outline_rounded,
                          actionLabel: 'Retry',
                          onAction: _loadActiveTasks,
                        )
                      : activeTasks.isEmpty
                          ? const EmptyState(
                              title: 'No Active Tasks',
                              subtitle:
                                  'When you accept requests from senior citizens, they will appear here.',
                              icon: Icons.task_alt_rounded,
                            )
                          : RefreshIndicator(
                              color: AppTheme.teal,
                              onRefresh: () async => _loadActiveTasks(),
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 28),
                                itemCount: activeTasks.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 14),
                                itemBuilder: (context, index) =>
                                    _buildActiveTaskCard(activeTasks[index]),
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveTaskCard(HelpRequestModel task) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.teal.withValues(alpha: 0.35)),
        boxShadow: AppTheme.cardShadow,
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row
          Row(
            children: [
              CategoryIconWidget(category: task.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${task.category} · ${task.urgency}',
                      style: AppTheme.display(size: 15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    const StatusBadge(status: 'in_progress'),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Senior contact panel
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.mintSoft,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.mintGlow),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppTheme.mint,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.elderly_rounded,
                          color: AppTheme.teal, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            task.seniorName,
                            style: AppTheme.display(
                                size: 15, weight: FontWeight.w700),
                          ),
                          if (task.seniorPhone != null &&
                              task.seniorPhone!.isNotEmpty)
                            Text(
                              task.seniorPhone!,
                              style: AppTheme.body(
                                size: 13,
                                weight: FontWeight.w600,
                                color: AppTheme.tealDark,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (task.address != null && task.address!.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_rounded,
                          size: 16, color: AppTheme.teal),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          task.address!,
                          style: AppTheme.body(
                            size: 13,
                            weight: FontWeight.w500,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Description
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.paper,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              task.description,
              style: AppTheme.body(size: 14, color: AppTheme.ink, height: 1.4),
            ),
          ),

          const SizedBox(height: 14),

          // Completion instruction banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppTheme.lavenderSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.lavenderInk,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'After completing, ask the senior to mark it as completed.',
                    style: AppTheme.body(
                      size: 13,
                      weight: FontWeight.w600,
                      color: AppTheme.lavenderInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
