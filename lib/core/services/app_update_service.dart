import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// Service managing official Google Play In-App Updates and update prompts
class AppUpdateService {
  static const String playStoreUrl =
      'https://play.google.com/store/apps/details?id=com.flowerstudiobypushpraj.app';
  static const String playStoreMarketUri =
      'market://details?id=com.flowerstudiobypushpraj.app';

  static bool _isChecking = false;
  static bool _updateFlowTriggered = false;

  /// Retrieves current installed package info (version & build number)
  static Future<PackageInfo?> getPackageInfo() async {
    try {
      return await PackageInfo.fromPlatform();
    } catch (e) {
      debugPrint('[AppUpdateService] Error fetching package info: $e');
      return null;
    }
  }

  /// Checks for available updates and triggers native Google Play In-App Update flow.
  /// [context]: Optional BuildContext to display SnackBars/banners upon completion.
  /// [isManual]: True if user manually pressed "Check for Updates" in Settings.
  /// [forceImmediate]: True to force immediate full-screen modal update instead of flexible.
  static Future<void> checkForAppUpdate({
    BuildContext? context,
    bool isManual = false,
    bool forceImmediate = false,
  }) async {
    if (kIsWeb || !Platform.isAndroid) {
      if (isManual && context != null && context.mounted) {
        _showSnackBar(
          context,
          'Updates are managed automatically by your store/browser.',
          isError: false,
        );
      }
      return;
    }

    if (_isChecking) return;
    _isChecking = true;

    try {
      debugPrint('[AppUpdateService] Checking for updates on Google Play...');
      final AppUpdateInfo updateInfo = await InAppUpdate.checkForUpdate();

      debugPrint(
        '[AppUpdateService] Availability: ${updateInfo.updateAvailability}, '
        'ImmediateAllowed: ${updateInfo.immediateUpdateAllowed}, '
        'FlexibleAllowed: ${updateInfo.flexibleUpdateAllowed}, '
        'AvailableVersionCode: ${updateInfo.availableVersionCode}',
      );

      // Case 1: An update is currently being downloaded or waiting to be completed
      if (updateInfo.updateAvailability ==
          UpdateAvailability.developerTriggeredUpdateInProgress) {
        debugPrint(
          '[AppUpdateService] In-app update already in progress, completing flexible update...',
        );
        await InAppUpdate.completeFlexibleUpdate();
        _isChecking = false;
        return;
      }

      // Case 2: New update is available
      if (updateInfo.updateAvailability == UpdateAvailability.updateAvailable) {
        _updateFlowTriggered = true;

        if (forceImmediate && updateInfo.immediateUpdateAllowed) {
          debugPrint('[AppUpdateService] Starting Immediate In-App Update flow...');
          await InAppUpdate.performImmediateUpdate();
        } else if (updateInfo.flexibleUpdateAllowed) {
          debugPrint('[AppUpdateService] Starting Flexible In-App Update flow...');
          final AppUpdateResult result = await InAppUpdate.startFlexibleUpdate();

          if (result == AppUpdateResult.success) {
            debugPrint('[AppUpdateService] Flexible update downloaded successfully!');
            if (context != null && context.mounted) {
              _showUpdateDownloadedSnackBar(context);
            } else {
              // Automatically complete and restart if no context
              await InAppUpdate.completeFlexibleUpdate();
            }
          }
        } else if (updateInfo.immediateUpdateAllowed) {
          debugPrint('[AppUpdateService] Fallback to Immediate Update flow...');
          await InAppUpdate.performImmediateUpdate();
        } else {
          // Both flags false but update available -> Open Play Store
          if (context != null && context.mounted) {
            showUpdateAvailableBottomSheet(
              context,
              versionName: 'New Update',
              isForced: forceImmediate,
            );
          }
        }
      } else {
        debugPrint('[AppUpdateService] App is up to date.');
        if (isManual && context != null && context.mounted) {
          _showSnackBar(
            context,
            'You are on the latest version of Flower Studio! 🌸',
            isError: false,
          );
        }
      }
    } catch (e) {
      debugPrint('[AppUpdateService] In-App Update check notice/error: $e');
      // In-App update throws exception when app is sideloaded/debug or Play Store service is unavailable
      if (isManual && context != null && context.mounted) {
        _showSnackBar(
          context,
          'Unable to check Play Store at this moment. You can check manually.',
          actionLabel: 'Open Store',
          onAction: () => openPlayStore(),
        );
      }
    } finally {
      _isChecking = false;
    }
  }

