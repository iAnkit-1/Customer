import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/core/widgets/login_bottom_sheet.dart';
import 'package:flower_studio/core/widgets/pagination_bar.dart';
import 'package:flower_studio/features/home/presentation/screens/daily_flowers_screen.dart';
import 'package:flower_studio/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/product_detail_screen.dart';
import 'package:flower_studio/features/checkout/presentation/widgets/custom_order_details_sheet.dart';
import 'package:flower_studio/features/checkout/presentation/widgets/order_support_bottom_sheet.dart';

String _extractItemImage(Map<String, dynamic> itemMap) {
  final Map<String, dynamic> prodMap = (itemMap['product'] is Map<String, dynamic>)
      ? itemMap['product'] as Map<String, dynamic>
      : (itemMap['product'] is Map ? Map<String, dynamic>.from(itemMap['product'] as Map) : itemMap);
  final img = prodMap['productImage'] ??
      prodMap['imageUrl'] ??
      prodMap['product_image'] ??
      prodMap['image'] ??
      itemMap['productImage'] ??
      itemMap['imageUrl'] ??
      itemMap['product_image'] ??
      itemMap['image'] ??
      '';
  if (img != null && img.toString().trim().isNotEmpty) {
    return img.toString().trim();
  }
  final images = prodMap['images'] ?? itemMap['images'];
  if (images is List && images.isNotEmpty) {
    final first = images.first;
    if (first != null && first.toString().trim().isNotEmpty) {
      return first.toString().trim();
    }
  }
  return '';
}

class MyOrdersScreen extends StatefulWidget {
  final VoidCallback? onExploreRequested;
  final VoidCallback? onHomeRequested;
  const MyOrdersScreen({super.key, this.onExploreRequested, this.onHomeRequested});

  static void prependOrderToCache(Map<String, dynamic> newOrder) {
    _MyOrdersScreenState.addOrPrependOrder(newOrder);
  }

  static void updateOrderInCache(String orderId, Map<String, dynamic> updates) {
    _MyOrdersScreenState.updateCachedOrder(orderId, updates);
  }

  static void clearCache() {
    _MyOrdersScreenState.clearCachedOrders();
  }

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  static List<Map<String, dynamic>>? _cachedOrders;

  static void clearCachedOrders() {
    _cachedOrders = null;
  }

  static void addOrPrependOrder(Map<String, dynamic> newOrder) {
    final orderId = (newOrder['orderId'] ?? newOrder['id'] ?? '').toString();
    if (orderId.startsWith('CUST-')) return;
    final list = _cachedOrders != null ? List<Map<String, dynamic>>.from(_cachedOrders!) : <Map<String, dynamic>>[];
    list.removeWhere((o) => (o['orderId'] ?? o['id'] ?? '').toString() == orderId);
    list.insert(0, Map<String, dynamic>.from(newOrder));
    _cachedOrders = list;
  }

  static void updateCachedOrder(String orderId, Map<String, dynamic> updates) {
    if (_cachedOrders == null) return;
    final list = List<Map<String, dynamic>>.from(_cachedOrders!);
    for (var i = 0; i < list.length; i++) {
      final o = list[i];
      if ((o['orderId'] ?? o['id'] ?? '').toString() == orderId) {
        final updated = Map<String, dynamic>.from(o);
        updated.addAll(updates);
        list[i] = updated;
        break;
      }
    }
    _cachedOrders = list;
  }

  bool _isLoading = true;
  bool _isLoggedIn = true;
  List<Map<String, dynamic>> _orders = [];
  String? _errorMessage;

  int _selectedTab = 0; // 0 = Orders, 1 = Subscriptions
  List<Map<String, dynamic>> _subscriptions = [];
  bool _isLoadingSubscriptions = false;

