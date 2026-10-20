import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flower_studio/core/services/app_update_service.dart';
import 'package:flower_studio/features/account/presentation/screens/delete_account_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const Color oliveGreen = Color(0xFF667A33);
  static const Color dangerRed = Color(0xFFE53935);

  bool _notificationsEnabled = true;
  String _appVersion = 'Loading...';
  bool _isCheckingUpdate = false;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreference();
    _loadAppVersion();
  }

  Future<void> _loadNotificationPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
      });
    }
  }

  Future<void> _toggleNotifications(bool val) async {
    setState(() => _notificationsEnabled = val);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('notifications_enabled', val);
      if (val) {
        await FirebaseMessaging.instance.subscribeToTopic('customer_broadcast');
      } else {
        await FirebaseMessaging.instance.unsubscribeFromTopic('customer_broadcast');
      }
    } catch (e) {
      debugPrint('[SettingsScreen] Error updating notification topic: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          val ? 'Notifications enabled' : 'Notifications muted',
          style: GoogleFonts.inter(),
        ),
        duration: const Duration(seconds: 1),
        backgroundColor: oliveGreen,
      ),
    );
  }

  Future<void> _loadAppVersion() async {
    final info = await AppUpdateService.getPackageInfo();
    if (info != null && mounted) {
      setState(() {
        _appVersion = 'v${info.version} (Build ${info.buildNumber})';
      });
    }
  }

  Future<void> _handleManualUpdateCheck() async {
    setState(() => _isCheckingUpdate = true);
    await AppUpdateService.checkForAppUpdate(context: context, isManual: true);
    if (mounted) {
      setState(() => _isCheckingUpdate = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: Text(
          'Settings',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0.5,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // General Preferences
            Text(
              'Preferences',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      'Push Notifications',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    subtitle: Text(
                      'Receive order tracking, dispatch, and delivery updates',
                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                    ),
                    value: _notificationsEnabled,
                    activeThumbColor: oliveGreen,
                    onChanged: _toggleNotifications,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Account Security & Danger Zone
            Text(
              'Account & Security',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFFCDD2)),
              ),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const DeleteAccountScreen()),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: dangerRed.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.delete_forever_rounded, color: dangerRed, size: 22),
                  ),
                  title: Text(
                    'Delete Account',
                    style: GoogleFonts.inter(
                      fontSize: 14.5,
                      fontWeight: FontWeight.bold,
                      color: dangerRed,
                    ),
                  ),
                  subtitle: Text(
                    'Permanently delete your profile, data, and order history',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: dangerRed, size: 22),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // App Information
            Text(
              'About App',
              style: GoogleFonts.inter(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(Icons.phone_android_rounded, color: oliveGreen, size: 22),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Flower Studio App',
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                _appVersion,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isCheckingUpdate ? null : _handleManualUpdateCheck,
                      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(14)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        child: Row(
                          children: [
                            Icon(
                              Icons.sync_rounded,
                              color: _isCheckingUpdate ? Colors.grey : oliveGreen,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                _isCheckingUpdate ? 'Checking for updates...' : 'Check for Updates',
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: _isCheckingUpdate ? Colors.grey : const Color(0xFF1E1E1E),
                                ),
                              ),
                            ),
                            if (_isCheckingUpdate)
                              const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(oliveGreen),
                                ),
                              )
                            else
                              const Icon(Icons.chevron_right, color: Colors.black38, size: 20),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 32),
            Center(
              child: Text(
                '© 2026 Flower Studio by Pushpraj',
                style: GoogleFonts.inter(fontSize: 11.5, color: Colors.grey.shade500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
