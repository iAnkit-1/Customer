import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/utils/auth_guard.dart';
import 'package:flower_studio/features/checkout/presentation/screens/my_orders_screen.dart';
import 'package:flower_studio/features/wholesale/presentation/screens/wholesale_screen.dart';
import 'package:flower_studio/core/widgets/login_bottom_sheet.dart';

import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/features/account/presentation/screens/about_us_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/settings_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/legal_policies_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/contact_support_screen.dart';

class AccountScreen extends StatefulWidget {
  final VoidCallback? onSwitchToReminders;

  const AccountScreen({super.key, this.onSwitchToReminders});

  @override
  State<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends State<AccountScreen> {
  bool _isLoggedIn = false;
  String _name = 'Guest User';
  String _email = 'Configure profile to get started';
  String _phone = '';
  String _address = 'No default address saved';
  String _currency = 'INR';
  bool _isLoading = true;

  // Exact Olive Green color from reference image
  static const Color oliveGreen = Color(0xFF667A33);

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final cartProvider = Provider.of<CartProvider>(context);
    if (cartProvider.isLoggedIn != _isLoggedIn) {
      _loadProfileData();
    }
  }

  Future<void> _loadProfileData() async {
    setState(() => _isLoading = true);
    try {
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final isLoggedIn = cartProvider.isLoggedIn;
      final prefs = await SharedPreferences.getInstance();

      if (isLoggedIn) {
        final phone = cartProvider.userPhone.isNotEmpty ? cartProvider.userPhone : prefs.getString('user_phone') ?? '';
        String name = cartProvider.userName.isNotEmpty ? cartProvider.userName : prefs.getString('user_name') ?? '';
        String email = cartProvider.userEmail.isNotEmpty ? cartProvider.userEmail : prefs.getString('user_email') ?? 'Configure profile';

        if (phone.isNotEmpty) {
          final liveProfile = await ApiService.getUserProfile(phone);
          if (liveProfile != null) {
            name = liveProfile['fullName'] ?? name;
            email = liveProfile['email'] ?? email;
          }
        }

        setState(() {
          _isLoggedIn = true;
          _name = name;
          _email = email;
          _phone = phone;
          _address = prefs.getString('user_address') ?? 'No default address saved';
          _currency = prefs.getString('user_currency') ?? 'INR';
        });
      } else {
        setState(() {
          _isLoggedIn = false;
          _name = 'Guest User';
          _email = 'Configure profile to get started';
          _phone = '';
        });
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _showLoginDialog() {
    AuthGuard.requireAuth(
      context,
      onAuthenticated: () {
        _loadProfileData();
      },
    );
  }

  Future<void> _logout() async {
    final messenger = ScaffoldMessenger.of(context);
    await Provider.of<CartProvider>(context, listen: false).logout();
    await ApiService.logoutUser();

    setState(() {
      _isLoggedIn = false;
      _name = 'Guest User';
      _email = 'Configure profile to get started';
      _phone = '';
    });

    messenger.showSnackBar(
      const SnackBar(
        content: Text('Logged out successfully'),
        backgroundColor: Colors.black87,
      ),
    );
  }

  void _showAddressDialog() {
    final formKey = GlobalKey<FormState>();
    final addressController = TextEditingController(text: _address == 'No default address saved' ? '' : _address);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text('Manage Saved Addresses'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: addressController,
              decoration: const InputDecoration(labelText: 'Default Delivery Address'),
              maxLines: 3,
              validator: (val) => val == null || val.trim().isEmpty ? 'Please enter an address' : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
            ),
            TextButton(
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final messenger = ScaffoldMessenger.of(context);
                  Navigator.pop(context);

                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('user_address', addressController.text.trim());
                  setState(() {
                    _address = addressController.text.trim();
                  });

                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Address saved!'),
                      backgroundColor: AppTheme.successColor,
                    ),
                  );
                }
              },
              child: const Text('Save', style: TextStyle(color: oliveGreen, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  void _showCurrencySheet() {
    final currencies = [
      {'code': 'INR', 'symbol': '₹', 'label': 'Indian Rupee (INR)'},
      {'code': 'USD', 'symbol': '\$', 'label': 'US Dollar (USD)'},
      {'code': 'AED', 'symbol': 'AED ', 'label': 'UAE Dirham (AED)'},
      {'code': 'GBP', 'symbol': '£', 'label': 'British Pound (GBP)'},
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Select Currency',
                style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
              ),
              const SizedBox(height: 12),
              ...currencies.map((curr) {
                final isSelected = curr['code'] == _currency;
                return ListTile(
                  title: Text(curr['label']!, style: const TextStyle(fontSize: 14)),
                  trailing: isSelected ? const Icon(Icons.check, color: oliveGreen) : null,
                  contentPadding: EdgeInsets.zero,
                  onTap: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.pop(context);
                    
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('user_currency', curr['code']!);
                    setState(() {
                      _currency = curr['code']!;
                    });
                    
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text('Currency switched to ${curr['code']}'),
                        backgroundColor: oliveGreen,
                      ),
                    );
                  },
                );
              }),
            ],
          ),
        );
      },
    );
  }

  void _launchWhatsAppSupport() async {
    final Uri whatsappUrl = Uri.parse("https://wa.me/919335401435?text=Hello%20Flower%20Studio!%20I%20have%20an%20enquiry.");
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(whatsappUrl);
      }
    } catch (e) {
      debugPrint('Could not launch WhatsApp support: $e');
    }
  }

  Widget _buildGridActionCard({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200, width: 1.0),
        ),
        child: Row(
          children: [
            Icon(icon, color: Colors.black87, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color: Colors.black87,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnquiryRow({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    String? trailingText,
  }) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Colors.grey.shade100,
            width: 0.8,
          ),
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          leading: Icon(icon, color: Colors.black87, size: 20),
          title: Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (trailingText != null) ...[
                Text(
                  trailingText,
                  style: TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
              ],
              Icon(Icons.chevron_right, color: Colors.grey.shade400, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7), // Light grey background like original image
      appBar: AppBar(
        title: Text(
          'My Account',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 18,
          ),
        ),
        backgroundColor: Colors.white,
        centerTitle: false,
        elevation: 0.5,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: oliveGreen))
          : SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 1. Top Promo Banner (Send Gifts Anywhere, Everywhere!)
                  Container(
                    height: 140,
                    width: double.infinity,
                    margin: const EdgeInsets.all(16),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Stack(
                        children: [
                          Image.network(
                            'https://images.unsplash.com/photo-1513201099705-a9746e1e201f?w=600&q=80',
                            fit: BoxFit.cover,
                            width: double.infinity,
                            height: double.infinity,
                            errorBuilder: (c, e, s) => Container(
                              color: const Color(0xFFFBC4D4),
                            ),
                          ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  Colors.white.withOpacity(0.9),
                                  Colors.white.withOpacity(0.1),
                                ],
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Send Gifts',
                                      style: GoogleFonts.inter(
                                        color: const Color(0xFFE05780),
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Anywhere, Everywhere!',
                                  style: GoogleFonts.inter(
                                    color: Colors.black87,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_outlined, size: 12, color: Colors.black54),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        'Cakes, Flowers, Gift Hampers,\nPersonalised Gifts & More',
                                        style: GoogleFonts.inter(
                                          color: Colors.black87,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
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

                  // User Info Header (if logged in)
                  if (_isLoggedIn)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFFF0F3),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.person, color: oliveGreen, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Hello, $_name!',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.black87,
                                  ),
                                ),
                                Text(
                                  _email,
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                                if (_phone.isNotEmpty)
                                  Text(
                                    _phone,
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade600,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                  // 2. Sign Up / Login Button (Olive green)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          if (_isLoggedIn) {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Confirm Logout'),
                                content: const Text('Are you sure you want to logout?'),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Cancel', style: TextStyle(color: AppTheme.textSecondary)),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _logout();
                                    },
                                    child: const Text('Logout', style: TextStyle(color: oliveGreen)),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            _showLoginDialog();
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: oliveGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          _isLoggedIn ? 'Logout' : 'Sign Up / Login',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 3. Grid of 4 actions (My Orders, Reminders, Chat With Us, Saved Addresses)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    child: GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 2.5,
                      children: [
                        _buildGridActionCard(
                          icon: Icons.local_shipping_outlined,
                          label: 'My Orders',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const MyOrdersScreen()),
                            );
                          },
                        ),
                        _buildGridActionCard(
                          icon: Icons.notifications_active_outlined,
                          label: 'Reminders',
                          onTap: () {
                            if (widget.onSwitchToReminders != null) {
                              widget.onSwitchToReminders!();
                            }
                          },
                        ),
                        _buildGridActionCard(
                          icon: Icons.chat_bubble_outline_rounded,
                          label: 'Chat With Us',
                          onTap: _launchWhatsAppSupport,
                        ),
                        _buildGridActionCard(
                          icon: Icons.location_on_outlined,
                          label: 'Saved Addresses',
                          onTap: _showAddressDialog,
                        ),
                      ],
                    ),
                  ),

                  // 4. fnpCash wallet tile
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200, width: 1.0),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: ListTile(
                        onTap: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('You have ₹200 coins! Use it for discount on checkout.'),
                              backgroundColor: Color(0xFFE05780),
                            ),
                          );
                        },
                        leading: const Icon(Icons.account_balance_wallet_outlined, color: Colors.black87),
                        title: Text(
                          'eCoins',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFF2D55), // Hot Red
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'New',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Icon(Icons.chevron_right, color: Colors.grey.shade400),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 5. Enquiries Section
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
                    child: Text(
                      'Enquiries',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  Container(
                    margin: const EdgeInsets.only(left: 16, right: 16, bottom: 32),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        _buildEnquiryRow(
                          icon: Icons.storefront_rounded,
                          title: 'Wholesale & B2B Inquiries',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const WholesaleScreen()),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.currency_rupee_rounded,
                          title: 'Currency: $_currency',
                          onTap: _showCurrencySheet,
                        ),
                        _buildEnquiryRow(
                          icon: Icons.celebration_outlined,
                          title: 'Birthday/ Wedding Decor',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const WholesaleScreen()),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.corporate_fare_outlined,
                          title: 'Corporate Gifts/ Bulk Orders',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const WholesaleScreen()),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.business_outlined,
                          title: 'Become A Partner',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Become A Partner'),
                                content: const Text(
                                  'Join our florist partner network! We deliver orders in 100+ cities. Connect via WhatsApp or Email to register your nursery or flower shop.',
                                  style: TextStyle(height: 1.4),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close', style: TextStyle(color: AppTheme.textSecondary)),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _launchWhatsAppSupport();
                                    },
                                    child: const Text('Connect WhatsApp', style: TextStyle(color: oliveGreen)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.storefront_outlined,
                          title: 'Start An Flower Studio Franchise',
                          onTap: () {
                            showDialog(
                              context: context,
                              builder: (context) => AlertDialog(
                                title: const Text('Franchise Opportunities'),
                                content: const Text(
                                  'Own and operate a physical Flower Studio boutique franchise in your city. Premium franchise package includes complete training, stock procurement, and branding templates.',
                                  style: TextStyle(height: 1.4),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(context),
                                    child: const Text('Close', style: TextStyle(color: AppTheme.textSecondary)),
                                  ),
                                  TextButton(
                                    onPressed: () {
                                      Navigator.pop(context);
                                      _launchWhatsAppSupport();
                                    },
                                    child: const Text('Enquire Now', style: TextStyle(color: oliveGreen)),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  // 6. Others Section
                  Padding(
                    padding: const EdgeInsets.only(left: 16, top: 16, bottom: 8),
                    child: Text(
                      'Others',
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ),

                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade200, width: 1.0),
                    ),
                    child: Column(
                      children: [
                        _buildEnquiryRow(
                          icon: Icons.info_outline_rounded,
                          title: 'About Us',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const AboutUsScreen()),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.settings_outlined,
                          title: 'Settings',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const SettingsScreen()),
                            ).then((_) => _loadProfileData());
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.policy_outlined,
                          title: 'Legal and Policies',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const LegalPoliciesScreen()),
                            );
                          },
                        ),
                        _buildEnquiryRow(
                          icon: Icons.support_agent_rounded,
                          title: 'Contacts',
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(builder: (context) => const ContactSupportScreen()),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),
                  Center(
                    child: Text(
                      'FlowerStudio by Pushpraj • v1.0.0',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        color: Colors.grey.shade500,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
    );
  }
}