  int _currentPage = 1;
  int _totalPages = 1;
  int _totalOrders = 0;
  bool _isPageChanging = false;
  final ScrollController _ordersScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (_cachedOrders != null && _cachedOrders!.isNotEmpty) {
      _cachedOrders!.removeWhere((o) => (o['orderId'] ?? o['id'] ?? '').toString().startsWith('CUST-'));
      _orders = _cachedOrders!;
      _isLoading = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndLoad(forceRefresh: false);
    });
  }

  @override
  void dispose() {
    _ordersScrollController.dispose();
    super.dispose();
  }

  Future<void> _checkAuthAndLoad({bool forceRefresh = false}) async {
    final user = FirebaseAuth.instance.currentUser;
    final bool isUserLoggedIn = user != null && user.uid.isNotEmpty;

    if (!isUserLoggedIn) {
      if (mounted) {
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
          _isLoadingSubscriptions = false;
        });
      }
      return;
    }

    // If valid in-memory cache exists and this is not a manual force pull-to-refresh,
    // display cached orders immediately without querying Firestore (STRICTLY 0 READS).
    if (_cachedOrders != null && _cachedOrders!.isNotEmpty && !forceRefresh) {
      if (mounted) {
        setState(() {
          _isLoggedIn = true;
          _orders = _cachedOrders!;
          if (_totalOrders < _cachedOrders!.length) {
            _totalOrders = _cachedOrders!.length;
          }
          _isLoading = false;
          _isLoadingSubscriptions = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoggedIn = true;
        _isLoading = true;
        _isLoadingSubscriptions = true;
      });
    }

    final futures = <Future>[
      if (_selectedTab == 1 || forceRefresh) _loadSubscriptions(userId: user.uid),
      _loadOrders(uid: user.uid, page: _currentPage),
    ];

    await Future.wait(futures);
  }

  Future<void> _loadSubscriptions({String? userId}) async {
    try {
      final subs = await ApiService.fetchMySubscriptions(userId: userId);
      if (mounted) {
        setState(() {
          _subscriptions = subs;
          _isLoadingSubscriptions = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading subscriptions in MyOrdersScreen: $e');
      if (mounted) {
        setState(() {
          _isLoadingSubscriptions = false;
        });
      }
    }
  }

  Future<void> _loadOrders({String? uid, String? userId, int page = 1}) async {
    try {
      final res = await ApiService.fetchMyOrdersPaginated(
        uid: uid ?? userId,
        page: page,
        limit: 10,
      );
      final apiOrders = res['orders'] as List<dynamic>? ?? [];
      final List<Map<String, dynamic>> loadedOrders = [];
      for (var item in apiOrders) {
        if (item is Map<String, dynamic>) {
          final id = (item['orderId'] ?? item['id'] ?? '').toString();
          final category = (item['category'] ?? '').toString().toLowerCase();
          final pm = (item['paymentMethod'] ?? item['payment_method'] ?? '').toString().toLowerCase();
          // Exclude custom orders from the customer's My Orders screen
          if (id.startsWith('CUST-') || category == 'custom' || pm.contains('custom')) {
            continue;
          }
          loadedOrders.add(item);
        }
      }

      loadedOrders.sort((a, b) {
        final aTime = a['createdAt'] ?? a['created_at'] ?? '';
        final bTime = b['createdAt'] ?? b['created_at'] ?? '';
        return bTime.toString().compareTo(aTime.toString());
      });

      if (page == 1) {
        _cachedOrders = loadedOrders;
      }

      if (mounted) {
        setState(() {
          _orders = loadedOrders;
          _currentPage = res['currentPage'] as int? ?? page;
          _totalPages = res['totalPages'] as int? ?? 1;
          _totalOrders = res['total'] as int? ?? loadedOrders.length;
          _isLoading = false;
          _isPageChanging = false;
          _errorMessage = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
          _isPageChanging = false;
        });
      }
    }
  }

  void _onPageChanged(int newPage) {
    if (newPage == _currentPage || _isPageChanging) return;
    setState(() {
      _isPageChanging = true;
    });
    if (_ordersScrollController.hasClients) {
      _ordersScrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
    final user = FirebaseAuth.instance.currentUser;
    _loadOrders(uid: user?.uid, page: newPage);
  }

  Color _getStatusColor(String status) {
    status = status.toLowerCase();
    if (status.contains('confirmed') || status.contains('placed') || status.contains('paid')) {
      return const Color(0xFF2E7D32);
    }
    if (status.contains('dispatched') || status.contains('shipped') || status.contains('in transit')) {
      return const Color(0xFF00838F);
    }
    if (status.contains('out for delivery')) {
      return const Color(0xFFE65100);
    }
    if (status.contains('out for pickup') || status.contains('pickup')) {
      return const Color(0xFF7B1FA2);
    }
    if (status.contains('cancelled') || status.contains('failed') || status.contains('rejected')) {
      return AppTheme.errorColor;
    }
    if (status == 'delivered' || status == 'success') {
      return const Color(0xFF2E7D32);
    }
    return Colors.purple;
  }

  int _calculateTotalItems(List<dynamic> items) {
    int total = 0;
    for (var item in items) {
      if (item is Map<String, dynamic>) {
        final int mainQty = (item['quantity'] as num? ?? 1).toInt();
        total += mainQty;
        final addOns = item['addons'] as List<dynamic>? ?? [];
        for (var addOn in addOns) {
          if (addOn is Map<String, dynamic>) {
            total += (addOn['quantity'] as num? ?? 1).toInt();
          }
        }
      }
    }
    return total > 0 ? total : items.length;
  }

  Widget _buildNotLoggedInState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.lock_outline,
                size: 72,
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Login to View Orders',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Please log in with your phone number to view your order history, track live deliveries, and download invoices.',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                showLoginBottomSheet(
                  context,
                  onLoginSuccess: () {
                    _checkAuthAndLoad();
                  },
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                elevation: 0.5,
              ),
              child: Text(
                'LOGIN TO VIEW ORDERS',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.shopping_bag_outlined,
                size: 72,
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Orders Placed Yet',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your order history is empty. Pick handcrafted flowers & cakes for your loved ones!',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: _handleExploreProducts,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                elevation: 0.5,
              ),
              child: Text(
                'EXPLORE PRODUCTS',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _handleExploreProducts() {
    if (widget.onExploreRequested != null) {
      widget.onExploreRequested!();
      return;
    }
    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen(initialIndex: 0)),
        (route) => false,
      );
    }
  }

  Widget _buildEmptySubscriptionsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: const BoxDecoration(
                color: Color(0xFFFFF0F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                size: 72,
                color: AppTheme.errorColor,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'No Subscriptions Yet',
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Get fresh sacred puja flowers and premium florals delivered directly to your doorstep every morning or evening!',
              style: GoogleFonts.inter(
                fontSize: 13,
                color: Colors.grey.shade600,
                height: 1.5,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 28),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const DailyFlowersScreen(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.errorColor,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
                elevation: 0.5,
              ),
              child: Text(
                'EXPLORE SUBSCRIPTIONS',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 13,
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTab = 0;
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTab == 0 ? AppTheme.errorColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.shopping_bag_outlined,
                      size: 16,
                      color: _selectedTab == 0 ? Colors.white : Colors.grey.shade700,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _orders.isNotEmpty ? 'Orders (${_orders.length})' : 'Orders',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _selectedTab == 0 ? Colors.white : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  _selectedTab = 1;
                });
                if (_subscriptions.isEmpty && !_isLoadingSubscriptions) {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null && user.uid.isNotEmpty) {
                    setState(() => _isLoadingSubscriptions = true);
                    _loadSubscriptions(userId: user.uid);
                  }
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: _selectedTab == 1 ? AppTheme.errorColor : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                ),
                alignment: Alignment.center,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.repeat_rounded,
                      size: 16,
                      color: _selectedTab == 1 ? Colors.white : Colors.grey.shade700,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _subscriptions.isNotEmpty ? 'Subscriptions (${_subscriptions.length})' : 'Subscriptions',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: _selectedTab == 1 ? Colors.white : Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubscriptionCard(Map<String, dynamic> sub) {
    final String subId = sub['subscriptionId'] ?? sub['id'] ?? 'SUB-PLAN';
    final String planTitle = sub['planTitle'] ?? sub['title'] ?? 'Daily Flower Subscription';
    final String status = (sub['status'] ?? 'ACTIVE').toString().toUpperCase();
    final String duration = sub['duration'] ?? (sub['daysCount'] != null ? '${sub['daysCount']} Days' : 'Daily');
    final String timeSlot = sub['deliveryTimeSlot'] ?? sub['timeSlot'] ?? 'Morning (6:00 AM – 8:00 AM)';
    final String startDate = sub['startDate'] ?? '';
    final String endDate = sub['endDate'] ?? '';
    final String varietyName = sub['flowerVariety'] is Map ? (sub['flowerVariety']['name'] ?? '') : (sub['flowerVariety']?.toString() ?? '');
    final double amount = double.tryParse((sub['amount'] ?? sub['salePrice'] ?? sub['price'] ?? 0).toString()) ?? 0.0;
    final String paymentStatus = (sub['paymentStatus'] ?? 'PAID').toString().toUpperCase();
    final String address = sub['deliveryAddress'] is Map
        ? [
            sub['deliveryAddress']['addressLine1'] ?? sub['deliveryAddress']['address'],
            sub['deliveryAddress']['city'],
            sub['deliveryAddress']['pincode']
          ].where((e) => e != null && e.toString().trim().isNotEmpty).join(', ')
        : (sub['deliveryAddress']?.toString() ?? '');

    final String thumbnail = sub['planThumbnail'] ?? sub['thumbnailUrl'] ?? sub['thumbnail'] ?? '';

    Color statusBgColor = const Color(0xFFE8F5E9);
    Color statusTextColor = const Color(0xFF2E7D32);
    if (status == 'EXPIRED' || status == 'CANCELLED') {
      statusBgColor = const Color(0xFFFFEBEE);
      statusTextColor = const Color(0xFFC62828);
    } else if (status == 'PENDING' || status == 'PAUSED') {
      statusBgColor = const Color(0xFFFFF8E1);
      statusTextColor = const Color(0xFFF57F17);
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEEEEEE), width: 1.0),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: Sub ID & Status Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: Color(0xFFFFF0F2),
              borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.repeat_rounded, size: 16, color: AppTheme.errorColor),
                    const SizedBox(width: 6),
                    Text(
                      subId,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppTheme.errorColor,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    status,
                    style: GoogleFonts.inter(
                      color: statusTextColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: thumbnail.isNotEmpty
                          ? AppCachedImage(
                              imageUrl: thumbnail,
                              width: 72,
                              height: 72,
                              fit: BoxFit.cover,
                              errorWidget: Container(
                                width: 72,
                                height: 72,
                                color: Colors.grey.shade100,
                                child: const Icon(Icons.local_florist, color: AppTheme.errorColor),
                              ),
                            )
                          : Container(
                              width: 72,
                              height: 72,
                              color: const Color(0xFFFFF0F2),
                              child: const Icon(Icons.local_florist, color: AppTheme.errorColor, size: 30),
                            ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            planTitle,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          if (varietyName.isNotEmpty) ...[
                            Text(
                              'Variety: $varietyName',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                          ],
                          Text(
                            'Duration: $duration • ₹${amount.toStringAsFixed(0)} ($paymentStatus)',
                            style: GoogleFonts.inter(
                              fontSize: 11.5,
                              color: AppTheme.errorColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF1F1F1)),
                const SizedBox(height: 10),
                // Time Slot & Start Date Info
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded, size: 14, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        timeSlot,
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: Colors.grey.shade700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                if (startDate.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        'Starts: $startDate${endDate.isNotEmpty ? " • Ends: $endDate" : ""}',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ],
                if (address.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.location_on_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          address,
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            color: Colors.grey.shade600,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrdersTab() {
    if (_orders.isEmpty) {
      return _buildEmptyState();
    }
    return RefreshIndicator(
      onRefresh: () => _checkAuthAndLoad(forceRefresh: true),
      color: AppTheme.errorColor,
      child: ListView.builder(
        controller: _ordersScrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 115),
        itemCount: _orders.length + 1,
        itemBuilder: (context, index) {
          if (index == _orders.length) {
            return PaginationBar(
              currentPage: _currentPage,
              totalPages: _totalPages,
              totalItems: _totalOrders,
              pageSize: 10,
              isLoading: _isPageChanging,
              onPageChanged: _onPageChanged,
            );
          }
          final order = _orders[index];
          final String orderId = order['orderId'] ?? order['id'] ?? 'FS-ORDER';
          final items = order['items'] as List<dynamic>? ?? [];
          final String orderStatus = (order['orderStatus'] ?? order['status'] ?? 'PLACED').toString();
          final int totalItems = _calculateTotalItems(items);

          // First Item Details
          String firstItemImage = '';
          String firstItemTitle = 'Order Item';
          if (items.isNotEmpty && items.first is Map<String, dynamic>) {
            final firstItem = items.first as Map<String, dynamic>;
            firstItemImage = _extractItemImage(firstItem);
            firstItemTitle = (firstItem['productTitle'] ?? firstItem['product_title'] ?? firstItem['productName'] ?? firstItem['name'] ?? 'Order Item').toString();
          }

          return GestureDetector(
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => OrderDetailsScreen(order: order),
                ),
              );
              if (mounted && _cachedOrders != null) {
                setState(() {
                  _orders = _cachedOrders!;
                });
              }
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEEEEEE), width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 3),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top: Order ID
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: const BoxDecoration(
                      color: Color(0xFFFFF0F2),
                      borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Order ID: $orderId',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: AppTheme.errorColor,
                          ),
                        ),
                        const Icon(Icons.arrow_forward_ios, size: 12, color: AppTheme.errorColor),
                      ],
                    ),
                  ),

                  // Order Details Row
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        // First item image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: AppCachedImage(
                            imageUrl: firstItemImage,
                            width: 72,
                            height: 72,
                            fit: BoxFit.cover,
                            errorWidget: Container(
                              width: 72,
                              height: 72,
                              color: Colors.grey.shade100,
                              child: const Icon(Icons.card_giftcard, color: AppTheme.errorColor),
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        // Info Column
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              // Order Status Title
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: _getStatusColor(orderStatus).withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      orderStatus.toUpperCase(),
                                      style: GoogleFonts.inter(
                                        color: _getStatusColor(orderStatus),
                                        fontWeight: FontWeight.bold,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                firstItemTitle,
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              // Total items in small font
                              Text(
                                '$totalItems ${totalItems == 1 ? "Item" : "Items"} • ₹${(double.tryParse((order['grandTotal'] ?? order['grand_total'] ?? 0).toString()) ?? 0.0).toStringAsFixed(0)}',
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubscriptionsTab() {
    if (_isLoadingSubscriptions && _subscriptions.isEmpty) {
      return const _OrderShimmerLoader();
    }
    if (_subscriptions.isEmpty) {
      return _buildEmptySubscriptionsState();
    }
    return RefreshIndicator(
      onRefresh: () => _checkAuthAndLoad(forceRefresh: true),
      color: AppTheme.errorColor,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 115),
        itemCount: _subscriptions.length,
        itemBuilder: (context, index) {
          final sub = _subscriptions[index];
          return _buildSubscriptionCard(sub);
        },
      ),
    );
  }

  void _handleBack() {
    if (widget.onHomeRequested != null) {
      widget.onHomeRequested!();
      return;
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainNavigationScreen(initialIndex: 0)),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final bool isAuthenticated = firebaseUser != null && firebaseUser.uid.isNotEmpty;

    if (isAuthenticated && !_isLoggedIn) {
      _isLoggedIn = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAuthAndLoad(forceRefresh: false);
      });
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF9F9F9),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
            onPressed: _handleBack,
          ),
        title: Text(
          'My Orders',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
      ),
      body: !_isLoggedIn
          ? _buildNotLoggedInState()
          : Column(
              children: [
                _buildTabBar(),
                Expanded(
                  child: _isLoading && _orders.isEmpty && _subscriptions.isEmpty
                      ? const _OrderShimmerLoader()
                      : _errorMessage != null && _orders.isEmpty && _subscriptions.isEmpty
                          ? Center(child: Text('Error: $_errorMessage', style: const TextStyle(color: AppTheme.errorColor)))
                          : _selectedTab == 0
                              ? _buildOrdersTab()
                              : _buildSubscriptionsTab(),
                ),
              ],
            ),
      ),
    );
  }
}

