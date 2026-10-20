import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class TermsConditionsScreen extends StatelessWidget {
  const TermsConditionsScreen({super.key});

  static const Color oliveGreen = Color(0xFF667A33);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: Text(
          'Terms & Conditions',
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
                        child: const Icon(Icons.gavel_outlined, color: oliveGreen, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Terms of Service',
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
                    'Welcome to Flower Studio! By downloading, accessing, or placing an order via our mobile application or website (https://flowerstudiobypushpraj.com), you agree to be bound by these Terms and Conditions.',
                    style: GoogleFonts.inter(fontSize: 13, height: 1.5, color: Colors.grey.shade800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _buildSection(
              title: '1. Order Placement & Acceptance',
              items: [
                'All orders placed through the app represent an offer to purchase products subject to availability and acceptance by Flower Studio.',
                'Upon successful payment and verification, an order confirmation with live tracking ID will be generated.',
                'Prices displayed are in Indian Rupees (INR) and inclusive of applicable GST unless stated otherwise.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '2. Fresh Flower & Perishable Products Nature',
              items: [
                'Flowers and perishable gifts (cakes, chocolates) are natural products. While we make every effort to replicate the product images accurately, slight variations in floral shade, bloom size, and arrangement style may occur due to seasonal and regional availability.',
                'Substitution Policy: In rare cases where a specific bloom or shade is unavailable on the delivery date, our master florists will substitute with equal or higher-value blooms matching the color aesthetic.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '3. Delivery Terms & Timelines',
              items: [
                'We offer Same-Day Delivery, Midnight Delivery, and Scheduled Slot Delivery in serviceable areas.',
                'Please ensure accurate recipient name, contact number, complete address with landmark, and pincode. Inaccurate delivery info may delay fulfillment.',
                'In case the recipient is unreachable, the delivery agent may hand over the order to a security guard, neighbor, or front desk with recipient/sender consent.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '4. Payments & Security',
              items: [
                'We accept UPI, Credit/Debit Cards, NetBanking, and authorized digital wallets via Razorpay.',
                'All online transactions are encrypted via SSL/TLS and compliant with PCI-DSS guidelines.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '5. User Account & Conduct',
              items: [
                'You are responsible for maintaining the confidentiality of your account credentials.',
                'You agree not to misuse the platform, attempt unauthorized access, or send offensive greeting messages.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSection(
              title: '6. Limitation of Liability & Governing Law',
              items: [
                'Flower Studio shall not be liable for indirect, incidental, or consequential damages resulting from force majeure events (extreme weather, natural calamities, city lockdowns).',
                'These terms are governed by and construed in accordance with the laws of India, subject to the jurisdiction of the competent courts in India.',
              ],
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Questions regarding terms? Contact flowerstudiobypushpraj@gmail.com',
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
