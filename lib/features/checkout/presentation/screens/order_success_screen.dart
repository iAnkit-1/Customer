import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/features/navigation/presentation/screens/main_navigation_screen.dart';
import 'package:flower_studio/features/checkout/presentation/screens/my_orders_screen.dart';

class OrderSuccessScreen extends StatefulWidget {
  final String databaseOrderId;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final String recipientName;
  final String deliveryAddress;
  final double grandTotal;
  final Map<String, dynamic>? initialOrder;

  const OrderSuccessScreen({
    super.key,
    required this.databaseOrderId,
    required this.paymentMethod,
    this.paymentStatus = 'PAID',
    this.orderStatus = 'CONFIRMED',
    this.recipientName = 'Valued Customer',
    this.deliveryAddress = 'Delivery Address',
    this.grandTotal = 0.0,
    this.initialOrder,
  });

  @override
  State<OrderSuccessScreen> createState() => _OrderSuccessScreenState();
}

class _OrderSuccessScreenState extends State<OrderSuccessScreen> {
  late String _orderId;
  late String _recipientName;
  late String _deliveryAddress;
  late String _paymentMethod;
  late String _paymentStatus;
  late String _orderStatus;
  late double _grandTotal;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _orderId = widget.databaseOrderId;
    _recipientName = widget.recipientName;
    _deliveryAddress = widget.deliveryAddress;
    _paymentMethod = widget.paymentMethod;
    _paymentStatus = widget.paymentStatus;
    _orderStatus = widget.orderStatus;
    _grandTotal = widget.grandTotal;

    final orderMap = widget.initialOrder ?? {
      'id': _orderId,
      'orderId': _orderId,
      'recipientName': _recipientName,
      'deliveryAddress': _deliveryAddress,
      'paymentMethod': _paymentMethod,
      'paymentStatus': _paymentStatus,
      'orderStatus': _orderStatus,
      'grandTotal': _grandTotal,
      'createdAt': DateTime.now().toIso8601String(),
      'items': [],
    };
    MyOrdersScreen.prependOrderToCache(orderMap);

