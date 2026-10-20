import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/models/subscription_plan.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/services/razorpay_web_helper.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/utils/auth_guard.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/checkout/presentation/screens/order_success_screen.dart';

class SubscriptionDetailsScreen extends StatefulWidget {
  final SubscriptionPlan plan;

  const SubscriptionDetailsScreen({super.key, required this.plan});

  @override
  State<SubscriptionDetailsScreen> createState() => _SubscriptionDetailsScreenState();
}

class _SubscriptionDetailsScreenState extends State<SubscriptionDetailsScreen> {
  late int _selectedImageIndex;
  FlowerVariety? _selectedVariety;
  late String _selectedTimeSlot;
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));

  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _specialNotesController = TextEditingController();

  bool _isSubmitting = false;

  // Razorpay Integration
  late Razorpay _razorpay;
  String? _pendingSubscriptionId;
  String? _pendingRpOrderId;

  @override
  void initState() {
    super.initState();
    _selectedImageIndex = 0;
    if (widget.plan.flowerVarieties.isNotEmpty) {
      _selectedVariety = widget.plan.flowerVarieties.first;
    }
    if (widget.plan.deliveryTimeSlots.isNotEmpty) {
      _selectedTimeSlot = widget.plan.deliveryTimeSlots.first;
    } else {
      _selectedTimeSlot = 'Morning (6:00 AM – 8:00 AM Puja)';
    }

    _initRazorpay();
    _loadUserSavedInfo();
  }

  void _initRazorpay() {
    if (_isMobile()) {
      _razorpay = Razorpay();
      _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handleRazorpaySuccess);
      _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handleRazorpayError);
      _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleRazorpayExternalWallet);
    }
  }

  bool _isMobile() {
    if (kIsWeb) return false;
    try {
      return Platform.isAndroid || Platform.isIOS;
    } catch (_) {
      return false;
    }
  }

  @override
  void dispose() {
    if (_isMobile()) {
      _razorpay.clear();
    }
    _addressController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    _emailController.dispose();
    _specialNotesController.dispose();
    super.dispose();
  }

  Future<void> _loadUserSavedInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('user_phone') ?? '';
      final name = prefs.getString('user_name') ?? '';
      final email = prefs.getString('user_email') ?? '';

      if (mounted) {
        setState(() {
          if (name.isNotEmpty && _nameController.text.isEmpty) _nameController.text = name;
          if (phone.isNotEmpty && _phoneController.text.isEmpty) _phoneController.text = phone;
          if (email.isNotEmpty && _emailController.text.isEmpty) _emailController.text = email;
        });
      }
    } catch (e) {
      debugPrint('Error reading session info: $e');
    }
  }

  void _handleRazorpaySuccess(PaymentSuccessResponse response) {
    debugPrint('Razorpay Subscription Payment Success: ${response.paymentId}');
    if (_pendingSubscriptionId != null && _pendingRpOrderId != null) {
      _verifyPaymentOnBackend(
        subscriptionId: _pendingSubscriptionId!,
        razorpayOrderId: _pendingRpOrderId!,
        razorpayPaymentId: response.paymentId ?? '',
        razorpaySignature: response.signature ?? '',
      );
    }
  }

  void _handleRazorpayError(PaymentFailureResponse response) {
    debugPrint('Razorpay Subscription Payment Failed: ${response.message}');
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment Cancelled or Failed: ${response.message ?? "Transaction not completed"}'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
    setState(() => _isSubmitting = false);
  }

  void _handleRazorpayExternalWallet(ExternalWalletResponse response) {
    debugPrint('Razorpay External Wallet: ${response.walletName}');
  }

  Future<void> _verifyPaymentOnBackend({
    required String subscriptionId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    setState(() => _isSubmitting = true);

    final res = await ApiService.verifySubscriptionPayment(
      subscriptionId: subscriptionId,
      razorpayOrderId: razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId,
      razorpaySignature: razorpaySignature,
    );

    if (!mounted) return;
    setState(() => _isSubmitting = false);

    if (res != null && res['success'] == true) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => OrderSuccessScreen(
            databaseOrderId: subscriptionId,
            paymentMethod: 'UPI / Card (Razorpay)',
            paymentStatus: 'PAID',
            orderStatus: 'CONFIRMED',
            recipientName: _nameController.text.trim().isNotEmpty ? _nameController.text.trim() : 'Valued Subscriber',
            deliveryAddress: _addressController.text.trim(),
            grandTotal: widget.plan.salePrice,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res?['message'] ?? 'Payment verification failed. Please contact support.'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleSubscribeButton() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    final email = _emailController.text.trim();

    if (phone.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a valid 10-digit mobile number.', style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (address.isEmpty || address.length < 5) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter your complete doorstep delivery address.', style: GoogleFonts.inter(fontWeight: FontWeight.w500)),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    AuthGuard.requireAuth(context, onAuthenticated: () async {
      await _initiateSubscriptionCheckout(
        name: name,
        phone: phone,
        email: email,
        address: address,
      );
    });
  }

  Future<void> _initiateSubscriptionCheckout({
    required String name,
    required String phone,
    required String email,
    required String address,
  }) async {
    setState(() => _isSubmitting = true);

    try {
      final orderRes = await ApiService.createSubscriptionOrder(
        planId: widget.plan.id,
        customerName: name.isNotEmpty ? name : 'Valued Subscriber',
        customerPhone: phone,
        customerEmail: email,
        deliveryAddress: address,
        startDate: _startDate,
        deliverySlot: _selectedTimeSlot,
        preferredVariety: _selectedVariety?.name,
        specialInstructions: _specialNotesController.text.trim(),
      );

      if (!mounted) return;

      if (orderRes == null || orderRes['success'] != true) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(orderRes?['message'] ?? 'Could not create subscription order. Please try again.'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final subscriptionId = orderRes['subscriptionId']?.toString() ?? '';
      final razorpayOrderId = orderRes['razorpayOrderId']?.toString() ?? '';
      final keyId = (orderRes['keyId']?.toString() ?? '').trim();

      if (keyId.isEmpty) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Payment configuration error: Missing Gateway Key. Please try again later.'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      final double totalAmount = (orderRes['amount'] != null)
          ? ((orderRes['amount'] as num) / 100).toDouble()
          : widget.plan.salePrice;

      _pendingSubscriptionId = subscriptionId;
      _pendingRpOrderId = razorpayOrderId;

      if (kIsWeb) {
        openRazorpayWebCheckout(
          keyId: keyId,
          amountInPaisa: (totalAmount * 100).round(),
          razorpayOrderId: razorpayOrderId,
          orderId: subscriptionId,
          recipientName: name.isNotEmpty ? name : 'Subscriber',
          recipientPhone: phone,
          onSuccess: (paymentId, rpOrderId, signature) {
            _verifyPaymentOnBackend(
              subscriptionId: subscriptionId,
              razorpayOrderId: rpOrderId,
              razorpayPaymentId: paymentId,
              razorpaySignature: signature,
            );
          },
          onFailure: (errorMsg) {
            if (mounted) {
              setState(() => _isSubmitting = false);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Payment Failed: $errorMsg'),
                  backgroundColor: Colors.red.shade700,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
        );
        return;
      }

      final cleanPhone = phone.replaceAll(RegExp(r'[^0-9+]'), '');
      final bool hasValidOrderId = razorpayOrderId.isNotEmpty && razorpayOrderId.startsWith('order_');

      final Map<String, dynamic> options = {
        'key': keyId,
        'amount': (totalAmount * 100).round(),
        'name': 'Flower Studio',
        if (hasValidOrderId) 'order_id': razorpayOrderId,
        'description': '${widget.plan.title} Subscription ($subscriptionId)',
        'prefill': {
          'contact': cleanPhone.isNotEmpty ? cleanPhone : phone,
          'name': name.isNotEmpty ? name : 'Subscriber',
          if (email.isNotEmpty) 'email': email,
        },
        'theme': {
          'color': '#D90429',
        },
        'retry': {'enabled': true, 'max_count': 1},
        'send_sms_hash': true,
      };

      _razorpay.open(options);
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment initiation error: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final plan = widget.plan;
    final cartProvider = Provider.of<CartProvider>(context);
    final galleryImages = plan.allGalleryImages;
    final discount = plan.discountPercent;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          plan.title,
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.shopping_bag_outlined, color: AppTheme.textPrimary, size: 23),
                if (cartProvider.items.isNotEmpty)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                      child: Text(
                        cartProvider.items.length.toString(),
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Main Hero Image Display
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Container(
                width: double.infinity,
                height: 230,
                color: const Color(0xFFFFF0F2),
                child: galleryImages.isNotEmpty
                    ? Image.network(
                        galleryImages[_selectedImageIndex < galleryImages.length ? _selectedImageIndex : 0],
                        fit: BoxFit.cover,
                        errorBuilder: (ctx, err, stack) => const Center(
                          child: Icon(Icons.local_florist_rounded, color: AppTheme.primaryColor, size: 48),
                        ),
                      )
                    : const Center(
                        child: Icon(Icons.local_florist_rounded, color: AppTheme.primaryColor, size: 48),
                      ),
              ),
            ),

            // Horizontal Thumbnail Selector (if more than 1 image)
            if (galleryImages.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 60,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: galleryImages.length,
                  separatorBuilder: (ctx, i) => const SizedBox(width: 10),
                  itemBuilder: (ctx, idx) {
                    final isSelected = _selectedImageIndex == idx;
                    return GestureDetector(
                      onTap: () => setState(() => _selectedImageIndex = idx),
                      child: Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                            width: isSelected ? 2.5 : 1.0,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            galleryImages[idx],
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const Icon(Icons.image, size: 20, color: Colors.grey),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

            const SizedBox(height: 18),

            // Plan Title, Duration & Pricing Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFEEEEEE)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          plan.title,
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          plan.duration,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (plan.badge != null && plan.badge!.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      plan.badge!,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFD97706),
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  if (plan.description.isNotEmpty)
                    Text(
                      plan.description,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  const SizedBox(height: 14),
                  const Divider(height: 1, color: Color(0xFFF1F1F1)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Text(
                        '₹${plan.salePrice.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      if (plan.mrp > plan.salePrice) ...[
                        const SizedBox(width: 8),
                        Text(
                          '₹${plan.mrp.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            decoration: TextDecoration.lineThrough,
                            color: AppTheme.textHint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF2E7D32).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$discount% OFF',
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
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Flower Varieties Section
            if (plan.flowerVarieties.isNotEmpty) ...[
              Text(
                'Select Flower Variety',
                style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 4),
              Text(
                'Pick your preferred fresh floral offering style',
                style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 10),
              ...plan.flowerVarieties.map((v) => _buildVarietySelector(v)),
              const SizedBox(height: 20),
            ],

            // Delivery Time Slot
            Text(
              'Preferred Delivery Time Slot',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 4),
            Text(
              'Morning deliveries are fulfilled before puja hours',
              style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 10),
            ...plan.deliveryTimeSlots.map((slot) {
              final isSelected = _selectedTimeSlot == slot;
              return GestureDetector(
                onTap: () => setState(() => _selectedTimeSlot = slot),
                child: Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppTheme.primaryColor : const Color(0xFFEEEEEE),
                      width: isSelected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.alarm_rounded,
                        color: isSelected ? AppTheme.primaryColor : Colors.grey.shade600,
                        size: 20,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          slot,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                            color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      Icon(
                        isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
                        size: 18,
                      ),
                    ],
                  ),
                ),
              );
            }),

            const SizedBox(height: 14),

            // Start Date Picker Card
            Text(
              'First Delivery Date',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _startDate,
                  firstDate: DateTime.now().add(const Duration(days: 1)),
                  lastDate: DateTime.now().add(const Duration(days: 60)),
                  builder: (ctx, child) {
                    return Theme(
                      data: Theme.of(ctx).copyWith(
                        colorScheme: const ColorScheme.light(
                          primary: AppTheme.primaryColor,
                          onPrimary: Colors.white,
                          onSurface: AppTheme.textPrimary,
                        ),
                      ),
                      child: child!,
                    );
                  },
                );
                if (picked != null) {
                  setState(() => _startDate = picked);
                }
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded, color: AppTheme.primaryColor, size: 20),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Subscription Starts On',
                            style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                          ),
                          Text(
                            DateFormat('EEEE, dd MMMM yyyy').format(_startDate),
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        'CHANGE',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Doorstep Delivery Address & Customer Info
            Text(
              'Delivery Address & Contact',
              style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: 'Full Name *',
                prefixIcon: const Icon(Icons.person_outline_rounded, size: 20, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: 'WhatsApp / Mobile Number *',
                prefixIcon: const Icon(Icons.phone_outlined, size: 20, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'Email Address (For Invoices & Receipts)',
                prefixIcon: const Icon(Icons.email_outlined, size: 20, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _addressController,
              maxLines: 2,
              decoration: InputDecoration(
                hintText: 'Complete Doorstep Address (Flat, House, Sector, City) *',
                prefixIcon: const Icon(Icons.location_on_outlined, size: 20, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: _specialNotesController,
              decoration: InputDecoration(
                hintText: 'Special Notes / Mandir Preferences (Optional)',
                prefixIcon: const Icon(Icons.edit_note_rounded, size: 20, color: AppTheme.primaryColor),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Color(0xFFEEEEEE)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 1.5),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Online Payment Guarantee Note (strictly Razorpay, no COD)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF9F0),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFFFE0B2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.security_rounded, color: Color(0xFFE65100), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Daily subscriptions are activated via secure online payment (UPI / Cards / NetBanking). Cash on delivery is not applicable for subscriptions.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: const Color(0xFF8D4B00),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: Color(0xFFF1F1F1))),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Subscription',
                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                  Row(
                    children: [
                      Text(
                        '₹${plan.salePrice.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '(${plan.duration})',
                        style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(width: 18),
              Expanded(
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubscribeButton,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.lock_outline_rounded, size: 17),
                            const SizedBox(width: 6),
                            Text(
                              'SUBSCRIBE & PAY',
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildVarietySelector(FlowerVariety variety) {
    final isSelected = _selectedVariety?.id == variety.id;

    return GestureDetector(
      onTap: () => setState(() => _selectedVariety = variety),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : const Color(0xFFEEEEEE),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isSelected ? Icons.radio_button_checked_rounded : Icons.radio_button_unchecked_rounded,
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
                  size: 19,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        variety.name,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                        ),
                      ),
                      if (variety.description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          variety.description,
                          style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.textSecondary, height: 1.3),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (variety.images.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 28),
                child: SizedBox(
                  height: 48,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: variety.images.length,
                    separatorBuilder: (ctx, i) => const SizedBox(width: 8),
                    itemBuilder: (ctx, idx) {
                      final url = variety.images[idx];
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Container(
                          width: 48,
                          height: 48,
                          color: const Color(0xFFFFF0F2),
                          child: Image.network(
                            url,
                            fit: BoxFit.cover,
                            errorBuilder: (ctx, err, stack) => const Icon(Icons.local_florist, size: 16, color: Colors.grey),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