  /// Opens the Flower Studio Play Store page
  static Future<void> openPlayStore() async {
    try {
      final marketUri = Uri.parse(playStoreMarketUri);
      if (await canLaunchUrl(marketUri)) {
        await launchUrl(marketUri, mode: LaunchMode.externalApplication);
        return;
      }
    } catch (_) {}

    try {
      final webUri = Uri.parse(playStoreUrl);
      await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('[AppUpdateService] Could not open store link: $e');
    }
  }

  /// Shows the stylish snackbar informing the user the update was downloaded and is ready to install
  static void _showUpdateDownloadedSnackBar(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Update downloaded! Restart to apply.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: const Color(0xFF1B5E20),
        duration: const Duration(days: 1), // Keep visible until clicked
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        action: SnackBarAction(
          label: 'RESTART',
          textColor: const Color(0xFFFFF59D),
          onPressed: () async {
            try {
              await InAppUpdate.completeFlexibleUpdate();
            } catch (e) {
              debugPrint('[AppUpdateService] Error completing update: $e');
            }
          },
        ),
      ),
    );
  }

  /// General notification helper
  static void _showSnackBar(
    BuildContext context,
    String message, {
    bool isError = false,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w500),
        ),
        backgroundColor: isError ? Colors.red.shade800 : const Color(0xFFC00A2C),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: Colors.white,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  /// Branded Flower Studio Bottom Sheet to notify about major updates
  static void showUpdateAvailableBottomSheet(
    BuildContext context, {
    String? versionName,
    List<String>? releaseNotes,
    bool isForced = false,
  }) {
    showModalBottomSheet(
      context: context,
      isDismissible: !isForced,
      enableDrag: !isForced,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return PopScope(
          canPop: !isForced,
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: MediaQuery.of(ctx).padding.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top drag handle if dismissible
                if (!isForced)
                  Container(
                    width: 44,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),

                // Floral Icon / Graphic
                Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC00A2C).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.system_update_rounded,
                      color: Color(0xFFC00A2C),
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(height: 18),

                // Title
                Text(
                  'Fresh Update Available! 🌸',
                  style: GoogleFonts.cinzel(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF1E1E1E),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),

                // Subtitle
                Text(
                  versionName != null
                      ? 'Version $versionName brings performance improvements and beautiful new floral arrangements.'
                      : 'A new version of Flower Studio is available with new features and enhancements.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    height: 1.45,
                  ),
                  textAlign: TextAlign.center,
                ),

                if (releaseNotes != null && releaseNotes.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF9F9FB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: releaseNotes
                          .map(
                            (note) => Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('✨ ', style: TextStyle(fontSize: 12)),
                                  Expanded(
                                    child: Text(
                                      note,
                                      style: GoogleFonts.inter(
                                        fontSize: 12.5,
                                        color: Colors.grey.shade800,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )
                          .toList(),
                    ),
                  ),
                ],

                const SizedBox(height: 24),

                // Update Now Button
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      if (!isForced) Navigator.of(ctx).pop();
                      // Try in-app update first or direct store intent
                      try {
                        final updateInfo = await InAppUpdate.checkForUpdate();
                        if (updateInfo.flexibleUpdateAllowed) {
                          await InAppUpdate.startFlexibleUpdate();
                          return;
                        } else if (updateInfo.immediateUpdateAllowed) {
                          await InAppUpdate.performImmediateUpdate();
                          return;
                        }
                      } catch (_) {}
                      await openPlayStore();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFC00A2C),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.download_rounded, size: 20),
                        const SizedBox(width: 8),
                        Text(
                          'Update Now',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Later Button (only if not forced)
                if (!isForced) ...[
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(
                        'Maybe Later',
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
