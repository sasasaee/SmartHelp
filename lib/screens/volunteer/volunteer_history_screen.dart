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
/// Frontend Screen: Volunteer History Screen (Figma Redesign)
/// Preserves _loadHistory() and AssistanceProvider.history.
/// -------------------------------------------------------

class VolunteerHistoryScreen extends StatefulWidget {
  const VolunteerHistoryScreen({super.key});

  @override
  State<VolunteerHistoryScreen> createState() => _VolunteerHistoryScreenState();
}

class _VolunteerHistoryScreenState extends State<VolunteerHistoryScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadHistory();
    });
  }

  void _loadHistory() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      context.read<AssistanceProvider>().loadHistory(user.id);
      context.read<AssistanceProvider>().loadActiveTasks(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final historyList = assistanceProvider.history;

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
                    child: Text(
                      'Help History',
                      style: AppTheme.display(size: 19, weight: FontWeight.w800),
                    ),
                  ),
                  GestureDetector(
                    onTap: _loadHistory,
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
              child: assistanceProvider.isLoading && historyList.isEmpty
                  ? const Center(
                      child: CircularProgressIndicator(color: AppTheme.teal),
                    )
                  : assistanceProvider.error != null && historyList.isEmpty
                      ? EmptyState(
                          title: 'Unable to Load History',
                          subtitle: assistanceProvider.error!,
                          icon: Icons.error_outline_rounded,
                          actionLabel: 'Retry',
                          onAction: _loadHistory,
                        )
                      : historyList.isEmpty
                          ? const EmptyState(
                              title: 'No Completed Requests',
                              subtitle:
                                  'Tasks marked as completed by senior citizens will appear here as part of your volunteer contribution.',
                              icon: Icons.history_rounded,
                            )
                          : RefreshIndicator(
                              color: AppTheme.teal,
                              onRefresh: () async => _loadHistory(),
                              child: ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(20, 8, 20, 28),
                                itemCount: historyList.length + 1,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 12),
                                itemBuilder: (context, index) {
                                  if (index == 0) {
                                    return _AchievementBanner(
                                        count: historyList.length);
                                  }
                                  return _buildHistoryCard(
                                      historyList[index - 1]);
                                },
                              ),
                            ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHistoryCard(HelpRequestModel item) {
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
              CategoryIconWidget(category: item.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.category,
                      style: AppTheme.display(size: 15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Assisted: ${item.seniorName}',
                      style: AppTheme.body(size: 13, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              StatusBadge(status: item.status),
            ],
          ),
          if (item.address != null && item.address!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 14, color: AppTheme.muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    item.address!,
                    style: AppTheme.body(size: 12, color: AppTheme.muted),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.paper,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              item.description,
              style: AppTheme.body(size: 13, color: AppTheme.ink, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementBanner extends StatelessWidget {
  final int count;
  const _AchievementBanner({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF172B3A), Color(0xFF204B50)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppTheme.teal.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.auto_awesome_rounded,
                color: Colors.white, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'COMMUNITY IMPACT',
                  style: AppTheme.eyebrowStyle(color: AppTheme.teal),
                ),
                const SizedBox(height: 4),
                Text(
                  'You\'ve helped $count ${count == 1 ? 'person' : 'people'}',
                  style: AppTheme.display(
                    size: 17,
                    weight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Every task completed makes your neighborhood stronger.',
                  style: AppTheme.body(
                    size: 12,
                    color: Colors.white.withValues(alpha: 0.75),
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
