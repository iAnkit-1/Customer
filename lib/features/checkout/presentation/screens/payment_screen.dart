import 'dart:async';
import 'dart:io' show Platform;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/services/razorpay_web_helper.dart';
import 'package:flower_studio/features/checkout/presentation/screens/order_success_screen.dart';
import 'package:flower_studio/features/checkout/presentation/widgets/checkout_header.dart';
import 'package:google_fonts/google_fonts.dart';

class PaymentScreen extends StatefulWidget {
  final double grandTotal;
  final double itemsSubtotal;
  final double addonsSubtotal;
  final double deliveryTotal;
  final String recipientName;
  final String recipientPhone;
  final String deliveryAddress;
  final String giftMessage;
  final List<CartItem> cartItems;

  const PaymentScreen({
    super.key,
    required this.grandTotal,
    required this.itemsSubtotal,
    required this.addonsSubtotal,
    required this.deliveryTotal,
    required this.recipientName,
    required this.recipientPhone,
    required this.deliveryAddress,
    required this.giftMessage,
    required this.cartItems,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  // 'online' (Razorpay UPI/Cards/NetBanking) vs 'cod'
  String _selectedPaymentMethod = 'online';
  bool _isProcessing = false;
  final double _codHandlingFee = 49.0;

  // Razorpay SDK variables
  late Razorpay _razorpay;
  late String _pendingOrderId;
  late String _pendingRpOrderId;
  late bool _pendingIsSimulated;

  @override
  void initState() {
    super.initState();
    if (_isMobile()) {
      _razorpay = Razorpay();
      _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    }
  }

  @override
  void dispose() {
    if (_isMobile()) {
      _razorpay.clear();
    }
    super.dispose();
  }

  bool _isMobile() {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    debugPrint("Razorpay Real Payment Success: ${response.paymentId}");
    _verifyRazorpayPayment(
      orderId: _pendingOrderId,
      paymentId: response.paymentId ?? '',
      rpOrderId: _pendingRpOrderId,
      signature: response.signature ?? '',
      isSimulated: _pendingIsSimulated,
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    debugPrint("Razorpay Real Payment Error: ${response.message} (Code: ${response.code})");
    _showErrorSnackBar('Payment Cancelled / Failed: ${response.message}');
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    _showErrorSnackBar('External wallet selected: ${response.walletName}');
  }

  /// Triggers the official Razorpay Checkout UI (Native Mobile SDK or Web JS SDK)
  void _openOfficialRazorpayCheckout({
    required String orderId,
    required String razorpayOrderId,
    required bool isSimulated,
    required double total,
    required String keyId,
  }) {
    _pendingOrderId = orderId;
    _pendingRpOrderId = razorpayOrderId;
    _pendingIsSimulated = isSimulated;

    if (kIsWeb) {
      // Official Razorpay Web JS Checkout modal
      openRazorpayWebCheckout(
        keyId: keyId,
        amountInPaisa: (total * 100).round(),
        razorpayOrderId: razorpayOrderId,
        orderId: orderId,
        recipientName: widget.recipientName,
        recipientPhone: widget.recipientPhone,
        onSuccess: (paymentId, rpOrderId, signature) {
          _verifyRazorpayPayment(
            orderId: orderId,
            paymentId: paymentId,
            rpOrderId: rpOrderId,
            signature: signature,
            isSimulated: false,
          );
        },
        onFailure: (errorMsg) {
          _showErrorSnackBar(errorMsg);
        },
      );
      return;
    }

    // Official Razorpay Native Android/iOS Mobile SDK UI
    final options = {
      'key': keyId,
      'amount': (total * 100).round(), // amount in paisa
      'name': 'Flower Studio',
      'order_id': razorpayOrderId,
      'description': 'Luxurious Blooms Payment Receipt $orderId',
      'prefill': {
        'contact': widget.recipientPhone,
        'name': widget.recipientName,
      },
      'theme': {
        'color': '#6E0D25',
      }
    };

    try {
      _razorpay.open(options);
    } catch (e) {
      _showErrorSnackBar('Failed to open official Razorpay Checkout SDK: $e');
    }
  }

  void _processPaymentCheckout() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final double totalToPay = _selectedPaymentMethod == 'cod' ? (widget.grandTotal + _codHandlingFee) : widget.grandTotal;

      double totalDiscountVal = 0.0;
      double itemsSubtotalListingVal = 0.0;

      final itemsPayload = widget.cartItems.map((item) {
        final listingPrice = item.product.mrp > 0 ? item.product.mrp : item.product.salePrice;
        final orderPrice = item.product.salePrice;
        final itemDiscount = (listingPrice - orderPrice).clamp(0.0, double.infinity) * item.quantity;
        totalDiscountVal += itemDiscount;
        itemsSubtotalListingVal += (listingPrice * item.quantity);

        return {
          'product_id': item.product.id,
          'productId': item.product.id,
          'product_title': item.product.title,
          'productTitle': item.product.title,
          'product_image': item.product.imageUrl,
          'imageUrl': item.product.imageUrl,
          'quantity': item.quantity,
          'price': orderPrice,
          'listingPrice': listingPrice,
          'orderPrice': orderPrice,
          'itemDiscount': itemDiscount,
          'delivery_date': item.deliveryDate?.toIso8601String(),
          'delivery_slot': item.deliverySlot,
          'delivery_price': item.deliveryPrice,
          'addons': item.addOns.map((add) => {
            'product': {
              'id': add.product.id,
              'title': add.product.title,
              'price': add.product.salePrice,
            },
            'quantity': add.quantity,
          }).toList(),
        };
      }).toList();

      // Call backend order creation API
      final orderRes = await ApiService.createOrder(
        recipientName: widget.recipientName,
        recipientPhone: widget.recipientPhone,
        deliveryAddress: widget.deliveryAddress,
        giftMessage: widget.giftMessage,
        items: itemsPayload,
        itemsSubtotalListing: itemsSubtotalListingVal,
        totalDiscount: totalDiscountVal,
        addonsSubtotal: widget.addonsSubtotal,
        deliveryTotal: widget.deliveryTotal + (_selectedPaymentMethod == 'cod' ? _codHandlingFee : 0),
        grandTotal: totalToPay,
        paymentMethod: _selectedPaymentMethod == 'cod' ? 'cod' : 'online',
      );

      if (!orderRes['success']) {
        throw Exception(orderRes['message'] ?? 'Could not create order.');
      }

      final String orderId = orderRes['orderId'];

      if (_selectedPaymentMethod == 'cod') {
        // Direct Success for COD: orderStatus: PLACED, paymentStatus: PENDING
        await _saveOrderToFirestore(
          orderId: orderId,
          paymentMethod: 'Cash on Delivery (COD)',
          paymentStatus: 'PENDING',
          orderStatus: 'PLACED',
          totalToPay: totalToPay,
        );
        await ApiService.saveOrderIdLocally(orderId);
        setState(() {
          _isProcessing = false;
        });
        _navigateToSuccess(
          orderId: orderId,
          paymentMethod: 'Cash on Delivery (COD)',
          paymentStatus: 'PENDING',
          orderStatus: 'PLACED',
          grandTotal: totalToPay,
        );
      } else {
        setState(() {
          _isProcessing = false;
        });

        final razorpayOrderId = orderRes['razorpayOrderId'];
        final isSimulated = orderRes['isSimulated'] ?? false;
        final keyId = orderRes['keyId'] ?? 'rzp_test_TACOfiOWpIflBg';

        // Opens official Razorpay SDK checkout UI directly
        _openOfficialRazorpayCheckout(
          orderId: orderId,
          razorpayOrderId: razorpayOrderId,
          isSimulated: isSimulated,
          total: totalToPay,
          keyId: keyId,
        );
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showErrorSnackBar('Order Placement Failed: $e');
    }
  }

  Future<void> _saveOrderToFirestore({
    required String orderId,
    required String paymentMethod,
    required String paymentStatus,
    required String orderStatus,
    required double totalToPay,
    String? razorpayPaymentId,
  }) async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final String userPhone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
      final String userId = user?.uid ?? (userPhone.isNotEmpty ? userPhone : 'GUEST_${DateTime.now().millisecondsSinceEpoch}');

      final double? deliveryLat = prefs.getDouble('delivery_lat');
      final double? deliveryLng = prefs.getDouble('delivery_lng');

      double overallTotalDiscount = 0.0;
      double overallItemsSubtotal = 0.0;

      final String? firstDeliveryDate = widget.cartItems.isNotEmpty 
          ? widget.cartItems.first.deliveryDate?.toIso8601String() 
          : null;
      final String? firstDeliverySlot = widget.cartItems.isNotEmpty 
          ? widget.cartItems.first.deliverySlot 
          : null;

      final List<Map<String, dynamic>> firestoreItems = widget.cartItems.map((cartItem) {
        final product = cartItem.product;
        final double unitListingPrice = product.mrp > 0 ? product.mrp : product.salePrice;
        final double unitOrderPrice = product.salePrice;
        final double unitDiscount = (unitListingPrice - unitOrderPrice).clamp(0.0, double.infinity);

        final double itemListingPrice = unitListingPrice * cartItem.quantity;
        final double itemOrderPrice = unitOrderPrice * cartItem.quantity;
        final double itemTotalDiscount = unitDiscount * cartItem.quantity;

        overallTotalDiscount += itemTotalDiscount;
        overallItemsSubtotal += itemListingPrice;

        final List<Map<String, dynamic>> addOnsList = cartItem.addOns.map((addOn) {
          final addOnProd = addOn.product;
          final double addOnListingPrice = addOnProd.mrp > 0 ? addOnProd.mrp : addOnProd.salePrice;
          final double addOnOrderPrice = addOnProd.salePrice;
          final double addOnDiscount = (addOnListingPrice - addOnOrderPrice).clamp(0.0, double.infinity) * addOn.quantity;

          return {
            'productId': addOnProd.id,
            'productTitle': addOnProd.title,
            'quantity': addOn.quantity,
            'listingPrice': addOnListingPrice,
            'orderPrice': addOnOrderPrice,
            'itemDiscount': addOnDiscount,
            'imageUrl': addOnProd.imageUrl,
          };
        }).toList();

        return {
          'addons': addOnsList,
          'cakeMessage': cartItem.cakeMessage,
          'category': product.category,
          'discount': unitDiscount,
          'imageUrl': product.imageUrl,
          'itemListingPrice': itemListingPrice,
          'itemOrderPrice': itemOrderPrice,
          'itemTotalDiscount': itemTotalDiscount,
          'listingPrice': unitListingPrice,
          'orderPrice': unitOrderPrice,
          'productId': product.id,
          'productTitle': product.title,
          'quantity': cartItem.quantity,
        };
      }).toList();

      final double singleOrderDeliveryCharge = widget.deliveryTotal + (_selectedPaymentMethod == 'cod' ? _codHandlingFee : 0.0);

      final Map<String, dynamic> firestoreOrderDoc = {
        'addonsSubtotal': widget.addonsSubtotal,
        'createdAt': DateTime.now().toIso8601String(),
        'deliveryAddress': widget.deliveryAddress,
        'deliveryCharges': singleOrderDeliveryCharge,
        'deliveryDetails': {
          'fullAddress': widget.deliveryAddress,
          'latitude': deliveryLat ?? 25.9207997,
          'longitude': deliveryLng ?? 82.2026451,
          'recipientName': widget.recipientName,
          'recipientPhone': widget.recipientPhone,
          'deliveryDate': firstDeliveryDate,
          'deliverySlot': firstDeliverySlot,
        },
        'giftMessage': widget.giftMessage,
        'grandTotal': totalToPay,
        'itemsSubtotal': overallItemsSubtotal,
        'totalDiscount': overallTotalDiscount,
        'orderId': orderId,
        'orderStatus': orderStatus, // CONFIRMED for online, PLACED for COD
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus, // PAID for online, PENDING for COD
        'razorpayPaymentId': razorpayPaymentId ?? '',
        'recipientName': widget.recipientName,
        'recipientPhone': widget.recipientPhone,
        'userId': userId,
        'userPhone': userPhone,
        'items': firestoreItems,
      };

      await FirebaseFirestore.instance.collection('orders').doc(orderId).set(firestoreOrderDoc);

      if (user != null) {
        await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
          'orders': FieldValue.arrayUnion([firestoreOrderDoc]),
        }, SetOptions(merge: true));
      }
      if (userPhone.isNotEmpty) {
        await FirebaseFirestore.instance.collection('users').doc(userPhone).set({
          'orders': FieldValue.arrayUnion([firestoreOrderDoc]),
        }, SetOptions(merge: true));
      }
    } catch (fsErr) {
      debugPrint('[Firestore Order Sync Error]: $fsErr');
    }
  }

  void _verifyRazorpayPayment({
    required String orderId,
    required String paymentId,
    required String rpOrderId,
    required String signature,
    required bool isSimulated,
  }) async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final verifyRes = await ApiService.verifyPayment(
        orderId: orderId,
        razorpayPaymentId: paymentId,
        razorpayOrderId: rpOrderId,
        razorpaySignature: signature,
        isSimulated: isSimulated,
      );

      if (verifyRes['success']) {
        final double totalToPay = _selectedPaymentMethod == 'cod' ? (widget.grandTotal + _codHandlingFee) : widget.grandTotal;
        
        // For Card/UPI/Razorpay: mark orderStatus: CONFIRMED, paymentStatus: PAID
        await _saveOrderToFirestore(
          orderId: orderId,
          paymentMethod: 'UPI / Card (Razorpay)',
          paymentStatus: 'PAID',
          orderStatus: 'CONFIRMED',
          totalToPay: totalToPay,
          razorpayPaymentId: paymentId,
        );
        await ApiService.saveOrderIdLocally(orderId);
        setState(() {
          _isProcessing = false;
        });
        _navigateToSuccess(
          orderId: orderId,
          paymentMethod: 'UPI / Card (Razorpay)',
          paymentStatus: 'PAID',
          orderStatus: 'CONFIRMED',
          grandTotal: totalToPay,
        );
      } else {
        throw Exception(verifyRes['message'] ?? 'Payment verification failed.');
      }
    } catch (e) {
      setState(() {
        _isProcessing = false;
      });
      _showErrorSnackBar('Verification failed: $e. Please contact support.');
    }
  }

  void _navigateToSuccess({
    required String orderId,
    required String paymentMethod,
    required String paymentStatus,
    required String orderStatus,
    required double grandTotal,
  }) {
    // Clear cart
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    cartProvider.clearCart();

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => OrderSuccessScreen(
          databaseOrderId: orderId,
          paymentMethod: paymentMethod,
          paymentStatus: paymentStatus,
          orderStatus: orderStatus,
          recipientName: widget.recipientName,
          deliveryAddress: widget.deliveryAddress,
          grandTotal: grandTotal,
        ),
      ),
      (route) => route.isFirst,
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: GoogleFonts.inter()),
        backgroundColor: AppTheme.errorColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final double totalToPay = _selectedPaymentMethod == 'cod' ? (widget.grandTotal + _codHandlingFee) : widget.grandTotal;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        title: Text(
          'CHECKOUT',
          style: GoogleFonts.inter(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 14,
            letterSpacing: 0.8,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Column(
              children: [
                // Step 3 Header
                const CheckoutHeader(activeStep: 3),
                const Divider(height: 1, color: Color(0xFFEEEEEE)),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Delivering to Recipient Summary Card
                        _buildRecipientSummaryCard(),
                        const SizedBox(height: 16),

                        // Order Details Section (Itemized list)
                        _buildOrderDetailsSection(),
                        const SizedBox(height: 16),

                        // Select Payment Mode Toggle/Cards
                        _buildPaymentMethodSelectionSection(),
                        const SizedBox(height: 16),

                        // Billing Details Section
                        _buildCheckoutBillingDetailsSection(),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),

                // Sticky Bottom Pay Bar
                _buildBottomStickyBar(totalToPay),
              ],
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black54,
              child: const Center(
                child: CircularProgressIndicator(color: AppTheme.primaryColor),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecipientSummaryCard() {
    return Card(
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFEEEEEE)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 18, color: AppTheme.primaryColor),
                const SizedBox(width: 8),
                Text(
                  'Delivering to Recipient',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                  ),
                ),
              ],
            ),
            const Divider(color: Color(0xFFF5F5F5), height: 20),
            Text(
              widget.recipientName,
              style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.black87),
            ),
            const SizedBox(height: 4),
            Text(
              widget.deliveryAddress,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12),
            ),
            if (widget.recipientPhone.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                'Phone: ${widget.recipientPhone}',
                style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ]
          ],
        ),
      ),
    );
  }

  /// Order Details Section
  Widget _buildOrderDetailsSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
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
                'Order Details',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: Colors.black87,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${widget.cartItems.length} Item${widget.cartItems.length > 1 ? 's' : ''}',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFFEEEEEE)),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.cartItems.length,
            separatorBuilder: (context, index) => const Divider(height: 20, color: Color(0xFFF5F5F5)),
            itemBuilder: (context, index) {
              final cartItem = widget.cartItems[index];
              final product = cartItem.product;
              final itemTotalPrice = product.salePrice * cartItem.quantity;

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Product Thumbnail Image
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 56,
                      height: 56,
                      color: Colors.grey.shade100,
                      child: Image.network(
                        product.imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (c, e, s) => const Icon(Icons.local_florist, color: AppTheme.primaryColor, size: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  
                  // Product Details
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          product.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Text(
                              'Qty: ${cartItem.quantity}',
                              style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 12),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '•  ₹${product.salePrice.toStringAsFixed(0)} each',
                              style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 12),
                            ),
                          ],
                        ),
                        if (cartItem.addOns.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            '+ Add-ons: ${cartItem.addOns.map((a) => a.product.title).join(", ")}',
                            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.primaryColor),
                          ),
                        ],
                        if (cartItem.cakeMessage != null && cartItem.cakeMessage!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Msg: "${cartItem.cakeMessage}"',
                            style: GoogleFonts.inter(fontSize: 11, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                          ),
                        ]
                      ],
                    ),
                  ),

                  // Item Price
                  Text(
                    '₹${itemTotalPrice.toStringAsFixed(0)}',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: Colors.black87,
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Payment Mode Selection Section
  Widget _buildPaymentMethodSelectionSection() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Select Payment Mode',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),

          // Option 1: Razorpay Online (UPI / Card / NetBanking)
          InkWell(
            onTap: () {
              setState(() {
                _selectedPaymentMethod = 'online';
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _selectedPaymentMethod == 'online' ? AppTheme.primaryColor.withOpacity(0.05) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedPaymentMethod == 'online' ? AppTheme.primaryColor : Colors.grey.shade300,
                  width: _selectedPaymentMethod == 'online' ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Radio<String>(
                    value: 'online',
                    groupValue: _selectedPaymentMethod,
                    activeColor: AppTheme.primaryColor,
                    onChanged: (val) {
                      setState(() {
                        _selectedPaymentMethod = val!;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Pay Online via Razorpay',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Google Pay, PhonePe, Paytm, Cards, Net Banking & Wallets',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.lock_outline, size: 18, color: Color(0xFF6A8E4E)),
                ],
              ),
            ),
          ),

          const SizedBox(height: 10),

          // Option 2: Cash on Delivery (COD)
          InkWell(
            onTap: () {
              setState(() {
                _selectedPaymentMethod = 'cod';
              });
            },
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: _selectedPaymentMethod == 'cod' ? AppTheme.primaryColor.withOpacity(0.05) : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _selectedPaymentMethod == 'cod' ? AppTheme.primaryColor : Colors.grey.shade300,
                  width: _selectedPaymentMethod == 'cod' ? 1.5 : 1,
                ),
              ),
              child: Row(
                children: [
                  Radio<String>(
                    value: 'cod',
                    groupValue: _selectedPaymentMethod,
                    activeColor: AppTheme.primaryColor,
                    onChanged: (val) {
                      setState(() {
                        _selectedPaymentMethod = val!;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cash on Delivery (COD)',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pay cash/UPI at delivery (+₹${_codHandlingFee.toStringAsFixed(0)} handling fee)',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.local_shipping_outlined, size: 18, color: Colors.grey),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckoutBillingDetailsSection() {
    int totalItemsCount = 0;
    double itemsSubtotalListingVal = 0.0;
    double totalDiscountVal = 0.0;

    for (final cartItem in widget.cartItems) {
      totalItemsCount += cartItem.quantity;
      final product = cartItem.product;
      final double unitListingPrice = product.mrp > 0 ? product.mrp : product.salePrice;
      final double unitOrderPrice = product.salePrice;
      final double unitDiscount = (unitListingPrice - unitOrderPrice).clamp(0.0, double.infinity);

      itemsSubtotalListingVal += (unitListingPrice * cartItem.quantity);
      totalDiscountVal += (unitDiscount * cartItem.quantity);

      for (final addOn in cartItem.addOns) {
        totalItemsCount += addOn.quantity;
        final addOnProd = addOn.product;
        final double addOnListingPrice = addOnProd.mrp > 0 ? addOnProd.mrp : addOnProd.salePrice;
        final double addOnOrderPrice = addOnProd.salePrice;
        final double addOnDiscount = (addOnListingPrice - addOnOrderPrice).clamp(0.0, double.infinity);

        itemsSubtotalListingVal += (addOnListingPrice * addOn.quantity);
        totalDiscountVal += (addOnDiscount * addOn.quantity);
      }
    }

    final double currentDeliveryCharge = widget.deliveryTotal + (_selectedPaymentMethod == 'cod' ? _codHandlingFee : 0.0);
    final double calculatedGrandTotal = itemsSubtotalListingVal - totalDiscountVal + currentDeliveryCharge;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Billing Details',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 14),

          // Total Items
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total Items', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
              Text('$totalItemsCount', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),

          // Sub Total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Sub Total', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
              Text('₹${itemsSubtotalListingVal.toStringAsFixed(0)}', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 10),

          // Total discount
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Total discount', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
              Text(
                totalDiscountVal > 0 ? '-₹${totalDiscountVal.toStringAsFixed(0)}' : '₹0',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: totalDiscountVal > 0 ? const Color(0xFF2E7D32) : Colors.grey.shade700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Delivery charges
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Delivery charges', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
              Text(
                currentDeliveryCharge == 0 ? 'FREE' : '₹${currentDeliveryCharge.toStringAsFixed(0)}',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  color: currentDeliveryCharge == 0 ? const Color(0xFF2E7D32) : Colors.black87,
                  fontSize: 13,
                ),
              ),
            ],
          ),

          const Divider(height: 24, color: Color(0xFFEEEEEE)),

          // Grand total
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Grand total',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
              ),
              Text(
                '₹${calculatedGrandTotal.toStringAsFixed(0)}',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: AppTheme.errorColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBottomStickyBar(double totalToPay) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Trust Shield Row
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.shield_outlined, color: Color(0xFF6A8E4E), size: 18),
                const SizedBox(width: 6),
                Text(
                  '100% Safe & Secure Payments',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          
          // Network logos Row
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildNetworkLogo('https://img.icons8.com/color/48/visa.png'),
                _buildNetworkLogo('https://img.icons8.com/color/48/mastercard.png'),
                _buildNetworkLogo('https://img.icons8.com/color/48/rupay.png'),
                _buildNetworkLogo('https://img.icons8.com/color/48/diners-club.png'),
                _buildNetworkLogo('https://img.icons8.com/color/48/amex.png'),
              ],
            ),
          ),

          // Pay Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: _processPaymentCheckout,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: Text(
                  _selectedPaymentMethod == 'cod'
                      ? 'Place COD Order • ₹${totalToPay.toStringAsFixed(0)}'
                      : 'Pay ₹${totalToPay.toStringAsFixed(0)}',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkLogo(String url) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: Image.network(
        url,
        height: 16,
        fit: BoxFit.contain,
        errorBuilder: (c, e, s) => const SizedBox.shrink(),
      ),
    );
  }
}
