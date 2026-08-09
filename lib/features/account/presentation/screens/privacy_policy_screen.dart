import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  static const Color oliveGreen = Color(0xFF667A33);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: Text(
          'Privacy Policy',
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
            // Top Header Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.02),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: oliveGreen.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.shield_outlined, color: oliveGreen, size: 24),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'FlowerStudio Privacy Commitment',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Last Updated: August 2026',
                              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'At FlowerStudio by Pushpraj ("we", "our", or "us"), accessible from https://flowerstudiobypushpraj.com, protecting your personal information is one of our utmost priorities. This Privacy Policy documents how we collect, handle, and safeguard your data.',
                    style: GoogleFonts.inter(fontSize: 13, height: 1.5, color: Colors.grey.shade800),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            _buildSectionCard(
              icon: Icons.person_search_outlined,
              title: '1. Information We Collect',
              content: [
                'Account Information: Name, phone number, and optional email address provided during authentication.',
                'Delivery Information: Recipient name, delivery address, pincode, landmark, and sender greetings/messages.',
                'Location Data: Precise or approximate foreground location used solely to streamline address selection and verify delivery availability.',
                'Payment Data: Payment transactions are processed securely through RBI-authorized payment gateways (Razorpay, UPI, Cards, NetBanking). We never store raw card numbers, CVVs, or bank passwords.',
                'Device & Usage Data: Device model, OS version, app performance logs, and push notification tokens to send order status updates.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSectionCard(
              icon: Icons.auto_graph_outlined,
              title: '2. How We Use Your Information',
              content: [
                'To process, fulfill, and deliver fresh flowers, bouquets, cakes, and gift orders.',
                'To send real-time order confirmation, preparation, dispatch, and delivery notifications.',
                'To provide customer support and resolve order grievances via WhatsApp or phone.',
                'To prevent fraudulent transactions and maintain platform security.',
                'To improve user interface and tailor personalized flower recommendations.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSectionCard(
              icon: Icons.lock_outline_rounded,
              title: '3. Data Security & Retention',
              content: [
                'We implement industry-standard 256-bit TLS/SSL encryption for all data in transit.',
                'Your data is securely stored on enterprise-grade Google Cloud / Firebase servers with strict access controls.',
                'We retain your personal data only as long as necessary to fulfill order services, comply with accounting and statutory tax obligations.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSectionCard(
              icon: Icons.share_location_outlined,
              title: '4. Third-Party Sharing',
              content: [
                'Delivery Partners: Recipient address and contact number are shared with verified logistics/delivery agents solely for physical order handoff.',
                'Payment Gateways: Razorpay Software Private Limited for secure payment processing under PCI-DSS compliance.',
                'Firebase / Cloud Infrastructure: For real-time database management and authentication.',
                'We NEVER sell, rent, or trade your personal information to third-party advertisers.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSectionCard(
              icon: Icons.delete_outline_rounded,
              title: '5. Your Rights & Account Deletion',
              content: [
                'You have the right to access, review, or update your profile data anytime in the app.',
                'You can permanently delete your account and all associated personal data directly from the "Delete Account" option in the My Account screen, or by visiting https://flowerstudiobypushpraj.com/delete-account.',
                'Upon account deletion, all personal identifiers, addresses, and order history associations are permanently purged from our active databases.',
              ],
            ),

            const SizedBox(height: 16),
            _buildSectionCard(
              icon: Icons.support_agent_outlined,
              title: '6. Grievance Officer & Contact',
              content: [
                'If you have any questions, concerns, or requests regarding this policy or data safety, please reach out to us:',
                'Brand: FlowerStudio by Pushpraj',
                'Email: support@flowerstudiobypushpraj.com',
                'Phone: +91 93354 01435',
                'Website: https://flowerstudiobypushpraj.com',
              ],
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                '© 2026 FlowerStudio by Pushpraj. All Rights Reserved.',
                style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required List<String> content,
  }) {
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
          Row(
            children: [
              Icon(icon, size: 20, color: oliveGreen),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...content.map(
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
