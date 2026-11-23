import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../config/app_theme.dart';
import '../../models/help_request_model.dart';
import '../../models/user_model.dart';
import '../../providers/assistance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/custom_button.dart';

/// -------------------------------------------------------
/// Frontend Screen: Senior Assistance Screen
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
  bool _addressInitialized = false;

  final List<Map<String, dynamic>> _categories = [
    {'title': 'Groceries', 'icon': Icons.shopping_basket_rounded},
    {'title': 'Medicine', 'icon': Icons.medication_rounded},
    {'title': 'Errands', 'icon': Icons.local_shipping_rounded},
    {'title': 'Other', 'icon': Icons.more_horiz_rounded},
  ];

  final List<Map<String, dynamic>> _urgencyLevels = [
    {'title': 'Low', 'color': Color(0xFF4CAF50), 'label': 'Whenever free'},
    {'title': 'Medium', 'color': Color(0xFFFFA000), 'label': 'Needed today'},
    {'title': 'High', 'color': Color(0xFFF57C00), 'label': 'In 2-3 hours'},
    {'title': 'Immediate', 'color': Color(0xFFD32F2F), 'label': 'Urgent'},
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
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
        title: const Text('Contact Phone Required'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Please enter your phone number so your assigned volunteer can contact you when assisting.',
                style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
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
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: AppTheme.buttonTextColor,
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please log in first.')));
      return;
    }

    // If an existing senior user has a missing phone number in their profile,
    // prompt them to enter and save their phone number first.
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
            backgroundColor: AppTheme.emergencyColor,
          ),
        );
        return;
      }
      phone = enteredPhone.trim();
    }

    // If senior does not have a saved home address yet, save this address as their default profile address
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
      // Keep saved profile address in address controller for subsequent requests
      if (user.address != null && user.address!.isNotEmpty) {
        _addressController.text = user.address!;
      }
      _tabController.animateTo(1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Request submitted to Supabase! Volunteers can now see it.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppTheme.secondaryColor,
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
            style: const TextStyle(fontSize: 16),
          ),
          backgroundColor: AppTheme.emergencyColor,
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
        title: const Text('Mark as Completed?'),
        content: Text(
          'Confirm that ${req.volunteerName ?? 'the volunteer'} has completed "${req.category}" for you?',
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Not Yet'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF2E7D32),
              foregroundColor: Colors.white,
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
        const SnackBar(
          content: Text(
            'Task marked as completed! Thank you for confirming.',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          backgroundColor: Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.error ?? 'Failed to mark task as completed.',
            style: const TextStyle(fontSize: 16),
          ),
          backgroundColor: AppTheme.emergencyColor,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lazy sync address if profile loaded after first frame
    final user = context.watch<AuthProvider>().user;
    if (!_addressInitialized &&
        user?.address != null &&
        user!.address!.isNotEmpty) {
      _addressController.text = user.address!;
      _addressInitialized = true;
    }

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        title: const Text('Volunteer Help'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'Back',
          onPressed: () => context.pop(),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.textPrimary,
          labelStyle: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
          unselectedLabelColor: AppTheme.textSecondary,
          indicatorColor: AppTheme.primaryColor,
          indicatorWeight: 4,
          tabs: const [
            Tab(text: 'New Request'),
            Tab(text: 'My Requests'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [_buildRequestForm(), _buildRequestsStatusList()],
      ),
    );
  }

  Widget _buildRequestForm() {
    final assistanceProvider = context.watch<AssistanceProvider>();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'What do you need help with?',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Select a category below to get matched with a local volunteer.',
              style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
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
                final isSelected = _selectedCategory == cat['title'];
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategory = cat['title'] as String;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primaryColor.withValues(alpha: 0.18)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFFC48E00)
                            : const Color(0xFFDDD9D0),
                        width: isSelected ? 2.5 : 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: isSelected
                              ? AppTheme.primaryColor.withValues(alpha: 0.25)
                              : Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          cat['icon'] as IconData,
                          size: 34,
                          color: isSelected
                              ? const Color(0xFF9E7100)
                              : AppTheme.textSecondary,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cat['title'] as String,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF1E1C1A)
                                : AppTheme.textPrimary,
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
            const Text(
              'How urgent is this?',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _urgencyLevels.map((lvl) {
                final isSelected = _selectedUrgency == lvl['title'];
                final color = lvl['color'] as Color;
                return ChoiceChip(
                  label: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 4,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          lvl['title'] as String,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? Colors.white
                                : AppTheme.textPrimary,
                          ),
                        ),
                        Text(
                          lvl['label'] as String,
                          style: TextStyle(
                            fontSize: 12,
                            color: isSelected
                                ? Colors.white70
                                : AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  selected: isSelected,
                  selectedColor: color,
                  backgroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? color : const Color(0xFFDDD9D0),
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        _selectedUrgency = lvl['title'] as String;
                      });
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 24),

            // Address Field (Pre-filled from profile, editable per request)
            const Text(
              'Help Location / Address',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Pre-filled with your saved address. You can edit this for this specific request.',
              style: TextStyle(fontSize: 14, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _addressController,
              maxLines: 2,
              style: const TextStyle(fontSize: 16),
              decoration: const InputDecoration(
                hintText: 'e.g. 124 Elm Street, Apt 3B',
                prefixIcon: Icon(
                  Icons.location_on_outlined,
                  color: Color(0xFFC48E00),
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

            const SizedBox(height: 24),

            // Short Description
            const Text(
              'Short Description',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: _descController,
              maxLines: 3,
              style: const TextStyle(fontSize: 17),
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

            const SizedBox(height: 32),

            // Submit Button
            CustomButton(
              text: 'Submit Request',
              onPressed: _handleSubmit,
              isLoading: assistanceProvider.isLoading,
              icon: Icons.send_rounded,
              backgroundColor: AppTheme.primaryColor,
              textColor: AppTheme.buttonTextColor,
              height: 64,
            ),

            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildRequestsStatusList() {
    final assistanceProvider = context.watch<AssistanceProvider>();
    final requests = assistanceProvider.seniorRequests;

    if (assistanceProvider.isLoading && requests.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (assistanceProvider.error != null && requests.isEmpty) {
      return Center(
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
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
      );
    }

    if (requests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.inbox_rounded, size: 68, color: Colors.grey[400]),
              const SizedBox(height: 16),
              const Text(
                'No Requests Submitted Yet',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Switch to "New Request" tab to request help with groceries, medicine, or errands.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () => _tabController.animateTo(0),
                icon: const Icon(Icons.add),
                label: const Text('Create New Request'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _loadRequests(),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        itemCount: requests.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final req = requests[index];
          return _buildStatusCard(req);
        },
      ),
    );
  }

  Widget _buildStatusCard(HelpRequestModel req) {
    Color statusColor;
    IconData statusIcon;
    String statusText;

    switch (req.status.toLowerCase()) {
      case 'accepted':
        statusColor = const Color(0xFF0288D1);
        statusIcon = Icons.handshake_rounded;
        statusText = 'Accepted by ${req.volunteerName ?? 'Volunteer'}';
        break;
      case 'completed':
        statusColor = const Color(0xFF2E7D32);
        statusIcon = Icons.check_circle_rounded;
        statusText = 'Completed';
        break;
      case 'cancelled':
        statusColor = const Color(0xFF757575);
        statusIcon = Icons.cancel_rounded;
        statusText = 'Cancelled';
        break;
      case 'pending':
      default:
        statusColor = const Color(0xFFF57C00);
        statusIcon = Icons.hourglass_top_rounded;
        statusText = 'Pending Volunteer';
        break;
    }

    final isCancellable =
        req.status.toLowerCase() != 'completed' &&
        req.status.toLowerCase() != 'cancelled';
    final isAccepted = req.status.toLowerCase() == 'accepted';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEBE7DE), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      _getCategoryIcon(req.category),
                      size: 22,
                      color: const Color(0xFF9E7100),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    req.category,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor, width: 1.2),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, size: 16, color: statusColor),
                    const SizedBox(width: 6),
                    Text(
                      req.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: statusColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            req.description,
            style: const TextStyle(
              fontSize: 16,
              color: AppTheme.textPrimary,
              height: 1.3,
            ),
          ),
          if (req.address != null && req.address!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_rounded,
                  size: 16,
                  color: Color(0xFFC48E00),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    req.address!,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFAF9F5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.bolt_rounded,
                      size: 18,
                      color: Color(0xFFF57C00),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Urgency: ${req.urgency}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ],
            ),
          ),

          // Volunteer Profile Details Card (Visible only when accepted)
          if (isAccepted && req.volunteerId != null) ...[
            const SizedBox(height: 14),
            _AssignedVolunteerTile(
              volunteerId: req.volunteerId!,
              fallbackName: req.volunteerName ?? 'Assigned Volunteer',
            ),
          ],

          // Senior Mark as Completed Button (Visible when accepted)
          if (isAccepted) ...[
            const SizedBox(height: 14),
            CustomButton(
              text: 'Mark as Completed',
              onPressed: () => _handleMarkCompleted(req),
              icon: Icons.check_circle_rounded,
              backgroundColor: const Color(0xFF2E7D32),
              textColor: Colors.white,
              height: 54,
            ),
          ],

          // Senior Cancel Request Option (Allowed for pending and accepted requests)
          if (isCancellable) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  final user = context.read<AuthProvider>().user;
                  if (user == null) return;
                  final confirm = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: const Text('Cancel Request'),
                      content: Text(
                        req.status.toLowerCase() == 'accepted'
                            ? 'This request was accepted by ${req.volunteerName ?? 'a volunteer'}. Are you sure you want to cancel it?'
                            : 'Are you sure you want to cancel this request in Supabase?',
                        style: const TextStyle(fontSize: 16),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx, false),
                          child: const Text('Keep Request'),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.emergencyColor,
                            foregroundColor: Colors.white,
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
                          content: Text(
                            err ?? 'Failed to cancel request in Supabase',
                          ),
                          backgroundColor: AppTheme.emergencyColor,
                        ),
                      );
                    } else if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Request cancelled successfully.'),
                          backgroundColor: AppTheme.textSecondary,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(
                  Icons.close_rounded,
                  size: 18,
                  color: Colors.red,
                ),
                label: const Text(
                  'Cancel Request',
                  style: TextStyle(
                    color: Colors.red,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'groceries':
        return Icons.shopping_basket_rounded;
      case 'medicine':
        return Icons.medication_rounded;
      case 'errands':
        return Icons.local_shipping_rounded;
      default:
        return Icons.more_horiz_rounded;
    }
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
        color: const Color(0xFFF0F8FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFB0D4F1), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(
                Icons.verified_user_rounded,
                size: 20,
                color: Color(0xFF0288D1),
              ),
              SizedBox(width: 8),
              Text(
                'Assigned Volunteer Contact',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0288D1),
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
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else ...[
            Text(
              name,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            if (phone != null && phone.isNotEmpty)
              Row(
                children: [
                  const Icon(
                    Icons.phone_rounded,
                    size: 16,
                    color: Color(0xFF0288D1),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    phone,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0288D1),
                    ),
                  ),
                ],
              ),
            if (email != null && email.isNotEmpty) ...[
              const SizedBox(height: 2),
              Row(
                children: [
                  const Icon(
                    Icons.email_outlined,
                    size: 16,
                    color: AppTheme.textSecondary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    email,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.textSecondary,
                    ),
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
