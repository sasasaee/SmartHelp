import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/help_request_model.dart';
import '../../models/user_model.dart';
import '../../providers/assistance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/category_icon_widget.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/status_badge.dart';

/// -------------------------------------------------------
/// Frontend Screen: Senior Assistance Screen (Figma Redesign)
/// All Supabase submission, completion, cancellation, and
/// volunteer profile fetching logic preserved intact.
/// -------------------------------------------------------

class SeniorAssistanceScreen extends StatefulWidget {
  const SeniorAssistanceScreen({super.key});

  @override
  State<SeniorAssistanceScreen> createState() => _SeniorAssistanceScreenState();
}

class _SeniorAssistanceScreenState extends State<SeniorAssistanceScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _formKey = GlobalKey<FormState>();
  final _descController = TextEditingController();
  final _addressController = TextEditingController();

  String _selectedCategory = 'Groceries';
  String _selectedUrgency = 'Medium';
  String _statusFilter = 'All';
  bool _addressInitialized = false;

  final List<Map<String, dynamic>> _categories = [
    {
      'title': 'Groceries',
      'icon': Icons.shopping_basket_outlined,
      'bg': AppTheme.mint,
      'fg': AppTheme.teal,
    },
    {
      'title': 'Medicine',
      'icon': Icons.medical_services_outlined,
      'bg': AppTheme.blueSoft,
      'fg': AppTheme.blueInk,
    },
    {
      'title': 'Errands',
      'icon': Icons.shopping_bag_outlined,
      'bg': AppTheme.sandSoft,
      'fg': AppTheme.sandInk,
    },
    {
      'title': 'Other',
      'icon': Icons.auto_awesome_outlined,
      'bg': AppTheme.lavenderSoft,
      'fg': AppTheme.lavenderInk,
    },
  ];

  final List<Map<String, dynamic>> _urgencyLevels = [
    {'title': 'Low', 'color': AppTheme.completedText, 'label': 'Whenever free'},
    {'title': 'Medium', 'color': AppTheme.pendingText, 'label': 'Needed today'},
    {'title': 'High', 'color': AppTheme.sandInk, 'label': 'In 2-3 hours'},
    {'title': 'Immediate', 'color': AppTheme.coral, 'label': 'Urgent'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadRequests();
      _initAddressFromProfile();
    });
  }

  void _initAddressFromProfile() {
    if (_addressInitialized) return;
    final user = context.read<AuthProvider>().user;
    if (user?.address != null && user!.address!.isNotEmpty) {
      _addressController.text = user.address!;
      _addressInitialized = true;
    }
  }

  void _loadRequests() {
    final user = context.read<AuthProvider>().user;
    if (user != null) {
      context.read<AssistanceProvider>().loadSeniorRequests(user.id);
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _descController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  Future<String?> _showMissingPhoneDialog() async {
    final phoneTextController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Contact Phone Required',
          style: AppTheme.display(size: 18, weight: FontWeight.w700),
        ),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Please enter your phone number so your assigned volunteer can contact you when assisting.',
                style: AppTheme.body(size: 14, color: AppTheme.muted),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: phoneTextController,
                keyboardType: TextInputType.phone,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  hintText: 'e.g. +1 555-0199',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (val) {
                  if (val == null || val.trim().isEmpty) {
                    return 'Please enter your phone number';
                  }
                  if (val.trim().length < 7) {
                    return 'Please enter a valid phone number';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.teal,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 44),
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, phoneTextController.text.trim());
              }
            },
            child: const Text(
              'Save & Continue',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSubmit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = context.read<AuthProvider>();
    final assistanceProvider = context.read<AssistanceProvider>();
    final user = authProvider.user;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please log in first.')),
      );
      return;
    }

    String? phone = user.phone;
    if (phone == null || phone.trim().isEmpty) {
      final enteredPhone = await _showMissingPhoneDialog();
      if (enteredPhone == null || enteredPhone.trim().isEmpty) {
        return;
      }
      final updated = await authProvider.updateProfile(
        phone: enteredPhone.trim(),
      );
      if (!updated) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              authProvider.error ?? 'Failed to update phone in profile.',
            ),
            backgroundColor: AppTheme.coral,
          ),
        );
        return;
      }
      phone = enteredPhone.trim();
    }

    if (user.address == null || user.address!.trim().isEmpty) {
      await authProvider.updateProfile(address: _addressController.text.trim());
    }

    final success = await assistanceProvider.submitRequest(
      seniorId: user.id,
      seniorName: user.fullName.isNotEmpty ? user.fullName : 'Senior Citizen',
      seniorPhone: phone,
      address: _addressController.text.trim(),
      category: _selectedCategory,
      urgency: _selectedUrgency,
      description: _descController.text.trim(),
    );

    if (!mounted) return;

    if (success) {
      _descController.clear();
      if (user.address != null && user.address!.isNotEmpty) {
        _addressController.text = user.address!;
      }
      _tabController.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Request submitted! Volunteers can now see it.',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.teal,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            assistanceProvider.error ?? 'Failed to submit request.',
            style: const TextStyle(fontSize: 15),
          ),
          backgroundColor: AppTheme.coral,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  Future<void> _handleMarkCompleted(HelpRequestModel req) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Mark as Completed?',
          style: AppTheme.display(size: 18, weight: FontWeight.w700),
        ),
        content: Text(
          'Confirm that ${req.volunteerName ?? 'the volunteer'} has completed "${req.category}" for you?',
          style: AppTheme.body(size: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.completedText,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Yes, Completed',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final provider = context.read<AssistanceProvider>();
    final ok = await provider.completeRequest(req.id, user.id);

    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Task marked as completed! Thank you for confirming.',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          backgroundColor: AppTheme.completedText,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.error ?? 'Failed to mark task as completed.',
            style: const TextStyle(fontSize: 15),
          ),
          backgroundColor: AppTheme.coral,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    if (!_addressInitialized &&
        user?.address != null &&
        user!.address!.isNotEmpty) {
      _addressController.text = user.address!;
      _addressInitialized = true;
    }

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          children: [
            // ── Custom Header ──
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
                      'Volunteer Help',
                      style: AppTheme.display(size: 19, weight: FontWeight.w800),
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

            // ── Segmented Pill Tabs ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                height: 46,
                decoration: BoxDecoration(
                  color: AppTheme.segmentedBg,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    _TabPill(
                      label: 'New Request',
                      active: _tabController.index == 0,
                      onTap: () => _tabController.animateTo(0),
                    ),
                    _TabPill(
                      label: 'My Requests',
                      active: _tabController.index == 1,
                      onTap: () => _tabController.animateTo(1),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [_buildRequestForm(), _buildRequestsStatusList()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestForm() {
    final assistanceProvider = context.watch<AssistanceProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'REQUEST ASSISTANCE',
              style: AppTheme.eyebrowStyle(),
            ),
            const SizedBox(height: 4),
            Text(
              'What do you need help with?',
              style: AppTheme.display(size: 22, weight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            Text(
              'Select a category below to get matched with a local volunteer.',
              style: AppTheme.body(size: 14, color: AppTheme.muted),
            ),
            const SizedBox(height: 18),

            // Category Selection
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
              itemCount: _categories.length,
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final title = cat['title'] as String;
                final isSelected = _selectedCategory == title;
                final bg = cat['bg'] as Color;
                final fg = cat['fg'] as Color;

                return GestureDetector(
                  onTap: () => setState(() => _selectedCategory = title),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? bg : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isSelected ? fg : AppTheme.line,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected ? AppTheme.cardShadow : [],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Icon(cat['icon'] as IconData, size: 26, color: fg),
                            if (isSelected)
                              Icon(Icons.check_circle_rounded,
                                  size: 18, color: fg),
                          ],
                        ),
                        Text(
                          title,
                          style: AppTheme.display(
                            size: 15,
                            weight: FontWeight.w700,
                            color: isSelected ? fg : AppTheme.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Urgency Selection
            Text(
              'How urgent is this?',
              style: AppTheme.display(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _urgencyLevels.map((lvl) {
                final title = lvl['title'] as String;
                final isSelected = _selectedUrgency == title;
                final color = lvl['color'] as Color;
                return GestureDetector(
                  onTap: () => setState(() => _selectedUrgency = title),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? color : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? color : AppTheme.line,
                        width: isSelected ? 1.8 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: AppTheme.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: isSelected ? Colors.white : AppTheme.ink,
                          ),
                        ),
                        Text(
                          lvl['label'] as String,
                          style: AppTheme.body(
                            size: 11,
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.85)
                                : AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Address Field
            Text(
              'Help Location / Address',
              style: AppTheme.display(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              'Pre-filled with your saved address. You can edit this for this specific request.',
              style: AppTheme.body(size: 13, color: AppTheme.muted),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              style: AppTheme.body(size: 14, color: AppTheme.ink),
              decoration: const InputDecoration(
                hintText: 'e.g. 124 Elm Street, Apt 3B',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: AppTheme.teal,
                ),
                alignLabelWithHint: true,
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please enter the address for this request';
                }
                return null;
              },
            ),

            const SizedBox(height: 20),

            // Short Description
            Text(
              'Short Description',
              style: AppTheme.display(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              style: AppTheme.body(size: 14, color: AppTheme.ink),
              decoration: const InputDecoration(
                hintText:
                    'e.g. Need milk, bread, and medicine picked up from pharmacy.',
                alignLabelWithHint: true,
              ),
              validator: (val) {
                if (val == null || val.trim().isEmpty) {
                  return 'Please write a short description of what you need';
                }
                return null;
              },
            ),

            const SizedBox(height: 16),

            // Privacy info note
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.mintSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppTheme.mintGlow),
              ),
              child: Row(
                children: [
                  const Icon(Icons.verified_user_outlined,
                      color: AppTheme.teal, size: 18),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Your phone number & exact address are only shared after a volunteer accepts.',
                      style: AppTheme.body(
                          size: 12, color: AppTheme.tealDark, height: 1.35),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            CustomButton(
              text: 'Submit Request',
              onPressed: _handleSubmit,
              isLoading: assistanceProvider.isLoading,
              icon: const Icon(Icons.send_rounded,
                  color: Colors.white, size: 18),
              height: 54,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsStatusList() {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final allRequests = assistanceProvider.seniorRequests;

    final filtered = _statusFilter == 'All'
        ? allRequests
        : allRequests
            .where((r) => r.status.toLowerCase() == _statusFilter.toLowerCase())
            .toList();

    if (assistanceProvider.isLoading && allRequests.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.teal),
      );
    }

    if (assistanceProvider.error != null && allRequests.isEmpty) {
      return EmptyState(
        title: 'Unable to Load Requests',
        subtitle: assistanceProvider.error!,
        icon: Icons.error_outline_rounded,
        actionLabel: 'Retry',
        onAction: _loadRequests,
      );
    }

    if (allRequests.isEmpty) {
      return EmptyState(
        title: 'No Requests Yet',
        subtitle:
            'Switch to "New Request" to ask for help with groceries, medicine, or errands.',
        icon: Icons.inbox_outlined,
        actionLabel: 'Create New Request',
        onAction: () => _tabController.animateTo(0),
      );
    }

    return Column(
      children: [
        // Filter chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
          child: Row(
            children: ['All', 'Pending', 'Accepted', 'Completed'].map((f) {
              final active = _statusFilter == f;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: () => setState(() => _statusFilter = f),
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
                      f,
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

        Expanded(
          child: filtered.isEmpty
              ? EmptyState(
                  title: 'No $_statusFilter Requests',
                  subtitle: 'Try selecting a different filter above.',
                  icon: Icons.filter_list_off_rounded,
                )
              : RefreshIndicator(
                  color: AppTheme.teal,
                  onRefresh: () async => _loadRequests(),
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) =>
                        _buildStatusCard(filtered[index]),
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildStatusCard(HelpRequestModel req) {
    final lower = req.status.toLowerCase();
    final isCancellable = lower != 'completed' && lower != 'cancelled';
    final isAccepted = lower == 'accepted';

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
          // Header
          Row(
            children: [
              CategoryIconWidget(category: req.category),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      req.category,
                      style: AppTheme.display(size: 15, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    StatusBadge(status: req.status),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.segmentedBg,
                  borderRadius: BorderRadius.circular(100),
                ),
                child: Text(
                  req.urgency,
                  style: AppTheme.body(
                    size: 11,
                    weight: FontWeight.w700,
                    color: req.urgency.toLowerCase() == 'immediate'
                        ? AppTheme.coral
                        : AppTheme.fieldLabel,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            req.description,
            style: AppTheme.body(size: 14, color: AppTheme.ink, height: 1.4),
          ),

          if (req.address != null && req.address!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.location_on_outlined,
                    size: 15, color: AppTheme.teal),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    req.address!,
                    style: AppTheme.body(
                      size: 13,
                      color: AppTheme.muted,
                      weight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],

          // Assigned Volunteer Tile
          if (isAccepted && req.volunteerId != null) ...[
            const SizedBox(height: 14),
            _AssignedVolunteerTile(
              volunteerId: req.volunteerId!,
              fallbackName: req.volunteerName ?? 'Assigned Volunteer',
            ),
          ],

          // Mark as Completed button
          if (isAccepted) ...[
            const SizedBox(height: 14),
            CustomButton(
              text: 'Mark as Completed',
              onPressed: () => _handleMarkCompleted(req),
              icon: const Icon(Icons.check_circle_rounded,
                  color: Colors.white, size: 18),
              height: 48,
            ),
          ],

          // Cancel button
          if (isCancellable) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _confirmCancel(req),
                icon: const Icon(Icons.close_rounded,
                    size: 16, color: AppTheme.coral),
                label: Text(
                  'Cancel Request',
                  style: AppTheme.body(
                    size: 13,
                    weight: FontWeight.w700,
                    color: AppTheme.coral,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmCancel(HelpRequestModel req) async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Cancel Request',
            style: AppTheme.display(size: 18, weight: FontWeight.w700)),
        content: Text(
          req.status.toLowerCase() == 'accepted'
              ? 'This request was accepted by ${req.volunteerName ?? 'a volunteer'}. Are you sure you want to cancel it?'
              : 'Are you sure you want to cancel this request?',
          style: AppTheme.body(size: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep Request'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.coral,
              foregroundColor: Colors.white,
              minimumSize: const Size(120, 44),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Cancel Request'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final ok = await context
          .read<AssistanceProvider>()
          .cancelRequest(req.id, user.id);
      if (!ok && mounted) {
        final err = context.read<AssistanceProvider>().error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err ?? 'Failed to cancel request'),
            backgroundColor: AppTheme.coral,
          ),
        );
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Request cancelled successfully.'),
            backgroundColor: AppTheme.muted,
          ),
        );
      }
    }
  }
}

class _TabPill extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: active ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: active ? AppTheme.cardShadow : [],
          ),
          child: Center(
            child: Text(
              label,
              style: AppTheme.body(
                size: 13,
                weight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? AppTheme.ink : AppTheme.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// -------------------------------------------------------
/// Assigned Volunteer Tile: Displays volunteer contact info
/// Visible to the senior only after the volunteer has accepted.
/// -------------------------------------------------------

class _AssignedVolunteerTile extends StatefulWidget {
  final String volunteerId;
  final String fallbackName;

  const _AssignedVolunteerTile({
    required this.volunteerId,
    required this.fallbackName,
  });

  @override
  State<_AssignedVolunteerTile> createState() => _AssignedVolunteerTileState();
}

class _AssignedVolunteerTileState extends State<_AssignedVolunteerTile> {
  UserModel? _profile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    final provider = context.read<AssistanceProvider>();
    final profile = await provider.getVolunteerProfile(widget.volunteerId);
    if (mounted) {
      setState(() {
        _profile = profile;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final name = _profile?.fullName.isNotEmpty == true
        ? _profile!.fullName
        : widget.fallbackName;
    final phone = _profile?.phone;
    final email = _profile?.email;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.mintSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.mintGlow, width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.verified_user_rounded,
                size: 18,
                color: AppTheme.teal,
              ),
              const SizedBox(width: 8),
              Text(
                'Assigned Volunteer Contact',
                style: AppTheme.body(
                  size: 13,
                  weight: FontWeight.w700,
                  color: AppTheme.tealDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: SizedBox(
                height: 18,
                width: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: AppTheme.teal),
              ),
            )
          else ...[
            Text(
              name,
              style: AppTheme.display(size: 16, weight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            if (phone != null && phone.isNotEmpty)
              Row(
                children: [
                  const Icon(Icons.phone_rounded,
                      size: 15, color: AppTheme.teal),
                  const SizedBox(width: 6),
                  Text(
                    phone,
                    style: AppTheme.body(
                      size: 14,
                      weight: FontWeight.w600,
                      color: AppTheme.tealDark,
                    ),
                  ),
                ],
              ),
            if (email != null && email.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(Icons.email_outlined,
                      size: 15, color: AppTheme.muted),
                  const SizedBox(width: 6),
                  Text(
                    email,
                    style: AppTheme.body(size: 13, color: AppTheme.muted),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