/// Dynamic Shimmer UI Animation Loader Widget
class _OrderShimmerLoader extends StatefulWidget {
  const _OrderShimmerLoader();

  @override
  State<_OrderShimmerLoader> createState() => _OrderShimmerLoaderState();
}

class _OrderShimmerLoaderState extends State<_OrderShimmerLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _animation = Tween<double>(begin: 0.3, end: 0.85).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: 4,
          itemBuilder: (context, index) {
            return Container(
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEEEEEE)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 40,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200.withValues(alpha: _animation.value),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200.withValues(alpha: _animation.value),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 90,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200.withValues(alpha: _animation.value),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: double.infinity,
                                height: 14,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200.withValues(alpha: _animation.value),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                width: 120,
                                height: 12,
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade200.withValues(alpha: _animation.value),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

/// Order Details Screen
class OrderDetailsScreen extends StatefulWidget {
  final Map<String, dynamic> order;

  const OrderDetailsScreen({super.key, required this.order});

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  late Map<String, dynamic> _currentOrder;
  late String _currentStatus;
  bool _isCancelling = false;

  @override
  void initState() {
    super.initState();
    _currentOrder = Map<String, dynamic>.from(widget.order);
    _currentStatus = (_currentOrder['orderStatus'] ?? _currentOrder['status'] ?? _currentOrder['delivery_status'] ?? 'PLACED').toString();

    final items = _currentOrder['items'];
    if (items == null || (items is List && items.isEmpty)) {
      _fetchLiveOrderDetails();
    }
  }

  void _fetchLiveOrderDetails() async {
    final orderId = (_currentOrder['orderId'] ?? _currentOrder['id'] ?? '').toString();
    if (orderId.isEmpty) return;
    try {
      final freshOrder = await ApiService.fetchOrderById(orderId);
      if (freshOrder != null && mounted) {
        setState(() {
          _currentOrder = freshOrder;
          _currentStatus = (freshOrder['orderStatus'] ?? freshOrder['status'] ?? _currentStatus).toString();
        });
        MyOrdersScreen.updateOrderInCache(orderId, freshOrder);
      }
    } catch (_) {}
  }

  bool _isCustomOrderItem(Map<String, dynamic> itemMap) {
    final String category = (itemMap['category'] ?? '').toString().toLowerCase();
    final String productId = (itemMap['productId'] ?? itemMap['product_id'] ?? itemMap['id'] ?? '').toString().toLowerCase();
    final String title = (itemMap['productTitle'] ?? itemMap['product_title'] ?? itemMap['productName'] ?? '').toString().toLowerCase();
    final String orderType = (_currentOrder['orderType'] ?? _currentOrder['type'] ?? '').toString().toLowerCase();

    return category == 'custom' ||
        productId.startsWith('custom-') ||
        title.startsWith('custom order') ||
        title.contains('custom order') ||
        orderType == 'custom';
  }

  void _navigateToProductDetail(BuildContext context, Map<String, dynamic> itemMap) async {
    if (_isCustomOrderItem(itemMap)) {
      CustomOrderDetailsSheet.show(
        context,
        itemMap: itemMap,
        order: _currentOrder,
      );
      return;
    }

    final String productId = (itemMap['productId'] ?? itemMap['product_id'] ?? itemMap['id'] ?? '').toString();
    final String title = (itemMap['productTitle'] ?? itemMap['product_title'] ?? itemMap['productName'] ?? 'Flower Studio Product').toString();
    final String image = _extractItemImage(itemMap);
    final double price = (itemMap['orderPrice'] ?? itemMap['price'] ?? 0.0 as num).toDouble();
    final double mrp = (itemMap['listingPrice'] ?? itemMap['mrp'] ?? price).toDouble();

    // Attempt to fetch matching product from DB
    Product? targetProduct;
    try {
      final dbProducts = await ApiService.fetchProductsFromDb();
      targetProduct = dbProducts.firstWhere((p) => p.id == productId, orElse: () => dbProducts.first);
    } catch (_) {}

    targetProduct ??= Product(
      id: productId.isNotEmpty ? productId : 'p1',
      hsnCode: '',
      barcode: '',
      sku: '',
      title: title,
      description: 'Handcrafted floral arrangement crafted with fresh blooms.',
      mrp: mrp > price ? mrp : price,
      salePrice: price,
      discountPercentage: mrp > price ? (((mrp - price) / mrp) * 100) : 0,
      ratings: 4.8,
      reviewsCount: 12,
      category: itemMap['category'] ?? 'Flowers',
      subCategory: '',
      availability: 'available',
      stock: 100,
      tags: [],
      addons: {},
      occasions: [],
      images: [image],
    );

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ProductDetailScreen(product: targetProduct!),
        ),
      );
    }
  }

  void _downloadInvoice(BuildContext context) async {
    final String orderId = (_currentOrder['orderId'] ?? _currentOrder['id'] ?? 'FS-ORDER').toString();
    final token = await ApiService.getAuthToken();
    final tokenQuery = (token != null && token.isNotEmpty) ? '?token=$token' : '';
    final invoiceUrl = Uri.parse('${ApiService.baseUrl}/orders/$orderId/invoice$tokenQuery');

    try {
      if (await canLaunchUrl(invoiceUrl)) {
        await launchUrl(invoiceUrl, mode: LaunchMode.externalApplication);
      } else {
        if (!context.mounted) return;
        _showInvoiceDialog(context);
      }
    } catch (_) {
      if (!context.mounted) return;
      _showInvoiceDialog(context);
    }
  }

  void _showInvoiceDialog(BuildContext context) {
    final String orderId = (_currentOrder['orderId'] ?? _currentOrder['id'] ?? 'FS-ORDER').toString();
    final String address = (_currentOrder['deliveryAddress'] ?? 'Deliver to Customer').toString();
    final double grandTotal = double.tryParse((_currentOrder['grandTotal'] ?? _currentOrder['grand_total'] ?? 0).toString()) ?? 0.0;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: AppTheme.errorColor),
            const SizedBox(width: 8),
            Text(
              'Tax Invoice',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Order ID: $orderId', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text('Address: $address', style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade700)),
            const SizedBox(height: 8),
            Text('Total Amount Paid: ₹${grandTotal.toStringAsFixed(0)}', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: AppTheme.errorColor)),
            const SizedBox(height: 12),
            Text('Invoice downloaded & saved to your device receipts!', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF2E7D32))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('CLOSE', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppTheme.errorColor)),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelOrder() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Cancel Order',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Colors.black87,
          ),
        ),
        content: Text(
          'Are you sure you want to cancel this order? This action may not be reversible once cancellation is confirmed.',
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.black87,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              'NO, KEEP ORDER',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
                fontSize: 12.5,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD90429),
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: Text(
              'YES, CANCEL',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _isCancelling = true;
    });

    final String orderId = (_currentOrder['orderId'] ?? _currentOrder['id'] ?? '').toString();

    try {
      final res = await ApiService.cancelOrder(orderId);
      final bool isSuccess = res['success'] == true;
      final updatedOrderData = res['order'] is Map<String, dynamic>
          ? res['order'] as Map<String, dynamic>
          : (res['order'] is Map ? Map<String, dynamic>.from(res['order'] as Map) : null);
      final String serverStatus = (updatedOrderData?['orderStatus'] ?? updatedOrderData?['status'] ?? 'CANCELLED').toString();

      if (isSuccess && serverStatus.toUpperCase().trim() == 'CANCELLED') {
        if (mounted) {
          setState(() {
            _currentStatus = serverStatus;
            _currentOrder['orderStatus'] = serverStatus;
            _currentOrder['status'] = serverStatus;
            _isCancelling = false;
          });

          // Update in MyOrdersScreen in-memory cache ONLY when orderStatus cancelled successfully
          MyOrdersScreen.updateOrderInCache(orderId, {
            'orderStatus': serverStatus,
            'status': serverStatus,
          });

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                res['message']?.toString() ?? 'Order #$orderId has been cancelled.',
                style: GoogleFonts.inter(fontWeight: FontWeight.w500),
              ),
              backgroundColor: const Color(0xFFD90429),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      } else {
        throw Exception(res['message']?.toString() ?? 'Could not verify order cancellation status.');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isCancelling = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to cancel order: ${e.toString().replaceAll("Exception: ", "")}',
              style: GoogleFonts.inter(),
            ),
            backgroundColor: Colors.black87,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String orderId = (_currentOrder['orderId'] ?? _currentOrder['id'] ?? 'FS-ORDER').toString();
    final String orderStatus = _currentStatus;
    final List<dynamic> rawItems = _currentOrder['items'] as List<dynamic>? ?? [];

    // Parse date strictly in Indian Standard Time (IST, UTC+5:30)
    final String dateStr = (_currentOrder['createdAt'] ?? _currentOrder['created_at'] ?? '').toString();
    String displayDate = '';
    if (dateStr.isNotEmpty) {
      try {
        DateTime parsed = DateTime.parse(dateStr);
        if (!dateStr.endsWith('Z') && !dateStr.contains('+') && !dateStr.contains('-')) {
          parsed = DateTime.utc(
            parsed.year, parsed.month, parsed.day,
            parsed.hour, parsed.minute, parsed.second,
            parsed.millisecond, parsed.microsecond,
          );
        } else {
          parsed = parsed.toUtc();
        }
        final DateTime istTime = parsed.add(const Duration(hours: 5, minutes: 30));
        displayDate = DateFormat('dd MMMM yyyy, hh:mm a').format(istTime);
      } catch (_) {
        displayDate = dateStr;
      }
    }

    Color statusColor;
    Color statusBgColor;
    final lowerStatus = orderStatus.toLowerCase();
    if (lowerStatus.contains('delivered') || lowerStatus.contains('success')) {
      statusColor = const Color(0xFF2E7D32);
      statusBgColor = const Color(0xFFE8F5E9);
    } else if (lowerStatus.contains('cancelled') || lowerStatus.contains('failed') || lowerStatus.contains('rejected')) {
      statusColor = AppTheme.errorColor;
      statusBgColor = const Color(0xFFFFF0F2);
    } else if (lowerStatus.contains('out for delivery')) {
      statusColor = const Color(0xFFE65100);
      statusBgColor = const Color(0xFFFFF3E0);
    } else if (lowerStatus.contains('dispatched') || lowerStatus.contains('shipped') || lowerStatus.contains('transit')) {
      statusColor = const Color(0xFF00838F);
      statusBgColor = const Color(0xFFE0F7FA);
    } else if (lowerStatus.contains('pickup')) {
      statusColor = const Color(0xFF7B1FA2);
      statusBgColor = const Color(0xFFF3E5F5);
    } else {
      statusColor = const Color(0xFF2E7D32);
      statusBgColor = const Color(0xFFE8F5E9);
    }

    // Address Details
    final delDetails = _currentOrder['deliveryDetails'] is Map<String, dynamic>
        ? _currentOrder['deliveryDetails'] as Map<String, dynamic>
        : <String, dynamic>{};

    final String recipientName = (delDetails['recipientName'] ?? _currentOrder['recipientName'] ?? _currentOrder['customerName'] ?? 'Customer').toString();
    final String recipientPhone = (delDetails['recipientPhone'] ?? _currentOrder['recipientPhone'] ?? _currentOrder['userPhone'] ?? '').toString();
    final String deliveryAddress = (delDetails['fullAddress'] ?? _currentOrder['deliveryAddress'] ?? _currentOrder['delivery_address'] ?? 'No address provided').toString();

    // Billing Breakdown
    final double grandTotal = double.tryParse((_currentOrder['grandTotal'] ?? _currentOrder['grand_total'] ?? 0).toString()) ?? 0.0;
    final double deliveryCharges = double.tryParse((_currentOrder['deliveryCharges'] ?? 0).toString()) ?? 0.0;
    final String? couponCode = (_currentOrder['couponCode'] ?? _currentOrder['coupon_code'] ?? _currentOrder['coupon'])?.toString();
    double couponDiscount = double.tryParse((_currentOrder['couponDiscount'] ?? _currentOrder['coupon_discount'] ?? _currentOrder['discount_amount'] ?? _currentOrder['discount'] ?? 0).toString()) ?? 0.0;
    final String paymentMethod = (_currentOrder['paymentMethod'] ?? 'Online / Cash').toString().toUpperCase();

    // Build flattened list of all ordered items including add-ons as individual main items
    final List<Map<String, dynamic>> allDisplayItems = [];

    for (var rawItem in rawItems) {
      if (rawItem is Map<String, dynamic>) {
        allDisplayItems.add({
          'isAddOn': false,
          'itemMap': rawItem,
          'productId': (rawItem['productId'] ?? rawItem['product_id'] ?? rawItem['id'] ?? '').toString(),
          'productTitle': (rawItem['productTitle'] ?? rawItem['product_title'] ?? rawItem['productName'] ?? 'Product Item').toString(),
          'imageUrl': _extractItemImage(rawItem),
          'quantity': int.tryParse((rawItem['quantity'] ?? 1).toString()) ?? 1,
          'orderPrice': double.tryParse((rawItem['orderPrice'] ?? rawItem['price'] ?? 0).toString()) ?? 0.0,
          'listingPrice': double.tryParse((rawItem['listingPrice'] ?? rawItem['mrp'] ?? rawItem['orderPrice'] ?? 0).toString()) ?? (double.tryParse((rawItem['orderPrice'] ?? rawItem['price'] ?? 0).toString()) ?? 0.0),
        });

        // Add-ons unpacked as individual main items
        final addOns = rawItem['addons'] as List<dynamic>? ?? [];
        for (var addOn in addOns) {
          if (addOn is Map) {
            final Map<String, dynamic> addOnMap = Map<String, dynamic>.from(addOn);
            final Map<String, dynamic> prodMap = (addOnMap['product'] is Map)
                ? Map<String, dynamic>.from(addOnMap['product'] as Map)
                : addOnMap;

            final String addOnId = (prodMap['id'] ?? prodMap['productId'] ?? addOnMap['productId'] ?? addOnMap['id'] ?? '').toString();
            final String addOnTitle = (prodMap['title'] ?? prodMap['productTitle'] ?? prodMap['productName'] ?? addOnMap['productTitle'] ?? 'Add-on Item').toString();
            final int addOnQty = int.tryParse((addOnMap['quantity'] ?? 1).toString()) ?? 1;
            final double addOnOrderPrice = double.tryParse((prodMap['price'] ?? prodMap['salePrice'] ?? prodMap['orderPrice'] ?? addOnMap['orderPrice'] ?? addOnMap['price'] ?? 0).toString()) ?? 0.0;
            final double addOnListingPrice = double.tryParse((prodMap['listingPrice'] ?? prodMap['mrp'] ?? addOnMap['listingPrice'] ?? addOnMap['mrp'] ?? addOnOrderPrice).toString()) ?? addOnOrderPrice;
            final String addOnImg = _extractItemImage(prodMap.isNotEmpty ? prodMap : addOnMap);

            allDisplayItems.add({
              'isAddOn': true,
              'itemMap': prodMap.isNotEmpty ? prodMap : addOnMap,
              'productId': addOnId,
              'productTitle': addOnTitle,
              'imageUrl': addOnImg,
              'quantity': addOnQty,
              'orderPrice': addOnOrderPrice,
              'listingPrice': addOnListingPrice,
              'parentTitle': (rawItem['productTitle'] ?? rawItem['productName'] ?? '').toString(),
            });
          }
        }
      }
    }

    // Calculate subtotal and total discounts
    double calcSubtotal = 0.0;
    double calcTotalDiscount = 0.0;

    for (var it in allDisplayItems) {
      final double lPrice = it['listingPrice'] as double;
      final double oPrice = it['orderPrice'] as double;
      final int q = it['quantity'] as int;

      calcSubtotal += lPrice * q;
      if (lPrice > oPrice) {
        calcTotalDiscount += (lPrice - oPrice) * q;
      }
    }

    if (couponDiscount <= 0 && couponCode != null && couponCode.isNotEmpty) {
      final double expectedTotal = calcSubtotal - calcTotalDiscount + deliveryCharges;
      if (expectedTotal > grandTotal) {
        couponDiscount = expectedTotal - grandTotal;
      }
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Order Details',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Order ID & Status Header Card
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Order #$orderId',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: statusBgColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: statusColor.withValues(alpha: 0.3), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Current Status: ${orderStatus.toUpperCase()}',
                            style: GoogleFonts.inter(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (displayDate.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Placed on $displayDate',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Cancel Order Section (Show ONLY if orderStatus is PLACED)
              if (_currentStatus.toUpperCase().trim() == 'PLACED') ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFEEEEEE)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 6,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Do not want now ?',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: const Color(0xFF424242),
                        ),
                      ),
                      InkWell(
                        onTap: _isCancelling ? null : _handleCancelOrder,
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: _isCancelling
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Color(0xFFD90429),
                                  ),
                                )
                              : Text(
                                  'Cancel Order',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFD90429),
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Ordered Items Section Header
              Text(
                'ORDERED ITEMS (${allDisplayItems.length}) (Click item to view product)',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),

              // Ordered Items Card List
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: allDisplayItems.length,
                  separatorBuilder: (context, idx) => const Divider(height: 1, color: Color(0xFFEEEEEE)),
                  itemBuilder: (context, idx) {
                    final it = allDisplayItems[idx];
                    final Map<String, dynamic> itemMap = it['itemMap'] as Map<String, dynamic>;
                    final String itemTitle = it['productTitle'] as String;
                    final String itemImg = it['imageUrl'] as String;
                    final int qty = it['quantity'] as int;
                    final double orderPrice = it['orderPrice'] as double;
                    final double listingPrice = it['listingPrice'] as double;
                    final double discountPercent = listingPrice > orderPrice ? (((listingPrice - orderPrice) / listingPrice) * 100) : 0;

                    return InkWell(
                      onTap: () => _navigateToProductDetail(context, itemMap),
                      borderRadius: BorderRadius.circular(14),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: AppCachedImage(
                                imageUrl: itemImg,
                                width: 76,
                                height: 76,
                                fit: BoxFit.cover,
                                errorWidget: Container(
                                  width: 76,
                                  height: 76,
                                  color: Colors.grey.shade100,
                                  child: const Icon(Icons.image, color: Colors.grey),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    itemTitle,
                                    style: GoogleFonts.inter(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13.5,
                                      color: Colors.black87,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      if (listingPrice > orderPrice) ...[
                                        Text(
                                          '₹${listingPrice.toStringAsFixed(0)}',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            color: Colors.grey,
                                            decoration: TextDecoration.lineThrough,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Text(
                                        '₹${orderPrice.toStringAsFixed(0)}',
                                        style: GoogleFonts.inter(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 13.5,
                                          color: Colors.black87,
                                        ),
                                      ),
                                      if (discountPercent > 0) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFFE8F5E9),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            '${discountPercent.toStringAsFixed(0)}% OFF',
                                            style: GoogleFonts.inter(
                                              color: const Color(0xFF2E7D32),
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Qty: $qty',
                                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade700),
                                      ),
                                      Text(
                                        'View Details ›',
                                        style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.errorColor),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 14),

              // Delivery Address Section
              Text(
                'DELIVERY ADDRESS',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.person_outline, size: 18, color: AppTheme.errorColor),
                        const SizedBox(width: 8),
                        Text(
                          recipientName,
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.black87),
                        ),
                      ],
                    ),
                    if (recipientPhone.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          const Icon(Icons.phone_outlined, size: 16, color: Colors.grey),
                          const SizedBox(width: 8),
                          Text(
                            recipientPhone,
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on_outlined, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            deliveryAddress,
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade700, height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Billing Details Section
              Text(
                'BILLING DETAILS',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade600,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Sub Total', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                        Text('₹${calcSubtotal.toStringAsFixed(0)}', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13)),
                      ],
                    ),
                    if (calcTotalDiscount > 0) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Total Discount', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                          Text(
                            '-₹${calcTotalDiscount.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2E7D32),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (couponDiscount > 0 || (couponCode != null && couponCode.toString().trim().isNotEmpty)) ...[
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Text('Coupon Code Applied', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                              if (couponCode != null && couponCode.toString().trim().isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE8F5E9),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(color: const Color(0xFFC8E6C9)),
                                  ),
                                  child: Text(
                                    couponCode.toString().trim(),
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF2E7D32),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          Text(
                            couponDiscount > 0 ? '-₹${couponDiscount.toStringAsFixed(0)}' : 'APPLIED',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF2E7D32),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Delivery Charges', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                        Text(
                          deliveryCharges == 0 ? 'FREE' : '₹${deliveryCharges.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: deliveryCharges == 0 ? const Color(0xFF2E7D32) : Colors.black87,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Payment Method', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                        Text(paymentMethod, style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87)),
                      ],
                    ),
                    const Divider(height: 24, color: Color(0xFFEEEEEE)),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Grand Total :',
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          '₹${grandTotal.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.errorColor),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Action buttons: Invoice (Crimson Pink) & Need Help (Green border with customer support icon)
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton.icon(
                        onPressed: () => _downloadInvoice(context),
                        icon: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                        label: Text(
                          'Invoice',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 13,
                            letterSpacing: 0.5,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.errorColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          elevation: 0.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () {
                          OrderSupportBottomSheet.show(
                            context,
                            order: _currentOrder,
                            orderId: orderId,
                            recipientName: recipientName,
                            recipientPhone: recipientPhone,
                            deliveryAddress: deliveryAddress,
                            orderStatus: _currentStatus,
                            paymentMethod: paymentMethod,
                            grandTotal: grandTotal,
                          );
                        },
                        icon: const Icon(Icons.headset_mic_outlined, size: 18, color: Color(0xFF2E7D32)),
                        label: Text(
                          'Need Help',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E7D32),
                            fontSize: 13,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
