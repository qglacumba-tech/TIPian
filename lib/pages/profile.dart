import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:tipian/main.dart';
import 'package:tipian/core/app_colors.dart';

import '../features/auth/domain/auth_service.dart'; // adjust to your path
import '../features/auth/presentation/login_page.dart'; // adjust to your path

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // ---------------------------------------------------------------------------
  // Dependencies
  // ---------------------------------------------------------------------------

  /// AuthService is instantiated here for simplicity. In a larger app with
  /// a DI framework (get_it, riverpod, provider) you would inject this.
  final AuthService _authService = FirebaseAuthService();

  // ---------------------------------------------------------------------------
  // State
  // ---------------------------------------------------------------------------

  String? _userName;
  bool _isLoading = true;
  bool _isSigningOut = false;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  void initState() {
    super.initState();
    _loadUserName();
  }

  // ---------------------------------------------------------------------------
  // Data loading
  // ---------------------------------------------------------------------------

  Future<void> _loadUserName() async {
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser == null) {
      if (!mounted) return;
      setState(() {
        _userName = 'TIPian';
        _isLoading = false;
      });
      return;
    }
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser.uid)
          .get();
      if (!mounted) return;
      setState(() {
        _userName =
            doc.data()?['username'] as String? ??
            currentUser.email?.split('@').first ??
            'TIPian';
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _userName = currentUser.email?.split('@').first ?? 'TIPian';
        _isLoading = false;
      });
    }
  }

  // ---------------------------------------------------------------------------
  // Sign-out
  // ---------------------------------------------------------------------------

  /// Shows a confirmation dialog before committing to sign-out.
  ///
  /// UI pattern rationale
  /// ─────────────────────
  /// • A confirmation step is the universal enterprise pattern (Gmail, Slack,
  ///   Discord, iOS Settings) to guard against accidental taps.
  /// • The destructive action ("Log out") is styled in red and placed on the
  ///   right, matching Material Design's AlertDialog destructive-action
  ///   convention and Apple HIG's "Destructive Action" button guidance.
  /// • The safe action ("Cancel") is on the left / top — this is intentional
  ///   (Fitts' Law: easier to cancel than to accidentally confirm).
  Future<void> _confirmAndSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true, // tap outside = cancel (safe default)
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface2(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Log out?',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontWeight: FontWeight.w700,
            fontSize: 18,
            color: AppColors.textPrimary(context),
          ),
        ),
        content: Text(
          'You will be returned to the login screen. Any unsaved changes will be lost.',
          style: TextStyle(
            fontFamily: 'Poppins',
            fontSize: 14,
            height: 1.5,
            color: AppColors.textBody(context),
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          // Cancel — safe action, visually subdued
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary(context),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text(
              'Cancel',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          // Log out — destructive action, red per Material & HIG convention
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: Colors.red.shade600,
              backgroundColor: Colors.red.withAlpha(15),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: const Text(
              'Log out',
              style: TextStyle(
                fontFamily: 'Poppins',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    await _executeSignOut();
  }

  /// Performs the actual sign-out sequence.
  ///
  /// Sequence (OWASP MASVS-AUTH-2 compliant):
  ///   1. Set loading state to block concurrent taps (idempotency guard).
  ///   2. Call [AuthService.signOut] — revokes the Firebase ID token locally
  ///      and server-side, ending the authenticated session.
  ///   3. Reset the global theme notifier so the next user starts fresh.
  ///   4. Navigate to [LoginPage] with [pushAndRemoveUntil], purging the
  ///      entire navigation stack — prevents the back button from returning
  ///      to an authenticated screen (session fixation mitigation).
  ///   5. On failure, surface a SnackBar with the error message and reset
  ///      the loading state so the user can retry.
  Future<void> _executeSignOut() async {
    if (_isSigningOut) return; // idempotency guard

    setState(() => _isSigningOut = true);

    try {
      await _authService.signOut();

      // Reset app-wide session state so the next user sees a clean slate.
      appThemeMode.value = ThemeMode.light;

      if (!mounted) return;

      // Replace the entire navigation stack with the login screen.
      // pushAndRemoveUntil with (_) => false removes every route, so
      // pressing Back from LoginPage exits the app rather than returning
      // to an authenticated screen (OWASP MSTG-AUTH-4).
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()),
        (_) => false,
      );
    } on AuthServiceException catch (e) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSigningOut = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'An unexpected error occurred. Please try again.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  bool get _isDarkMode => appThemeMode.value == ThemeMode.dark;

  void _openPage(BuildContext context, String title, String description) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => DetailPage(title: title, description: description),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Profile card ────────────────────────────────────────────────────
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.card(context),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: AppColors.shadow(context),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 35,
                backgroundColor: const Color(0xFFFFC50D),
                child: Text(
                  (_userName ?? 'TIPian').isNotEmpty
                      ? (_userName ?? 'TIPian')[0].toUpperCase()
                      : '?',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 24,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _userName ?? 'TIPian',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary(context),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'View your account details and app preferences',
                      style: TextStyle(
                        color: AppColors.textSecondary(context),
                        fontSize: 12,
                      ),
                      softWrap: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── Account section ─────────────────────────────────────────────────
        SettingsSection(
          title: 'Account',
          children: [
            SettingsTile(
              icon: Icons.person_outline,
              title: 'About Your Account',
              onTap: () => _openPage(
                context,
                'About Your Account',
                'Manage your TIPian account settings, membership details, and profile insights.',
              ),
            ),
            SettingsTile(
              icon: Icons.info_outline,
              title: 'About TIPian',
              onTap: () => _openPage(
                context,
                'About TIPian',
                'TIPian is a community-first app built to help people share tips, discussions, and local updates in a friendly space.',
              ),
            ),
          ],
        ),

        // ── Preferences section ──────────────────────────────────────────────
        SettingsSection(
          title: 'Preferences',
          children: [
            SwitchTile(
              icon: Icons.dark_mode,
              title: 'Dark Mode',
              value: _isDarkMode,
              onChanged: (val) {
                appThemeMode.value = val ? ThemeMode.dark : ThemeMode.light;
                setState(() {});
              },
            ),
          ],
        ),

        // ── General section ──────────────────────────────────────────────────
        SettingsSection(
          title: 'General',
          children: [
            SettingsTile(
              icon: Icons.help_outline,
              title: 'Help & Support',
              onTap: () => _openPage(
                context,
                'Help & Support',
                'Find answers to common questions and get help with your TIPian account.',
              ),
            ),
          ],
        ),

        // ── Session section (logout lives here) ──────────────────────────────
        //
        // Placement rationale
        // ────────────────────
        // Logout is isolated in its own section at the bottom of the settings
        // list — this is universal enterprise convention (iOS Settings, Android
        // Settings, Slack, Discord, GitHub Mobile). It is visually separated
        // from other actions so it cannot be tapped by mistake, and its red
        // color signals a destructive/session-ending action per Material Design
        // and Apple HIG colour-semantic guidelines.
        SettingsSection(
          title: 'Session',
          children: [
            _LogoutTile(
              isLoading: _isSigningOut,
              onTap: _isSigningOut ? null : _confirmAndSignOut,
            ),
          ],
        ),

        // Bottom breathing room so the logout tile isn't flush with the edge.
        const SizedBox(height: 16),
      ],
    );
  }
}

