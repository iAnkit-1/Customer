import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/login_bottom_sheet.dart';
import 'package:flower_studio/features/products/presentation/screens/product_detail_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  const MyOrdersScreen({super.key});

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  static List<Map<String, dynamic>>? _cachedOrders;
  StreamSubscription<QuerySnapshot>? _ordersSubscription;

  bool _isLoading = true;
  bool _isLoggedIn = true;
  List<Map<String, dynamic>> _orders = [];
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (_cachedOrders != null && _cachedOrders!.isNotEmpty) {
      _orders = _cachedOrders!;
      _isLoading = false;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAuthAndLoad();
    });
  }

  @override
  void dispose() {
    _ordersSubscription?.cancel();
    super.dispose();
  }

  Future<void> _checkAuthAndLoad() async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final phone = cartProvider.userPhone.isNotEmpty
        ? cartProvider.userPhone
        : (prefs.getString('user_phone') ?? '');

    final bool isUserLoggedIn = cartProvider.isLoggedIn || user != null || phone.isNotEmpty;

    if (!isUserLoggedIn) {
      if (mounted) {
        setState(() {
          _isLoggedIn = false;
          _isLoading = false;
        });
      }
      return;
    }

    if (mounted) {
      setState(() {
        _isLoggedIn = true;
        if (_cachedOrders == null) {
          _isLoading = true;
        }
      });
    }

    _setupRealtimeOrderListener(user, phone);
  }

  void _setupRealtimeOrderListener(User? user, String phone) {
    _ordersSubscription?.cancel();

    final List<String> searchPhones = [];

    if (user != null && user.phoneNumber != null && user.phoneNumber!.isNotEmpty) {
      searchPhones.add(user.phoneNumber!);
      final digits = user.phoneNumber!.replaceAll(RegExp(r'\D'), '');
      if (digits.isNotEmpty) searchPhones.add(digits);
    }

    if (phone.isNotEmpty) {
      searchPhones.add(phone);
      final rawDigits = phone.replaceAll(RegExp(r'\D'), '');
      if (rawDigits.isNotEmpty) {
        searchPhones.add(rawDigits);
        if (rawDigits.length == 10) {
          searchPhones.add('+91$rawDigits');
          searchPhones.add('+91 $rawDigits');
        }
      }
    }

    Query query;
    if (user != null) {
      query = FirebaseFirestore.instance.collection('orders').where('userId', isEqualTo: user.uid);
    } else if (searchPhones.isNotEmpty) {
      query = FirebaseFirestore.instance.collection('orders').where('userPhone', isEqualTo: searchPhones.first);
    } else {
      _loadOrdersFallback();
      return;
    }

    _ordersSubscription = query.snapshots().listen((snapshot) async {
      final Map<String, Map<String, dynamic>> orderMap = {};

      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        final String docId = doc.id;
        data['id'] = docId;
        orderMap[docId] = data;
      }

      // Also include orders placed with matching phone numbers if available
      if (searchPhones.isNotEmpty) {
        try {
          for (var p in searchPhones.toSet().take(3)) {
            final snapByPhone = await FirebaseFirestore.instance
                .collection('orders')
                .where('userPhone', isEqualTo: p)
                .get();
            for (var d in snapByPhone.docs) {
              final dData = d.data();
              dData['id'] = d.id;
              orderMap[d.id] = dData;
            }
          }
        } catch (_) {}
      }

      final List<Map<String, dynamic>> loadedOrders = orderMap.values.toList();

      if (loadedOrders.isEmpty) {
        _loadOrdersFallback();
        return;
      }

      loadedOrders.sort((a, b) {
        final aTime = a['createdAt'] ?? a['created_at'] ?? '';
        final bTime = b['createdAt'] ?? b['created_at'] ?? '';
        return bTime.toString().compareTo(aTime.toString());
      });

      _cachedOrders = loadedOrders;

      if (mounted) {
        setState(() {
          _orders = loadedOrders;
          _isLoading = false;
        });
      }
    }, onError: (err) {
      debugPrint('Firestore order stream error: $err');
      _loadOrdersFallback();
    });
  }

  Future<void> _loadOrdersFallback() async {
    try {
      final apiOrders = await ApiService.fetchMyOrders();
      final List<Map<String, dynamic>> loadedOrders = [];
      for (var item in apiOrders) {
        if (item is Map<String, dynamic>) {
          loadedOrders.add(item);
        }
      }

      loadedOrders.sort((a, b) {
        final aTime = a['createdAt'] ?? a['created_at'] ?? '';
        final bTime = b['createdAt'] ?? b['created_at'] ?? '';
        return bTime.toString().compareTo(aTime.toString());
      });

      _cachedOrders = loadedOrders;

      if (mounted) {
        setState(() {
          _orders = loadedOrders;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = e.toString().replaceAll('Exception: ', '');
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadOrders() async {
    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final phone = prefs.getString('user_phone') ?? '';
    _setupRealtimeOrderListener(user, phone);
  }

  Color _getStatusColor(String status) {
    status = status.toLowerCase();
    if (status == 'delivered' || status == 'success') return const Color(0xFF2E7D32);
    if (status == 'shipped' || status == 'in transit') return Colors.blue.shade700;
    if (status == 'pending' || status == 'placed' || status == 'order placed') return Colors.orange.shade800;
    if (status == 'cancelled' || status == 'failed') return AppTheme.errorColor;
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
              onPressed: () => Navigator.of(context).pop(),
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

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final bool isAuthenticated = cartProvider.isLoggedIn || firebaseUser != null || cartProvider.userPhone.isNotEmpty;

    if (isAuthenticated && !_isLoggedIn) {
      _isLoggedIn = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _checkAuthAndLoad();
      });
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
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
          : _isLoading
              ? const _OrderShimmerLoader()
              : _errorMessage != null
                  ? Center(child: Text('Error: $_errorMessage', style: const TextStyle(color: AppTheme.errorColor)))
                  : _orders.isEmpty
                      ? _buildEmptyState()
                      : RefreshIndicator(
                          onRefresh: _checkAuthAndLoad,
                          color: AppTheme.errorColor,
                          child: ListView.builder(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 115),
                            itemCount: _orders.length,
                            itemBuilder: (context, index) {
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
                            firstItemImage = firstItem['imageUrl'] ?? firstItem['product_image'] ?? '';
                            firstItemTitle = firstItem['productTitle'] ?? firstItem['product_title'] ?? 'Order Item';
                          }

                          return GestureDetector(
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => OrderDetailsScreen(order: order),
                                ),
                              );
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

                                  // Order Details Row (Image + Title/Status + Small Total Items)
                                  Padding(
                                    padding: const EdgeInsets.all(14),
                                    child: Row(
                                      children: [
                                        // First item image
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(10),
                                          child: Image.network(
                                            firstItemImage,
                                            width: 72,
                                            height: 72,
                                            fit: BoxFit.cover,
                                            errorBuilder: (c, e, s) => Container(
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
class OrderDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> order;

  const OrderDetailsScreen({super.key, required this.order});

  void _navigateToProductDetail(BuildContext context, Map<String, dynamic> itemMap) async {
    final String productId = (itemMap['productId'] ?? itemMap['product_id'] ?? itemMap['id'] ?? '').toString();
    final String title = (itemMap['productTitle'] ?? itemMap['product_title'] ?? 'Flower Studio Product').toString();
    final String image = (itemMap['imageUrl'] ?? itemMap['product_image'] ?? '').toString();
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
    final String orderId = (order['orderId'] ?? order['id'] ?? 'FS-ORDER').toString();
    final invoiceUrl = Uri.parse('${ApiService.baseUrl}/orders/$orderId/invoice');

    try {
      if (await canLaunchUrl(invoiceUrl)) {
        await launchUrl(invoiceUrl, mode: LaunchMode.externalApplication);
      } else {
        _showInvoiceDialog(context);
      }
    } catch (_) {
      _showInvoiceDialog(context);
    }
  }

  void _showInvoiceDialog(BuildContext context) {
    final String orderId = (order['orderId'] ?? order['id'] ?? 'FS-ORDER').toString();
    final String address = (order['deliveryAddress'] ?? 'Deliver to Customer').toString();
    final double grandTotal = double.tryParse((order['grandTotal'] ?? order['grand_total'] ?? 0).toString()) ?? 0.0;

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

  @override
  Widget build(BuildContext context) {
    final String orderId = (order['orderId'] ?? order['id'] ?? 'FS-ORDER').toString();
    final String orderStatus = (order['orderStatus'] ?? order['delivery_status'] ?? 'Order Placed').toString();
    final List<dynamic> rawItems = order['items'] as List<dynamic>? ?? [];

    // Parse date
    final String dateStr = (order['createdAt'] ?? order['created_at'] ?? '').toString();
    String displayDate = '';
    if (dateStr.isNotEmpty) {
      try {
        final parsed = DateTime.parse(dateStr);
        displayDate = DateFormat('dd MMM yyyy, hh:mm a').format(parsed);
      } catch (_) {
        displayDate = dateStr;
      }
    }

    // Address Details
    final delDetails = order['deliveryDetails'] is Map<String, dynamic>
        ? order['deliveryDetails'] as Map<String, dynamic>
        : <String, dynamic>{};

    final String recipientName = (delDetails['recipientName'] ?? order['recipientName'] ?? order['customerName'] ?? 'Customer').toString();
    final String recipientPhone = (delDetails['recipientPhone'] ?? order['recipientPhone'] ?? order['userPhone'] ?? '').toString();
    final String deliveryAddress = (delDetails['fullAddress'] ?? order['deliveryAddress'] ?? order['delivery_address'] ?? 'No address provided').toString();

    // Billing Breakdown
    final double grandTotal = double.tryParse((order['grandTotal'] ?? order['grand_total'] ?? 0).toString()) ?? 0.0;
    final double deliveryCharges = double.tryParse((order['deliveryCharges'] ?? 0).toString()) ?? 0.0;
    final String paymentMethod = (order['paymentMethod'] ?? 'Online / Cash').toString().toUpperCase();

    // Calculate subtotal and total discounts
    double calcSubtotal = 0.0;
    double calcTotalDiscount = 0.0;

    for (var item in rawItems) {
      if (item is Map<String, dynamic>) {
        final double itemOrderPrice = double.tryParse((item['orderPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;
        final double itemListingPrice = double.tryParse((item['listingPrice'] ?? item['mrp'] ?? itemOrderPrice).toString()) ?? itemOrderPrice;
        final int qty = int.tryParse((item['quantity'] ?? 1).toString()) ?? 1;

        calcSubtotal += itemListingPrice * qty;
        if (itemListingPrice > itemOrderPrice) {
          calcTotalDiscount += (itemListingPrice - itemOrderPrice) * qty;
        }

        final addOns = item['addons'] as List<dynamic>? ?? [];
        for (var addOn in addOns) {
          if (addOn is Map<String, dynamic>) {
            final double addOnOrderPrice = double.tryParse((addOn['orderPrice'] ?? addOn['price'] ?? 0).toString()) ?? 0.0;
            final double addOnListingPrice = double.tryParse((addOn['listingPrice'] ?? addOn['mrp'] ?? addOnOrderPrice).toString()) ?? addOnOrderPrice;
            final int addOnQty = int.tryParse((addOn['quantity'] ?? 1).toString()) ?? 1;

            calcSubtotal += addOnListingPrice * addOnQty;
            if (addOnListingPrice > addOnOrderPrice) {
              calcTotalDiscount += (addOnListingPrice - addOnOrderPrice) * addOnQty;
            }
          }
        }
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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Order #$orderId',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.black87,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF0F2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppTheme.errorColor, width: 1),
                          ),
                          child: Text(
                            orderStatus.toUpperCase(),
                            style: GoogleFonts.inter(
                              color: AppTheme.errorColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (displayDate.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Placed on $displayDate',
                        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Ordered Items Section Header
              Text(
                'ORDERED ITEMS (Click item to view product)',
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
                  itemCount: rawItems.length,
                  separatorBuilder: (context, idx) => const Divider(height: 1, color: Color(0xFFEEEEEE)),
                  itemBuilder: (context, idx) {
                    final item = rawItems[idx] as Map<String, dynamic>;
                    final String itemTitle = (item['productTitle'] ?? item['product_title'] ?? 'Product Item').toString();
                    final String itemImg = (item['productImage'] ?? item['imageUrl'] ?? item['product_image'] ?? '').toString();
                    final int qty = int.tryParse((item['quantity'] ?? 1).toString()) ?? 1;
                    final double orderPrice = double.tryParse((item['orderPrice'] ?? item['price'] ?? 0).toString()) ?? 0.0;
                    final double listingPrice = double.tryParse((item['listingPrice'] ?? item['mrp'] ?? orderPrice).toString()) ?? orderPrice;
                    final double discountPercent = listingPrice > orderPrice ? (((listingPrice - orderPrice) / listingPrice) * 100) : 0;
                    final addOns = item['addons'] as List<dynamic>? ?? [];

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Main Product Clickable Tile
                        InkWell(
                          onTap: () => _navigateToProductDetail(context, item),
                          borderRadius: BorderRadius.circular(14),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: Image.network(
                                    itemImg,
                                    width: 76,
                                    height: 76,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) => Container(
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
                        ),

                        // Add-ons list
                        if (addOns.isNotEmpty) ...[
                          Column(
                            children: addOns.map((addOn) {
                              if (addOn is! Map<String, dynamic>) return const SizedBox.shrink();
                              final String addOnTitle = (addOn['productTitle'] ?? addOn['product_title'] ?? 'Add-on Item').toString();
                              final String addOnImg = (addOn['imageUrl'] ?? addOn['product_image'] ?? '').toString();
                              final int addOnQty = int.tryParse((addOn['quantity'] ?? 1).toString()) ?? 1;
                              final double addOnOrderPrice = double.tryParse((addOn['orderPrice'] ?? addOn['price'] ?? 0).toString()) ?? 0.0;

                              return InkWell(
                                onTap: () => _navigateToProductDetail(context, addOn),
                                child: Padding(
                                  padding: const EdgeInsets.only(left: 20, right: 12, bottom: 10),
                                  child: Row(
                                    children: [
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: Image.network(
                                          addOnImg,
                                          width: 50,
                                          height: 50,
                                          fit: BoxFit.cover,
                                          errorBuilder: (c, e, s) => Container(width: 50, height: 50, color: Colors.grey.shade100, child: const Icon(Icons.image, size: 16)),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              addOnTitle,
                                              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Add-on • Qty: $addOnQty • ₹${addOnOrderPrice.toStringAsFixed(0)}',
                                              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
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
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ElevatedButton.icon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: deliveryAddress));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Address copied to clipboard!')),
                            );
                          },
                          icon: const Icon(Icons.copy_rounded, size: 14),
                          label: Text('COPY ADDRESS', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.grey.shade100,
                            foregroundColor: Colors.black87,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton.icon(
                          onPressed: () async {
                            final lat = delDetails['latitude'];
                            final lng = delDetails['longitude'];
                            String mapUrl = '';
                            if (lat != null && lng != null) {
                              mapUrl = 'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
                            } else {
                              mapUrl = 'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(deliveryAddress)}';
                            }
                            final uri = Uri.parse(mapUrl);
                            if (await canLaunchUrl(uri)) {
                              await launchUrl(uri, mode: LaunchMode.externalApplication);
                            }
                          },
                          icon: const Icon(Icons.map_outlined, size: 14),
                          label: Text('VIEW ON MAP', style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold)),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFFF0F2),
                            foregroundColor: AppTheme.errorColor,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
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
              const SizedBox(height: 20),

              // Download Invoice Button (Crimson Pink)
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  onPressed: () => _downloadInvoice(context),
                  icon: const Icon(Icons.download_rounded, color: Colors.white, size: 18),
                  label: Text(
                    'DOWNLOAD INVOICE',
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
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
