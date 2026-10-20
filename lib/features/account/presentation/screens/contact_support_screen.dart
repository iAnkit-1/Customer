import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class ContactSupportScreen extends StatefulWidget {
  const ContactSupportScreen({super.key});

  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  static const Color oliveGreen = Color(0xFF667A33);

  void _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(url);
      }
    } catch (e) {
      debugPrint('Could not launch URL: $e');
    }
  }

  void _launchWhatsApp() {
    _launchUrl("https://wa.me/919335401435?text=Hello%20Flower%20Studio!%20I%20need%20assistance%20with%20my%20order.");
  }

  void _launchPhone() {
    _launchUrl("tel:+919335401435");
  }

  void _launchEmail() {
    _launchUrl("mailto:flowerstudiobypushpraj@gmail.com?subject=Customer%20Support%20Enquiry");
  }

  void _launchWebsite() {
    _launchUrl("https://flowerstudiobypushpraj.com");
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        title: Text(
          'Contact & Support',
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
            // Top Hero Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667A33), Color(0xFF4A5C22)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: oliveGreen.withValues(alpha: 0.25),
                    blurRadius: 12,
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
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.headset_mic_rounded, color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'We\'re Here To Help!',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Have an inquiry about your bouquet, customization, or corporate delivery? Reach our dedicated support team directly.',
                    style: GoogleFonts.inter(fontSize: 13, height: 1.45, color: Colors.white.withValues(alpha: 0.9)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Text(
              'Direct Channels',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            _buildContactTile(
              icon: Icons.chat_rounded,
              iconBgColor: const Color(0xFF25D366),
              title: 'WhatsApp Chat',
              subtitle: '+91 93354 01435 • Active Support',
              actionLabel: 'Chat Now',
              onTap: _launchWhatsApp,
            ),
            const SizedBox(height: 12),

            _buildContactTile(
              icon: Icons.phone_in_talk_rounded,
              iconBgColor: const Color(0xFF007AFF),
              title: 'Customer Care Call',
              subtitle: '+91 93354 01435 (9:00 AM - 05:00 PM IST)',
              actionLabel: 'Call Us',
              onTap: _launchPhone,
            ),
            const SizedBox(height: 12),

            _buildContactTile(
              icon: Icons.email_rounded,
              iconBgColor: const Color(0xFFFF9500),
              title: 'Official Email',
              subtitle: 'flowerstudiobypushpraj@gmail.com',
              actionLabel: 'Send Mail',
              onTap: _launchEmail,
            ),
            const SizedBox(height: 12),

            _buildContactTile(
              icon: Icons.language_rounded,
              iconBgColor: oliveGreen,
              title: 'Official Website',
              subtitle: 'https://flowerstudiobypushpraj.com',
              actionLabel: 'Visit',
              onTap: _launchWebsite,
            ),

            const SizedBox(height: 28),
            Text(
              'Frequently Asked Questions',
              style: GoogleFonts.inter(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 12),

            _buildFaqTile(
              question: 'How can I track my flower/cake order?',
              answer: 'Go to the "My Orders" tab under My Account. Tap on any active order to view live preparation status, assigned delivery executive, and dispatch timestamps.',
            ),
            _buildFaqTile(
              question: 'Can I add a personalized greeting message?',
              answer: 'Yes! During checkout, you can enter recipient name and custom greeting card text that our florists will handwrite on an elegant Flower Studio message card.',
            ),
            _buildFaqTile(
              question: 'Do you deliver at Midnight or specific time slots?',
              answer: 'Yes, we provide standard daytime slots, fixed time slots, and premium midnight delivery across all serviceable pincodes.',
            ),
            _buildFaqTile(
              question: 'How do I cancel or modify my delivery date/address?',
              answer: 'Connect with our customer support on WhatsApp at +91 93354 01435 with your Order ID before the floral arrangement is dispatched.',
            ),

            const SizedBox(height: 24),
            Center(
              child: Text(
                'Flower Studio by Pushpraj • Premium Florals & Gifts',
                style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildContactTile({
    required IconData icon,
    required Color iconBgColor,
    required String title,
    required String subtitle,
    required String actionLabel,
    required VoidCallback onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconBgColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: iconBgColor, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: oliveGreen.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(
                      color: oliveGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFaqTile({required String question, required String answer}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: Colors.grey.shade200),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          childrenPadding: const EdgeInsets.only(left: 16, right: 16, bottom: 14),
          title: Text(
            question,
            style: GoogleFonts.inter(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          iconColor: oliveGreen,
          collapsedIconColor: Colors.grey.shade500,
          children: [
            Text(
              answer,
              style: GoogleFonts.inter(
                fontSize: 13,
                height: 1.45,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