    if (widget.initialOrder != null) {
      _isLoading = false;
    } else {
      _fetchDetails();
    }
  }

  void _fetchDetails() async {
    if (_orderId.startsWith('CUST-')) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      return;
    }

    try {
      final orders = await ApiService.fetchMyOrders();
      final order = orders.firstWhere(
        (o) => o['id'] == _orderId || o['orderId'] == _orderId,
        orElse: () => null,
      );
      if (order != null && mounted) {
        MyOrdersScreen.prependOrderToCache(order);
        setState(() {
          _recipientName = order['recipient_name'] ?? order['recipientName'] ?? _recipientName;
          _deliveryAddress = order['delivery_address'] ?? order['deliveryAddress'] ?? _deliveryAddress;
          _paymentMethod = (order['paymentMethod'] ?? order['payment_method'] ?? _paymentMethod).toString().toUpperCase();
          _paymentStatus = (order['paymentStatus'] ?? order['payment_status'] ?? _paymentStatus).toString().toUpperCase();
          _orderStatus = (order['orderStatus'] ?? order['status'] ?? _orderStatus).toString().toUpperCase();
          _grandTotal = double.tryParse((order['grandTotal'] ?? order['grand_total'] ?? _grandTotal).toString()) ?? _grandTotal;
          _isLoading = false;
        });
      } else if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isPaid = _paymentStatus.toUpperCase() == 'PAID' || _paymentMethod.contains('Card') || _paymentMethod.contains('UPI') || _paymentMethod.contains('Razorpay');

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Text(
          'ORDER CONFIRMED',
          style: GoogleFonts.inter(
            color: Colors.black87,
            fontWeight: FontWeight.bold,
            fontSize: 14,
            letterSpacing: 0.8,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppTheme.primaryColor))
          : SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    const SizedBox(height: 12),

                    // Success Checkmark Badge
                    Center(
                      child: Container(
                        width: 80,
                        height: 80,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: const Color(0xFF2E7D32).withOpacity(0.1),
                        ),
                        child: const Icon(
                          Icons.check_circle,
                          size: 56,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Text(
                      'Surprise Scheduled!',
                      style: GoogleFonts.inter(
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your order has been placed successfully and is being handcrafted.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Order Details / Receipt Summary Card
                    Container(
                      padding: const EdgeInsets.all(20),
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
                        children: [
                          _buildReceiptRow('Order ID', _orderId, isBold: true),
                          const Divider(color: Color(0xFFF5F5F5), height: 24),

                          // Recipient Name
                          _buildReceiptRow('Recipient', _recipientName),
                          const SizedBox(height: 12),

                          // Delivery Address
                          _buildReceiptRow('Deliver to', _deliveryAddress, maxLines: 2),
                          const SizedBox(height: 12),

                          // Payment Method
                          _buildReceiptRow('Payment Method', _paymentMethod),
                          const SizedBox(height: 12),

                          // Payment Status Badge
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Payment Status',
                                style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 13),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isPaid
                                      ? const Color(0xFF2E7D32).withOpacity(0.1)
                                      : const Color(0xFFED6C02).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  isPaid ? 'PAID' : 'PENDING',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: isPaid ? const Color(0xFF2E7D32) : const Color(0xFFED6C02),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const Divider(color: Color(0xFFF5F5F5), height: 24),

                          // Grand Total
                          _buildReceiptRow(
                            'Amount Paid',
                            '₹${_grandTotal.toStringAsFixed(0)}',
                            color: AppTheme.errorColor,
                            isBold: true,
                            fontSize: 16,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Live Gifting Tracker Section
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'Live Gifting Tracker',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),

                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFEEEEEE)),
                      ),
                      child: Column(
                        children: [
                          _buildTrackerStep(
                            title: 'Order Confirmed',
                            time: 'Just now',
                            description: 'Our floral designer has accepted your request.',
                            status: StepStatus.completed,
                          ),
                          _buildTrackerLine(isCompleted: true),
                          _buildTrackerStep(
                            title: 'Handcrafting Arrangement',
                            time: 'In Progress',
                            description: 'Selecting premium fresh stems and wrapping with care.',
                            status: StepStatus.active,
                          ),
                          _buildTrackerLine(isCompleted: false),
                          _buildTrackerStep(
                            title: 'Out for Delivery',
                            time: 'Pending schedule',
                            description: 'Assigned to our delivery agent.',
                            status: StepStatus.pending,
                          ),
                          _buildTrackerLine(isCompleted: false),
                          _buildTrackerStep(
                            title: 'Surprise Delivered!',
                            time: 'Pending schedule',
                            description: 'Recipient signs and photo proof is confirmed.',
                            status: StepStatus.pending,
                            isLast: true,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),

                    // Go to My Orders Button (Replaces Download Invoice)
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          final orderMap = widget.initialOrder ?? {
                            'id': _orderId,
                            'orderId': _orderId,
                            'recipientName': _recipientName,
                            'deliveryAddress': _deliveryAddress,
                            'paymentMethod': _paymentMethod,
                            'paymentStatus': _paymentStatus,
                            'orderStatus': _orderStatus,
                            'grandTotal': _grandTotal,
                            'createdAt': DateTime.now().toIso8601String(),
                            'items': [],
                          };
                          MyOrdersScreen.prependOrderToCache(orderMap);

                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(builder: (context) => const MainNavigationScreen(initialIndex: 3)),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.errorColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'GO TO MY ORDERS',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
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

  Widget _buildReceiptRow(String label, String value,
      {Color? color, bool isBold = false, double fontSize = 13, int maxLines = 2}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 13),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              fontSize: fontSize,
              color: color ?? AppTheme.textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrackerStep({
    required String title,
    required String time,
    required String description,
    required StepStatus status,
    bool isLast = false,
  }) {
    Color iconColor;
    IconData icon;
    double scale = 1.0;

    switch (status) {
      case StepStatus.completed:
        iconColor = const Color(0xFF2E7D32);
        icon = Icons.check_circle;
        break;
      case StepStatus.active:
        iconColor = AppTheme.primaryColor;
        icon = Icons.radio_button_checked;
        scale = 1.1;
        break;
      case StepStatus.pending:
        iconColor = Colors.grey.shade400;
        icon = Icons.radio_button_off;
        break;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Transform.scale(
          scale: scale,
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: status == StepStatus.pending
                          ? AppTheme.textSecondary
                          : AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    time,
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: status == StepStatus.active
                          ? AppTheme.primaryColor
                          : AppTheme.textSecondary,
                      fontWeight: status == StepStatus.active ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: AppTheme.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTrackerLine({required bool isCompleted}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(left: 9, top: 4, bottom: 4),
        width: 2,
        height: 22,
        color: isCompleted ? const Color(0xFF2E7D32) : Colors.grey.shade300,
      ),
    );
  }
}

enum StepStatus { completed, active, pending }
