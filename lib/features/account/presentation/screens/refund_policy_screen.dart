import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RefundPolicyScreen extends StatelessWidget {
  const RefundPolicyScreen({super.key});

  static const Color oliveGreen = Color(0xFF667A33);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: Text(
          'Cancellation & Refunds',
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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: oliveGreen.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.currency_exchange_rounded, color: oliveGreen, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Return & Refund Policy',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Flower Studio by Pushpraj',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Customer happiness is our highest goal. Because fresh flowers and edible items are perishable, please review our transparent cancellation and refund guidelines below.',
                    style: GoogleFonts.inter(fontSize: 13, height: 1.5, color: Colors.grey.shade800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _buildSection(
              title: '1. Order Cancellation Policy',
              items: [
                'Advance Scheduled Orders: Cancellations requested at least 24 hours prior to the selected delivery date are eligible for a 100% full refund.',
                'Same-Day Delivery Orders: Cancellations can be requested within 30 minutes of placing the order, provided the floral arrangement has not entered the preparation or dispatch stage.',
                'Once an order is handed over to the courier/delivery partner or dispatched, cancellation is no longer possible.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '2. Damaged or Quality Issues',
              items: [
                'Freshness Guarantee: If the delivered flowers or cakes arrive damaged, wilted, or defective, please notify us within 4 hours of delivery.',
                'Proof of Issue: Simply send a clear photo or short video of the delivered package to our WhatsApp support at +91 93354 01435 or email flowerstudiobypushpraj@gmail.com along with your Order ID.',
                'Resolution: Upon verification, we will promptly offer either a Free Redelivery of a fresh replacement bouquet/cake or a 100% Full Refund.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '3. Non-Refundable Scenarios',
              items: [
                'Incorrect or incomplete delivery address provided by the customer where the recipient cannot be contacted.',
                'Recipient refuses to accept the gift order upon delivery arrival.',
                'Recipient is unavailable and does not answer calls from the delivery partner after reasonable attempts.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '4. Refund Processing Timeline',
              items: [
                'Approved refunds are initiated within 24 hours.',
                'UPI & Wallet Payments: Credited back to the original source account within 24 to 48 hours.',
                'Credit / Debit Cards & NetBanking: Credited back within 5 to 7 business days depending on your issuing bank.',
              ],
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Need assistance with an order? We are here to help 24/7 on WhatsApp: +91 93354 01435',
                style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSection({required String title, required List<String> items}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• ', style: TextStyle(fontWeight: FontWeight.bold, color: oliveGreen, fontSize: 14)),
                  Expanded(
                    child: Text(
                      item,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        height: 1.45,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
