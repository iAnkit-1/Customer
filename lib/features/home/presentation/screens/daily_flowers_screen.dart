import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';

class DailyFlowersScreen extends StatefulWidget {
  final String? initialPlanId;

  const DailyFlowersScreen({super.key, this.initialPlanId});

  static Future<void> open(BuildContext context, {String? planId}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DailyFlowersScreen(initialPlanId: planId),
      ),
    );
  }

  @override
  State<DailyFlowersScreen> createState() => _DailyFlowersScreenState();
}

class _DailyFlowersScreenState extends State<DailyFlowersScreen> {
  late String _selectedPlanId;
  String _selectedFlowerMix = 'puja_classic';
  String _selectedDeliverySlot = 'slot_6_730';
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));

  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _nameController = TextEditingController();
  final _specialNotesController = TextEditingController();

  bool _isSubmitting = false;

  final List<Map<String, dynamic>> _plans = [
    {
      'id': 'navratri',
      'title': 'Navratri & Festival Special',
      'duration': '9 Days Special',
      'daysCount': 9,
      'price': 499,
      'originalPrice': 799,
      'badge': 'Festive Special',
      'badgeColor': const Color(0xFFE65100),
      'description': 'Sacred Mata Rani Puja flowers (Hibiscus, Lotus, Marigold, Roses, Belpatra & Durva) delivered fresh daily for 9 days.',
      'icon': Icons.flare_rounded,
    },
    {
      'id': 'weekly',
      'title': 'Weekly Starter Plan',
      'duration': '7 Days',
      'daysCount': 7,
      'price': 349,
      'originalPrice': 550,
      'badge': 'Trial Pack',
      'badgeColor': const Color(0xFF0288D1),
      'description': 'Daily fresh mix flowers pack delivered at your doorstep every morning for 7 days.',
      'icon': Icons.calendar_view_week_rounded,
    },
    {
      'id': '15days',
      'title': '15 Days Fortnight Pack',
      'duration': '15 Days',
      'daysCount': 15,
      'price': 699,
      'originalPrice': 1100,
      'badge': 'Popular',
      'badgeColor': const Color(0xFF7B1FA2),
      'description': 'Convenient two-week subscription with daily fresh devotional and fragrance blooms.',
      'icon': Icons.date_range_rounded,
    },
    {
      'id': 'monthly',
      'title': 'Monthly Divine Plan',
      'duration': '30 Days',
      'daysCount': 30,
      'price': 1299,
      'originalPrice': 2200,
      'badge': 'Best Value',
      'badgeColor': AppTheme.primaryColor,
      'description': 'Best value daily flower box with variety of fresh puja flowers, garlands on Tuesdays/Fridays & doorstep 6:00 AM delivery.',
      'icon': Icons.stars_rounded,
    },
    {
      'id': 'yearly',
      'title': 'Annual VIP Devotional Plan',
      'duration': '365 Days',
      'daysCount': 365,
      'price': 13999,
      'originalPrice': 24000,
      'badge': 'Save 45%',
      'badgeColor': const Color(0xFF2E7D32),
      'description': 'Worry-free 365 days daily puja flower delivery with premium festive specials, free festival garlands, and dedicated florist support.',
      'icon': Icons.workspace_premium_rounded,
    },
  ];

  final List<Map<String, String>> _flowerMixes = [
    {
      'id': 'puja_classic',
      'title': 'Daily Mandir Puja Classic',
      'subtitle': 'Marigold (Genda), Desi Roses, Belpatra & Durva grass for daily rituals',
    },
    {
      'id': 'aromatic',
      'title': 'Aromatic & Fragrance Mix',
      'subtitle': 'Mogra, Jasmine, Tuberose (Rajnigandha) & Exotic scented petals',
    },
    {
      'id': 'deity_special',
      'title': 'Lotus & Devotional Exotics',
      'subtitle': 'Pink Lotus, Red Hibiscus, Orchids & Holy Basil (Tulsi leaves)',
    },
    {
      'id': 'all_round',
      'title': 'All-in-One Home Harmony',
      'subtitle': 'Fresh Puja flowers + Beautiful tabletop vase mini-bunch for living room',
    },
  ];

  final List<Map<String, String>> _deliverySlots = [
    {
      'id': 'slot_6_730',
      'title': 'Early Morning (6:00 AM – 7:30 AM)',
      'subtitle': 'Ideal for morning Snan & sunrise puja rituals',
    },
    {
      'id': 'slot_730_9',
      'title': 'Standard Morning (7:30 AM – 9:00 AM)',
      'subtitle': 'Fresh delivery before regular home puja hours',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedPlanId = widget.initialPlanId ?? 'monthly';
    if (!_plans.any((p) => p['id'] == _selectedPlanId)) {
      _selectedPlanId = 'monthly';
    }
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    _specialNotesController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _activePlan {
    return _plans.firstWhere((p) => p['id'] == _selectedPlanId, orElse: () => _plans[3]);
  }

  Future<void> _submitSubscription() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    if (phone.isEmpty || address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please fill in your Phone Number and Delivery Address.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    final plan = _activePlan;
    final flowerMixName = _flowerMixes.firstWhere((m) => m['id'] == _selectedFlowerMix)['title'];
    final slotName = _deliverySlots.firstWhere((s) => s['id'] == _selectedDeliverySlot)['title'];
    final formattedStartDate = DateFormat('dd MMM yyyy').format(_startDate);

    final msg = '''🌸 *NEW DAILY FLOWER SUBSCRIPTION REQUEST* 🌸
━━━━━━━━━━━━━━━━━━━━
📦 *Plan:* ${plan['title']} (${plan['duration']})
💰 *Amount:* ₹${plan['price']} (MRP: ₹${plan['originalPrice']})
🌺 *Flower Mix:* $flowerMixName
⏰ *Morning Slot:* $slotName
📅 *Start Date:* $formattedStartDate
━━━━━━━━━━━━━━━━━━━━
👤 *Customer Name:* ${name.isNotEmpty ? name : 'Valued Customer'}
📱 *Phone:* $phone
📍 *Delivery Address:* $address
${_specialNotesController.text.trim().isNotEmpty ? '📝 *Special Notes:* ${_specialNotesController.text.trim()}\n' : ''}━━━━━━━━━━━━━━━━━━━━
_Initiated via Flower Studio App - Tricity Express Delivery_''';

    final whatsappUrl = Uri.parse('https://wa.me/919876543210?text=${Uri.encodeComponent(msg)}');

    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(whatsappUrl, mode: LaunchMode.platformDefault);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Subscription booking initiated! Our florist team is connecting with you.',
              style: GoogleFonts.inter(fontWeight: FontWeight.bold),
            ),
            backgroundColor: const Color(0xFF2E7D32),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open WhatsApp: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final activePlan = _activePlan;
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9FB),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Daily Flowers Subscription',
              style: GoogleFonts.inter(
                fontSize: 16.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),
            Text(
              'Fresh morning puja & fragrant blooms at your doorstep',
              style: GoogleFonts.inter(
                fontSize: 11,
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          // Shopping Cart with Live Badge
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.shopping_cart_outlined, color: AppTheme.textPrimary, size: 24),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => const CartScreen()),
                      );
                    },
                  ),
                  if (cartProvider.items.isNotEmpty)
                    Positioned(
                      right: 4,
                      bottom: 8,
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
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hero Header Banner
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFFFFF0F5),
                          const Color(0xFFFFF8E7),
                          Colors.white,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.accentPink.withValues(alpha: 0.3)),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_florist_rounded,
                            color: AppTheme.primaryColor,
                            size: 26,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sacred Morning Blooms Delivery',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Hand-sorted farm-fresh lotus, marigold, roses & sacred offerings delivered at 6:00 AM daily.',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: AppTheme.textSecondary,
                                  height: 1.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 1. SELECT SUBSCRIPTION PLAN
                  Text(
                    '1. Choose Subscription Plan',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ..._plans.map((plan) {
                    final isSelected = _selectedPlanId == plan['id'];
                    final badgeColor = plan['badgeColor'] as Color;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedPlanId = plan['id'];
                        });
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFF7F9) : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200,
                            width: isSelected ? 2.0 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.02),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  plan['icon'] as IconData,
                                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade700,
                                  size: 22,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    plan['title'],
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                                    ),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    plan['badge'],
                                    style: GoogleFonts.inter(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              plan['description'],
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                color: AppTheme.textSecondary,
                                height: 1.3,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      '₹${plan['price']}',
                                      style: GoogleFonts.inter(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '₹${plan['originalPrice']}',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        decoration: TextDecoration.lineThrough,
                                        color: AppTheme.textSecondary,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '(${plan['duration']})',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF2E7D32),
                                      ),
                                    ),
                                  ],
                                ),
                                Icon(
                                  isSelected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
                                  size: 20,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // 2. FLOWER MIX SELECTION
                  Text(
                    '2. Select Flower Variety Mix',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ..._flowerMixes.map((mix) {
                    final isSelected = _selectedFlowerMix == mix['id'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedFlowerMix = mix['id']!),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFF7F9) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mix['title']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    mix['subtitle']!,
                                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // 3. MORNING DELIVERY SLOT & START DATE
                  Text(
                    '3. Morning Slot & Start Date',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  ..._deliverySlots.map((slot) {
                    final isSelected = _selectedDeliverySlot == slot['id'];
                    return GestureDetector(
                      onTap: () => setState(() => _selectedDeliverySlot = slot['id']!),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFF7F9) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade200,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.alarm_rounded,
                              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade600,
                              size: 18,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    slot['title']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    slot['subtitle']!,
                                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected ? Icons.check_circle_rounded : Icons.circle_outlined,
                              color: isSelected ? AppTheme.primaryColor : Colors.grey.shade400,
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 10),

                  // Start Date Picker Card
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _startDate,
                        firstDate: DateTime.now().add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 60)),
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
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_month_rounded, color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'First Delivery Date',
                                  style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                                ),
                                Text(
                                  DateFormat('EEEE, dd MMMM yyyy').format(_startDate),
                                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'CHANGE',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 4. DELIVERY DETAILS
                  Text(
                    '4. Your Delivery Details',
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      hintText: 'Full Name',
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      hintText: 'WhatsApp / Mobile Number *',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      hintText: 'Delivery Address (Flat / House / Sector / City) *',
                      prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),

                  TextField(
                    controller: _specialNotesController,
                    decoration: InputDecoration(
                      hintText: 'Special Notes / Mandir preferences (Optional)',
                      prefixIcon: const Icon(Icons.edit_note_rounded, size: 20),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // STICKY BOTTOM BAR
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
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
                            '₹${activePlan['price']}',
                            style: GoogleFonts.inter(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '(${activePlan['duration']})',
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitSubscription,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.bolt_rounded, size: 18),
                                const SizedBox(width: 4),
                                Text(
                                  'SUBSCRIBE NOW',
                                  style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold),
                                ),
                              ],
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
