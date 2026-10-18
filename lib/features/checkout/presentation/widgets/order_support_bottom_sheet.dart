import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

/// Modular Bottom Sheet for Order Issue Support with Autofilled Order Details
class OrderSupportBottomSheet extends StatefulWidget {
  final Map<String, dynamic> order;
  final String orderId;
  final String recipientName;
  final String recipientPhone;
  final String deliveryAddress;
  final String orderStatus;
  final String paymentMethod;
  final double grandTotal;

  const OrderSupportBottomSheet({
    super.key,
    required this.order,
    required this.orderId,
    required this.recipientName,
    required this.recipientPhone,
    required this.deliveryAddress,
    required this.orderStatus,
    required this.paymentMethod,
    required this.grandTotal,
  });

  /// Static helper to display the modal bottom sheet cleanly from any button
  static Future<void> show(
    BuildContext context, {
    required Map<String, dynamic> order,
    required String orderId,
    required String recipientName,
    required String recipientPhone,
    required String deliveryAddress,
    required String orderStatus,
    required String paymentMethod,
    required double grandTotal,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => OrderSupportBottomSheet(
        order: order,
        orderId: orderId,
        recipientName: recipientName,
        recipientPhone: recipientPhone,
        deliveryAddress: deliveryAddress,
        orderStatus: orderStatus,
        paymentMethod: paymentMethod,
        grandTotal: grandTotal,
      ),
    );
  }

  @override
  State<OrderSupportBottomSheet> createState() => _OrderSupportBottomSheetState();
}

class _OrderSupportBottomSheetState extends State<OrderSupportBottomSheet> {
  String _selectedCategory = 'Delivery issue';
  final _messageController = TextEditingController();
  bool _isSubmitting = false;
  String? _errorMessage;

  final List<Map<String, String>> _categories = [
    {
      'title': 'Delivery issue',
      'subtitle': 'Change address, missed delivery slot or wrong delivery',
    },
    {
      'title': 'Payment or refund',
      'subtitle': 'Payment failed, refund or billing',
    },
    {
      'title': 'Other order issue',
      'subtitle': 'Something else about this order',
    },
  ];

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _submitSupportTicket() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) {
      setState(() => _errorMessage = 'Please describe your issue so we can help you.');
      return;
    }
    if (text.length < 10) {
      setState(() => _errorMessage = 'Please provide at least 10 characters describing the issue.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final user = FirebaseAuth.instance.currentUser;
      final String userPhone = prefs.getString('user_phone') ?? user?.phoneNumber ?? widget.recipientPhone;
      final String userEmail = user?.email ?? '';
      final String userId = (widget.order['userId'] ?? widget.order['user_id'] ?? user?.uid ?? '').toString();
      final String orderDate = (widget.order['createdAt'] ?? widget.order['created_at'] ?? DateTime.now().toIso8601String()).toString();
      final String paymentStatus = (widget.order['paymentStatus'] ?? widget.order['payment_status'] ?? 'PAID').toString();
      final String deliverySlot = (widget.order['deliverySlot'] ?? widget.order['delivery_slot'] ?? widget.order['deliveryDetails']?['deliverySlot'] ?? 'Standard Delivery').toString();
      final String deliveryDate = (widget.order['deliveryDate'] ?? widget.order['delivery_date'] ?? widget.order['deliveryDetails']?['deliveryDate'] ?? '').toString();

      final res = await ApiService.createSupportTicket(
        category: _selectedCategory,
        message: text,
        orderId: widget.orderId,
        userId: userId,
        customerName: widget.recipientName.isNotEmpty ? widget.recipientName : (user?.displayName ?? 'Customer'),
        customerPhone: userPhone,
        customerEmail: userEmail,
        orderDate: orderDate,
        totalAmount: widget.grandTotal,
        orderStatus: widget.orderStatus,
        paymentMethod: widget.paymentMethod,
        paymentStatus: paymentStatus,
        deliveryAddress: widget.deliveryAddress,
        deliverySlot: deliverySlot,
        deliveryDate: deliveryDate,
        priority: 'MID',
      );

      final String createdTicketId = res['ticket']?['id'] ?? 'TKT';

      if (!mounted) return;
      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Support ticket #$createdTicketId generated! Our support team is active and reviewing your issue.',
                  style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 12.5),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isSubmitting = false;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top drag bar
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Sheet Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Need help with your order?',
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          'We\'re here to help you resolve your issue.',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.grey),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Order quick summary pill
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF9F9F9),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFEEEEEE)),
                ),
                child: Row(
                  children: [
                    Text(
                      'Order #${widget.orderId}',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.black87),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '•',
                      style: GoogleFonts.inter(color: Colors.grey.shade400),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '₹${widget.grandTotal.toStringAsFixed(0)}',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12, color: AppTheme.errorColor),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.orderStatus.toUpperCase(),
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 10, color: AppTheme.errorColor),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Category Question
              Text(
                'What do you need help with?',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 10),

              // 3 Category selection tiles
              ..._categories.map((cat) {
                final bool isSelected = _selectedCategory == cat['title'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _selectedCategory = cat['title']!;
                      });
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFE8F5E9) : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF2E7D32) : const Color(0xFFE0E0E0),
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                            color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade400,
                            size: 20,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cat['title']!,
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: isSelected ? const Color(0xFF1B5E20) : Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  cat['subtitle']!,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 16),

              // Describe your issue Section
              Text(
                'Describe your issue',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'Multiline text field · Required · Suggested limit 20–1,000 characters.',
                style: GoogleFonts.inter(
                  fontSize: 11,
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 8),

              TextField(
                controller: _messageController,
                minLines: 3,
                maxLines: 5,
                maxLength: 1000,
                style: GoogleFonts.inter(fontSize: 13, color: Colors.black87),
                decoration: InputDecoration(
                  hintText: 'Please tell us what went wrong so we can help you.',
                  hintStyle: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade400),
                  filled: true,
                  fillColor: const Color(0xFFFAFAFA),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFE0E0E0)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF2E7D32), width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(
                  _errorMessage!,
                  style: GoogleFonts.inter(fontSize: 11.5, color: AppTheme.errorColor, fontWeight: FontWeight.w600),
                ),
              ],
              const SizedBox(height: 16),

              // Submit Button
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitSupportTicket,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0.5,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        )
                      : Text(
                          'Send msg',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            letterSpacing: 0.5,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
