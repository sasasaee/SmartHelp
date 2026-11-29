import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config/app_theme.dart';
import '../../models/emergency_contact_model.dart';
import '../../models/sos_event_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/sos_provider.dart';
import '../../services/sos_service.dart';
import '../../widgets/custom_button.dart';

/// -------------------------------------------------------
/// Emergency SOS Screen — End-to-End Implementation (Figma UI)
/// - Confirmation dialog & double-trigger guard
/// - Real GPS detection + Google Maps URL
/// - Emergency contacts management & primary contact selection
/// - Native phone dialer launch (never claims call completed)
/// - Simulated SMS notification pipeline (Banglalink placeholder)
/// - SOS event status tracking (Cancel / Mark Completed)
/// -------------------------------------------------------

class EmergencySosScreen extends StatefulWidget {
  const EmergencySosScreen({super.key});

  @override
  State<EmergencySosScreen> createState() => _EmergencySosScreenState();
}

class _EmergencySosScreenState extends State<EmergencySosScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(begin: 0.95, end: 1.08).animate(
      CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = context.read<AuthProvider>().user;
      if (user != null) {
        context.read<SosProvider>().loadContacts(user.id);
      }
    });
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAndActivateSos() async {
    final sosProvider = context.read<SosProvider>();
    if (sosProvider.isActivating || sosProvider.hasActiveSos) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('An SOS alert is already active or being processed.'),
        ),
      );
      return;
    }

    final auth = context.read<AuthProvider>();
    final user = auth.user;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in before activating SOS.'),
          backgroundColor: AppTheme.coral,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            const Icon(Icons.warning_amber_rounded,
                color: AppTheme.coral, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Activate Emergency SOS?',
                style: AppTheme.display(size: 18, weight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: Text(
          'This will:\n'
          '• Detect your current GPS location\n'
          '• Open the phone dialer for your primary contact\n'
          '• Run simulated SMS alerts for your emergency contacts\n\n'
          'Note: Real SMS delivery is currently simulated until Banglalink API integration is activated.',
          style: AppTheme.body(size: 14, color: AppTheme.ink, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.coral,
              foregroundColor: Colors.white,
              minimumSize: const Size(140, 46),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Confirm SOS',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    await sosProvider.activateSos(
      userId: user.id,
      seniorName: user.fullName.isNotEmpty ? user.fullName : 'Senior Citizen',
    );
  }

  Future<void> _showAddContactDialog() async {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final relCtrl = TextEditingController(text: 'Family');
    bool isPrimary = context.read<SosProvider>().contacts.isEmpty;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            'Add Emergency Contact',
            style: AppTheme.display(size: 18, weight: FontWeight.w700),
          ),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Contact Name',
                      hintText: 'e.g. Dr. Rahman / Daughter',
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Enter a name' : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Phone Number',
                      hintText: 'e.g. +88017XXXXXXXX',
                    ),
                    validator: (v) {
                      if (v == null || !EmergencyContactModel.isValidPhone(v)) {
                        return 'Enter a valid phone (6-15 digits)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: relCtrl,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Relationship',
                      hintText: 'e.g. Son, Daughter, Neighbor',
                    ),
                  ),
                  const SizedBox(height: 8),
                  CheckboxListTile(
                    value: isPrimary,
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppTheme.teal,
                    title: Text(
                      'Set as Primary Contact',
                      style: AppTheme.body(size: 13, weight: FontWeight.w600),
                    ),
                    onChanged: (val) =>
                        setDialogState(() => isPrimary = val ?? false),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.teal,
                foregroundColor: Colors.white,
                minimumSize: const Size(110, 44),
              ),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final ok = await context.read<SosProvider>().addContact(
            userId: user.id,
            name: nameCtrl.text,
            phone: phoneCtrl.text,
            relationship: relCtrl.text,
            isPrimary: isPrimary,
          );
      if (!ok && mounted) {
        final err = context.read<SosProvider>().error;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(err ?? 'Failed to save emergency contact.'),
            backgroundColor: AppTheme.coral,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final sos = context.watch<SosProvider>();
    final auth = context.watch<AuthProvider>();
    final user = auth.user;
    final event = sos.activeEvent;

    return Scaffold(
      backgroundColor: AppTheme.paper,
      body: SafeArea(
        child: Column(
          children: [
            // ── Header ──
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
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
                      'Emergency SOS',
                      style: AppTheme.display(size: 19, weight: FontWeight.w800),
                    ),
                  ),
                  _StatusChip(
                    status: sos.isActivating
                        ? SosEventStatus.activating
                        : (event?.status ?? SosEventStatus.idle),
                  ),
                ],
              ),
            ),

            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Hero / Trigger or Active Card ──
                    if (event == null ||
                        event.status == SosEventStatus.cancelled ||
                        event.status == SosEventStatus.completed)
                      _buildIdleSosHero(sos)
                    else
                      _buildActiveSosBanner(sos, event),

                    const SizedBox(height: 18),

                    // ── Simulated SMS / Real Capabilities Notice ──
                    _buildCapabilitiesDisclaimer(sos),

                    // ── Location Detection Status ──
                    if (sos.locationResult != null) ...[
                      const SizedBox(height: 18),
                      _buildLocationCard(sos, sos.locationResult!),
                    ],

                    // ── Calling Status ──
                    if (sos.dialerResult != null) ...[
                      const SizedBox(height: 14),
                      _buildDialerStatusCard(sos, sos.dialerResult!),
                    ],

                    // ── Notification Attempts (Per-Contact) ──
                    if (event != null) ...[
                      const SizedBox(height: 20),
                      _buildNotificationAttemptsSection(
                        sos,
                        event,
                        user?.fullName ?? 'Senior Citizen',
                      ),
                    ],

                    const SizedBox(height: 22),

                    // ── Emergency Contacts Section ──
                    _buildContactsSection(sos, user?.id),

                    const SizedBox(height: 22),

                    // ── Emergency Plan Steps ──
                    _StepsList(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIdleSosHero(SosProvider sos) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Text(
            'NEED IMMEDIATE HELP?',
            style: AppTheme.eyebrowStyle(color: AppTheme.coral),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Tap below to activate\nyour emergency plan',
            style: AppTheme.display(
                size: 22, weight: FontWeight.w800, height: 1.2),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          AnimatedBuilder(
            animation: _pulseAnim,
            builder: (_, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  Transform.scale(
                    scale: _pulseAnim.value * 1.18,
                    child: Container(
                      width: 165,
                      height: 165,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.coral.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Transform.scale(
                    scale: _pulseAnim.value * 1.08,
                    child: Container(
                      width: 165,
                      height: 165,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.coral.withValues(alpha: 0.14),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: sos.isActivating ? null : _confirmAndActivateSos,
                    child: Container(
                      width: 165,
                      height: 165,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: const RadialGradient(
                          colors: [Color(0xFFF07070), Color(0xFFD64D4D)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.coral.withValues(alpha: 0.45),
                            blurRadius: 28,
                            spreadRadius: 4,
                          ),
                        ],
                      ),
                      child: sos.isActivating
                          ? const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 3,
                              ),
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.sos_rounded,
                                    color: Colors.white, size: 56),
                                const SizedBox(height: 4),
                                Text(
                                  'TAP FOR HELP',
                                  style: AppTheme.body(
                                    size: 12,
                                    weight: FontWeight.w800,
                                    color: Colors.white.withValues(alpha: 0.92),
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (sos.activeEvent != null &&
              (sos.activeEvent!.status == SosEventStatus.cancelled ||
                  sos.activeEvent!.status == SosEventStatus.completed)) ...[
            const SizedBox(height: 18),
            Text(
              'Previous SOS was marked ${sos.activeEvent!.status.name}.',
              style: AppTheme.body(size: 12, color: AppTheme.muted),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActiveSosBanner(SosProvider sos, SosEventModel event) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFD64D4D), Color(0xFFF06464)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppTheme.coralButtonShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.shield_rounded,
                    color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SOS PLAN ACTIVE',
                      style: AppTheme.eyebrowStyle(
                          color: Colors.white.withValues(alpha: 0.85)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Emergency workflow running',
                      style: AppTheme.display(
                        size: 18,
                        weight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            event.persistedToSupabase
                ? 'SOS event recorded in Supabase at ${_formatTime(event.createdAt)}.'
                : 'SOS event active locally (${_formatTime(event.createdAt)}). Supabase `sos_events` table is not provisioned yet.',
            style: AppTheme.body(
              size: 12,
              color: Colors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => sos.cancelSos(),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.5)),
                    ),
                    child: Center(
                      child: Text(
                        'Cancel SOS',
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => sos.completeSos(),
                  child: Container(
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'I\'m Safe (Done)',
                        style: AppTheme.body(
                          size: 13,
                          weight: FontWeight.w700,
                          color: AppTheme.coralDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCapabilitiesDisclaimer(SosProvider sos) {
    final isSim = sos.notificationService.isSimulated;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.pendingBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.pendingText.withValues(alpha: 0.28)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline_rounded,
              color: AppTheme.pendingText, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isSim
                  ? 'SMS Mode: ${sos.notificationService.providerName}. '
                      'SMS alerts are simulated locally and NOT actually delivered until Banglalink API integration is enabled. '
                      'Phone calls open your device dialer for you to confirm.'
                  : 'Provider: ${sos.notificationService.providerName}.',
              style: AppTheme.body(
                size: 12,
                color: AppTheme.pendingText,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationCard(SosProvider sos, LocationResult loc) {
    final ok = loc.status == LocationDetectionStatus.available;
    final needsSettings =
        loc.status == LocationDetectionStatus.permissionPermanentlyDenied ||
            loc.status == LocationDetectionStatus.serviceDisabled;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: ok ? AppTheme.mint : AppTheme.pendingBg,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  ok ? Icons.my_location_rounded : Icons.location_off_rounded,
                  color: ok ? AppTheme.teal : AppTheme.pendingText,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Location Status',
                      style: AppTheme.display(size: 15, weight: FontWeight.w700),
                    ),
                    Text(
                      loc.message,
                      style: AppTheme.body(size: 12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (ok && loc.mapsUrl != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.mintSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'GPS: ${loc.latitude!.toStringAsFixed(5)}, ${loc.longitude!.toStringAsFixed(5)}',
                      style: AppTheme.body(
                        size: 12,
                        weight: FontWeight.w600,
                        color: AppTheme.tealDark,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => launchUrl(
                      Uri.parse(loc.mapsUrl!),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(
                      'Open Maps →',
                      style: AppTheme.body(
                        size: 12,
                        weight: FontWeight.w700,
                        color: AppTheme.teal,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (needsSettings) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  if (loc.status == LocationDetectionStatus.serviceDisabled) {
                    sos.openDeviceLocationSettings();
                  } else {
                    sos.openAppPermissionSettings();
                  }
                },
                child: const Text('Open Settings'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDialerStatusCard(SosProvider sos, DialerResult dialer) {
    final opened = dialer.status == DialerStatus.dialerOpened;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.line),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: opened ? AppTheme.mint : AppTheme.cancelledBg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(
              opened ? Icons.phone_forwarded_rounded : Icons.phone_disabled_rounded,
              color: opened ? AppTheme.teal : AppTheme.coral,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Primary Contact Call',
                  style: AppTheme.display(size: 15, weight: FontWeight.w700),
                ),
                Text(
                  dialer.message,
                  style: AppTheme.body(size: 12, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          if (sos.primaryContact != null)
            IconButton(
              icon: const Icon(Icons.phone_rounded, color: AppTheme.teal),
              tooltip: 'Open Dialer',
              onPressed: () => sos.callPrimaryContact(),
            ),
        ],
      ),
    );
  }

  Widget _buildNotificationAttemptsSection(
    SosProvider sos,
    SosEventModel event,
    String seniorName,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Notification Status',
          style: AppTheme.display(size: 16, weight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        if (event.notificationAttempts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppTheme.line),
            ),
            child: Text(
              'No emergency contacts were available to notify. Add a contact below.',
              style: AppTheme.body(size: 13, color: AppTheme.muted),
            ),
          )
        else
          ...event.notificationAttempts.map((attempt) {
            final isSim = attempt.status == NotificationDeliveryStatus.simulated;
            final isSent = attempt.status == NotificationDeliveryStatus.sent;
            final isFailed = attempt.status == NotificationDeliveryStatus.failed;

            Color badgeBg;
            Color badgeFg;
            String badgeLabel;
            if (isSent) {
              badgeBg = AppTheme.completedBg;
              badgeFg = AppTheme.completedText;
              badgeLabel = 'REAL SMS SENT';
            } else if (isSim) {
              badgeBg = AppTheme.pendingBg;
              badgeFg = AppTheme.pendingText;
              badgeLabel = 'SIMULATED SMS';
            } else if (isFailed) {
              badgeBg = AppTheme.cancelledBg;
              badgeFg = AppTheme.coral;
              badgeLabel = 'FAILED';
            } else {
              badgeBg = AppTheme.segmentedBg;
              badgeFg = AppTheme.muted;
              badgeLabel = 'PENDING';
            }

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.line),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${attempt.recipientName} (${attempt.recipientPhone})',
                          style: AppTheme.body(
                            size: 14,
                            weight: FontWeight.w700,
                            color: AppTheme.ink,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: badgeBg,
                          borderRadius: BorderRadius.circular(100),
                        ),
                        child: Text(
                          badgeLabel,
                          style: AppTheme.body(
                            size: 10,
                            weight: FontWeight.w800,
                            color: badgeFg,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (attempt.detailMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      attempt.detailMessage!,
                      style: AppTheme.body(size: 12, color: AppTheme.muted),
                    ),
                  ],
                  if (isFailed) ...[
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        onPressed: () => sos.retryNotification(
                          contactId: attempt.contactId,
                          seniorName: seniorName,
                        ),
                        icon: const Icon(Icons.refresh_rounded,
                            size: 16, color: AppTheme.teal),
                        label: const Text('Retry'),
                      ),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildContactsSection(SosProvider sos, String? userId) {
    final contacts = sos.contacts;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Emergency Contacts',
                style: AppTheme.display(size: 16, weight: FontWeight.w700),
              ),
            ),
            if (userId != null)
              GestureDetector(
                onTap: _showAddContactDialog,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppTheme.mint,
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    '+ Add Contact',
                    style: AppTheme.body(
                      size: 12,
                      weight: FontWeight.w700,
                      color: AppTheme.teal,
                    ),
                  ),
                ),
              ),
          ],
        ),
        if (sos.contactsNotice != null) ...[
          const SizedBox(height: 6),
          Text(
            sos.contactsNotice!,
            style: AppTheme.body(size: 11, color: AppTheme.muted),
          ),
        ],
        const SizedBox(height: 10),
        if (sos.isLoadingContacts)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(color: AppTheme.teal),
            ),
          )
        else if (contacts.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppTheme.line),
            ),
            child: Column(
              children: [
                const Icon(Icons.contact_phone_outlined,
                    color: AppTheme.muted, size: 32),
                const SizedBox(height: 8),
                Text(
                  'No emergency contacts added yet',
                  style: AppTheme.body(
                      size: 14, weight: FontWeight.w600, color: AppTheme.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  'Add a trusted family member, doctor, or neighbor so SOS can dial and alert them.',
                  textAlign: TextAlign.center,
                  style: AppTheme.body(size: 12, color: AppTheme.muted),
                ),
                if (userId != null) ...[
                  const SizedBox(height: 12),
                  CustomButton(
                    text: 'Add Primary Contact',
                    onPressed: _showAddContactDialog,
                    height: 44,
                  ),
                ],
              ],
            ),
          )
        else
          ...contacts.map((c) {
            final isPrimary = sos.primaryContact?.id == c.id;
            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isPrimary ? AppTheme.teal : AppTheme.line,
                  width: isPrimary ? 1.5 : 1,
                ),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isPrimary ? AppTheme.mint : AppTheme.segmentedBg,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.person_rounded,
                      color: isPrimary ? AppTheme.teal : AppTheme.muted,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                c.name,
                                style: AppTheme.display(
                                    size: 14, weight: FontWeight.w700),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isPrimary) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: AppTheme.mint,
                                  borderRadius: BorderRadius.circular(100),
                                ),
                                child: Text(
                                  'PRIMARY',
                                  style: AppTheme.body(
                                    size: 9,
                                    weight: FontWeight.w800,
                                    color: AppTheme.teal,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          '${c.relationship} · ${c.phone}',
                          style: AppTheme.body(size: 12, color: AppTheme.muted),
                        ),
                      ],
                    ),
                  ),
                  if (isPrimary)
                    IconButton(
                      icon: const Icon(Icons.phone_rounded,
                          color: AppTheme.teal, size: 20),
                      tooltip: 'Call Primary Contact',
                      onPressed: () => sos.callPrimaryContact(),
                    ),
                  if (!isPrimary && userId != null)
                    IconButton(
                      icon: const Icon(Icons.star_outline_rounded,
                          color: AppTheme.muted, size: 20),
                      tooltip: 'Make Primary',
                      onPressed: () => sos.setPrimaryContact(userId, c.id),
                    ),
                  if (userId != null)
                    IconButton(
                      icon: const Icon(Icons.delete_outline_rounded,
                          color: AppTheme.coral, size: 20),
                      tooltip: 'Remove',
                      onPressed: () => sos.deleteContact(userId, c.id),
                    ),
                ],
              ),
            );
          }),
      ],
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _StatusChip extends StatelessWidget {
  final SosEventStatus status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    switch (status) {
      case SosEventStatus.activating:
        bg = AppTheme.pendingBg;
        fg = AppTheme.pendingText;
        label = 'ACTIVATING';
        break;
      case SosEventStatus.active:
        bg = AppTheme.cancelledBg;
        fg = AppTheme.coral;
        label = 'ACTIVE';
        break;
      case SosEventStatus.completed:
        bg = AppTheme.completedBg;
        fg = AppTheme.completedText;
        label = 'COMPLETED';
        break;
      case SosEventStatus.cancelled:
        bg = AppTheme.segmentedBg;
        fg = AppTheme.muted;
        label = 'CANCELLED';
        break;
      case SosEventStatus.idle:
        bg = AppTheme.mint;
        fg = AppTheme.teal;
        label = 'READY';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        label,
        style: AppTheme.body(size: 11, weight: FontWeight.w800, color: fg),
      ),
    );
  }
}

class _StepsList extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final steps = [
      _Step(
        icon: Icons.phone_rounded,
        title: 'Call emergency services (911)',
        body: 'In life-threatening situations, dial 911 directly.',
      ),
      _Step(
        icon: Icons.notifications_active_rounded,
        title: 'Alert your contacts',
        body: 'Confirm your call via the native dialer and review alert status.',
      ),
      _Step(
        icon: Icons.location_on_rounded,
        title: 'Share your Google Maps link',
        body: 'Use the captured GPS link above to share your exact location.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Your emergency plan',
            style: AppTheme.display(size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 12),
        ...steps.map((s) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.line),
                boxShadow: AppTheme.cardShadow,
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppTheme.coral.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(s.icon, color: AppTheme.coral, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.title,
                            style: AppTheme.body(
                                size: 13,
                                weight: FontWeight.w700,
                                color: AppTheme.ink)),
                        const SizedBox(height: 2),
                        Text(s.body,
                            style: AppTheme.body(
                                size: 12,
                                color: AppTheme.muted,
                                height: 1.3)),
                      ],
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}

class _Step {
  final IconData icon;
  final String title;
  final String body;
  const _Step({required this.icon, required this.title, required this.body});
}
