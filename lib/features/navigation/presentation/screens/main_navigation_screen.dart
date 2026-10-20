import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/services/app_update_service.dart';
import 'package:flower_studio/features/home/presentation/screens/home_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/product_list_screen.dart';
import 'package:flower_studio/features/reminders/presentation/screens/reminder_screen.dart';
import 'package:flower_studio/features/checkout/presentation/screens/my_orders_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/account_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  final int initialIndex;
  const MainNavigationScreen({super.key, this.initialIndex = 0});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  late int _currentIndex;
  bool _isBottomNavVisible = true;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _isBottomNavVisible = true;

    // Check for app updates silently on app startup
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        AppUpdateService.checkForAppUpdate(context: context);
      }
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
      _isBottomNavVisible = true;
    });
  }

  bool _onScrollNotification(UserScrollNotification notification) {
    if (notification.metrics.axis == Axis.vertical) {
      if (notification.direction == ScrollDirection.reverse) {
        // Only hide if scrolled far down
        if (_isBottomNavVisible && notification.metrics.pixels > 150) {
          setState(() {
            _isBottomNavVisible = false;
          });
        }
      } else if (notification.direction == ScrollDirection.forward || notification.metrics.pixels < 80) {
        if (!_isBottomNavVisible) {
          setState(() {
            _isBottomNavVisible = true;
          });
        }
      }
    }
    return false;
  }

  Widget _buildNavItem({
    required int index,
    required IconData activeIcon,
    required IconData inactiveIcon,
    required String label,
  }) {
    final bool isActive = _currentIndex == index;

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onTabTapped(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? AppTheme.accentPink.withValues(alpha: 0.4) : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isActive ? activeIcon : inactiveIcon,
                color: isActive ? AppTheme.primaryColor : AppTheme.textSecondary,
                size: 22,
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
                  color: isActive ? AppTheme.primaryColor : AppTheme.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      extendBody: true,
      body: Stack(
        children: [
          NotificationListener<UserScrollNotification>(
            onNotification: _onScrollNotification,
            child: IndexedStack(
              index: _currentIndex,
              children: [
                const HomeScreen(),
                const ProductListScreen(
                  category: 'All', 
                  categoryDisplayName: 'All Gifts',
                  showBackButton: false,
                ),
                ReminderScreen(
                  onShopRequested: () => _onTabTapped(1),
                  onHomeRequested: () => _onTabTapped(0),
                ),
                MyOrdersScreen(
                  onExploreRequested: () => _onTabTapped(0),
                  onHomeRequested: () => _onTabTapped(0),
                ),
                AccountScreen(
                  onSwitchToReminders: () => _onTabTapped(2),
                ),
              ],
            ),
          ),

          // Floating Liquid Glass Navigation Bar (Matches Mockup Image)
          Positioned(
            left: 14,
            right: 14,
            bottom: bottomPadding > 0 ? bottomPadding + 6 : 14,
            child: AnimatedSlide(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeInOut,
              offset: _isBottomNavVisible ? Offset.zero : const Offset(0, 1.8),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 220),
                opacity: _isBottomNavVisible ? 1.0 : 0.0,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      height: 64,
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(32),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.9),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withValues(alpha: 0.12),
                            blurRadius: 24,
                            spreadRadius: 2,
                            offset: const Offset(0, 8),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          // 1. Home
                          _buildNavItem(
                            index: 0,
                            activeIcon: Icons.home_rounded,
                            inactiveIcon: Icons.home_outlined,
                            label: 'Home',
                          ),
                          
                          // 2. All Gifts
                          _buildNavItem(
                            index: 1,
                            activeIcon: Icons.card_giftcard_rounded,
                            inactiveIcon: Icons.card_giftcard_outlined,
                            label: 'All Gifts',
                          ),
                          
                          // 3. Reminders
                          _buildNavItem(
                            index: 2,
                            activeIcon: Icons.notifications_rounded,
                            inactiveIcon: Icons.notifications_outlined,
                            label: 'Reminders',
                          ),
                          
                          // 4. My Orders
                          _buildNavItem(
                            index: 3,
                            activeIcon: Icons.receipt_long_rounded,
                            inactiveIcon: Icons.receipt_long_outlined,
                            label: 'My Orders',
                          ),
                          
                          // 5. Account
                          _buildNavItem(
                            index: 4,
                            activeIcon: Icons.person_rounded,
                            inactiveIcon: Icons.person_outline_rounded,
                            label: 'Account',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