// =============================================================================
// Logout tile — kept private to this file; not reusable by design.
// =============================================================================

class _LogoutTile extends StatelessWidget {
  const _LogoutTile({required this.isLoading, required this.onTap});

  final bool isLoading;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Icon uses red to reinforce the destructive nature of the action.
            Icon(Icons.logout_rounded, color: Colors.red.shade500),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                'Log out',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.red.shade500,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (isLoading)
              // Inline spinner replaces chevron while sign-out is in-flight,
              // giving clear visual feedback without blocking the full screen.
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    Colors.red.shade400,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// =============================================================================
// Settings widgets — all theme-aware (unchanged from original)
// =============================================================================

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    required this.title,
    required this.children,
    super.key,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary(context),
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.card(context),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.shadow(context),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(children: children),
          ),
        ],
      ),
    );
  }
}

class SettingsTile extends StatelessWidget {
  const SettingsTile({
    required this.icon,
    required this.title,
    required this.onTap,
    super.key,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.iconMuted(context)),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textPrimary(context),
                ),
              ),
            ),
            Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.iconMuted(context),
            ),
          ],
        ),
      ),
    );
  }
}

class SwitchTile extends StatelessWidget {
  const SwitchTile({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          Icon(icon, color: AppColors.iconMuted(context)),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textPrimary(context),
              ),
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: const Color(0xFFFFC107),
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class DetailPage extends StatelessWidget {
  const DetailPage({required this.title, required this.description, super.key});

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.settingsBg(context),
      appBar: AppBar(
        title: Text(title),
        backgroundColor: AppColors.appBar(context),
        foregroundColor: AppColors.textPrimary(context),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary(context),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              description,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textBody(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
