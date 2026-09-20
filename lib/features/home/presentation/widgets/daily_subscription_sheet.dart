import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class DailySubscriptionSheet extends StatefulWidget {
  final String? initialPlanId;

  const DailySubscriptionSheet({super.key, this.initialPlanId});

  static Future<void> show(BuildContext context, {String? planId}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DailySubscriptionSheet(initialPlanId: planId),
    );
  }

  @override
  State<DailySubscriptionSheet> createState() => _DailySubscriptionSheetState();
}

class _DailySubscriptionSheetState extends State<DailySubscriptionSheet> {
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
      'badge': 'Festive',
      'badgeColor': Color(0xFFE65100),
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
      'badge': 'Trial',
      'badgeColor': Color(0xFF0288D1),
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
      'badgeColor': Color(0xFF7B1FA2),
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
      'badge': 'Most Popular',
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
      'badgeColor': Color(0xFF2E7D32),
      'description': 'Worry-free 365 days daily puja flower delivery with premium festive specials, free festival garlands, and dedicated florist support.',
      'icon': Icons.workspace_premium_rounded,
    },
  ];

  final List<Map<String, dynamic>> _flowerMixes = [
    {
      'id': 'puja_classic',
      'name': 'Classic Puja & Mandir Mix',
      'desc': 'Marigold (Genda), Desi Red Roses, Hibiscus (Gudhal), Jasmine & Belpatra',
      'icon': Icons.temple_hindu_rounded,
    },
    {
      'id': 'fragrant_exotic',
      'name': 'Fragrant & Aromatherapy Mix',
      'desc': 'Mogra, Rajnigandha (Tuberose), Dutch Roses & Lavender Sprigs',
      'icon': Icons.spa_rounded,
    },
    {
      'id': 'home_decor',
      'name': 'Vase & Home Decor Blooms',
      'desc': 'Fresh stem Carnations, Lilies, Chrysanthemums & Eucalyptus greenery',
      'icon': Icons.yard_rounded,
    },
  ];

  final List<Map<String, String>> _deliverySlots = [
    {
      'id': 'slot_6_730',
      'time': '6:00 AM – 7:30 AM',
      'label': 'Early Morning (Best for Puja)',
    },
    {
      'id': 'slot_730_9',
      'time': '7:30 AM – 9:00 AM',
      'label': 'Morning Standard',
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedPlanId = widget.initialPlanId ?? 'monthly';
    _prefillUserInfo();
  }

  void _prefillUserInfo() async {
    // In future or via SharedPreferences
  }

  @override
  void dispose() {
    _addressController.dispose();
    _phoneController.dispose();
    _nameController.dispose();
    _specialNotesController.dispose();
    super.dispose();
  }

  Map<String, dynamic> get _currentPlan =>
      _plans.firstWhere((p) => p['id'] == _selectedPlanId, orElse: () => _plans[3]);

  Future<void> _pickStartDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime.now().add(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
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
    if (picked != null && picked != _startDate) {
      setState(() {
        _startDate = picked;
      });
    }
  }

  void _submitSubscription() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your full name.')),
      );
      return;
    }
    if (phone.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid 10-digit phone number.')),
      );
      return;
    }
    if (address.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your delivery address.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final plan = _currentPlan;
    final flowerMixObj = _flowerMixes.firstWhere((m) => m['id'] == _selectedFlowerMix);
    final slotObj = _deliverySlots.firstWhere((s) => s['id'] == _selectedDeliverySlot);
    final startDateStr = DateFormat('dd MMM yyyy').format(_startDate);

    try {
      // Save subscription request to Firestore
      final subscriptionData = {
        'type': 'daily_flowers_subscription',
        'planId': plan['id'],
        'planTitle': plan['title'],
        'duration': plan['duration'],
        'price': plan['price'],
        'flowerMix': flowerMixObj['name'],
        'deliverySlot': slotObj['time'],
        'startDate': startDateStr,
        'customerName': name,
        'customerPhone': phone,
        'deliveryAddress': address,
        'specialNotes': _specialNotesController.text.trim(),
        'status': 'pending_confirmation',
        'createdAt': FieldValue.serverTimestamp(),
      };

      try {
        await FirebaseFirestore.instance.collection('subscriptions').add(subscriptionData);
      } catch (e) {
        debugPrint('Firestore subscription logging error: $e');
      }

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        Navigator.pop(context);

        // Show Success Confirmation Modal
        _showSuccessDialog(plan, flowerMixObj, slotObj, startDateStr, name, phone, address);
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission notice: $err')),
        );
      }
    }
  }

  void _showSuccessDialog(
    Map<String, dynamic> plan,
    Map<String, dynamic> mix,
    Map<String, String> slot,
    String startDate,
    String name,
    String phone,
    String address,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.secondaryColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppTheme.secondaryColor, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Subscription Requested!',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Thank you, $name! We have received your daily flower subscription request for:',
                style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.lightPinkBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accentPink),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🌸 ${plan['title']} (${plan['duration']})',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                    ),
                    const SizedBox(height: 4),
                    Text('💰 Price: ₹${plan['price']} (Special Subscription Rate)', style: GoogleFonts.inter(fontSize: 12)),
                    Text('🌺 Mix: ${mix['name']}', style: GoogleFonts.inter(fontSize: 12)),
                    Text('⏰ Slot: ${slot['time']}', style: GoogleFonts.inter(fontSize: 12)),
                    Text('📅 Start Date: $startDate', style: GoogleFonts.inter(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Our subscription coordinator will contact you on $phone to confirm and arrange your first morning delivery box.',
                style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textPrimary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Done', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final msg = Uri.encodeComponent(
                'Hello Flower Studio! I just submitted a Daily Flower Subscription request:\n'
                '• Plan: ${plan['title']} (${plan['duration']})\n'
                '• Price: ₹${plan['price']}\n'
                '• Mix: ${mix['name']}\n'
                '• Delivery Slot: ${slot['time']}\n'
                '• Starting Date: $startDate\n'
                '• Customer: $name ($phone)\n'
                '• Address: $address\n\n'
                'Please confirm my subscription schedule!',
              );
              final whatsappUrl = Uri.parse('https://wa.me/919999999999?text=$msg');
              if (await canLaunchUrl(whatsappUrl)) {
                await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: Text('Chat on WhatsApp', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFF758C), Color(0xFFFF7EB3)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.autorenew_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Flower Subscription',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Fresh devotional & home blooms every morning',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 20),

          // Scrollable Form
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step 1: Select Subscription Duration
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 1',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Choose Subscription Plan',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Plan Cards
                  ..._plans.map((plan) {
                    final isSelected = _selectedPlanId == plan['id'];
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
                          color: isSelected ? AppTheme.lightPinkBackground : Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
                            width: isSelected ? 1.8 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: isSelected
                                  ? AppTheme.primaryColor.withOpacity(0.08)
                                  : Colors.black.withOpacity(0.02),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppTheme.primaryColor
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                plan['icon'] as IconData,
                                color: isSelected ? Colors.white : Colors.grey.shade600,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          plan['title'],
                                          style: GoogleFonts.inter(
                                            fontSize: 14,
                                            fontWeight: FontWeight.bold,
                                            color: isSelected
                                                ? AppTheme.primaryColor
                                                : AppTheme.textPrimary,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: (plan['badgeColor'] as Color).withOpacity(0.12),
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          plan['badge'],
                                          style: GoogleFonts.inter(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color: plan['badgeColor'] as Color,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    plan['description'],
                                    style: GoogleFonts.inter(
                                      fontSize: 11.5,
                                      color: AppTheme.textSecondary,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    children: [
                                      Text(
                                        '₹${plan['price']}',
                                        style: GoogleFonts.inter(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w900,
                                          color: AppTheme.primaryColor,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        '₹${plan['originalPrice']}',
                                        style: GoogleFonts.inter(
                                          fontSize: 12,
                                          color: Colors.grey.shade400,
                                          decoration: TextDecoration.lineThrough,
                                        ),
                                      ),
                                      const Spacer(),
                                      Text(
                                        '(${plan['duration']})',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppTheme.textSecondary,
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
                    );
                  }),

                  const SizedBox(height: 16),

                  // Step 2: Flower Variety Preference
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 2',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Select Flower Variety',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  ..._flowerMixes.map((mix) {
                    final isSelected = _selectedFlowerMix == mix['id'];
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedFlowerMix = mix['id'];
                        });
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFF9FBF9) : Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF2E7D32) : AppTheme.borderColor,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              mix['icon'] as IconData,
                              color: isSelected ? const Color(0xFF2E7D32) : Colors.grey.shade500,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    mix['name'],
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: isSelected ? const Color(0xFF2E7D32) : AppTheme.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    mix['desc'],
                                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Radio<String>(
                              value: mix['id'],
                              groupValue: _selectedFlowerMix,
                              activeColor: const Color(0xFF2E7D32),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedFlowerMix = val);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Step 3: Delivery Slot & Start Date
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 3',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Delivery Schedule & Address',
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Start Date Picker Tile
                  GestureDetector(
                    onTap: _pickStartDate,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.event_available_rounded, color: AppTheme.primaryColor, size: 22),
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
                                  style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            'Change',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Delivery Slot Selector
                  Text(
                    'Morning Delivery Slot',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: _deliverySlots.map((slot) {
                      final isSelected = _selectedDeliverySlot == slot['id'];
                      return Expanded(
                        child: GestureDetector(
                          onTap: () {
                            setState(() => _selectedDeliverySlot = slot['id']!);
                          },
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                            decoration: BoxDecoration(
                              color: isSelected ? AppTheme.lightPinkBackground : Colors.white,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
                                width: isSelected ? 1.5 : 1.0,
                              ),
                            ),
                            child: Column(
                              children: [
                                Text(
                                  slot['time']!,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  slot['label']!,
                                  style: GoogleFonts.inter(
                                    fontSize: 9.5,
                                    color: AppTheme.textSecondary,
                                  ),
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // Name & Contact Inputs
                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Full Name *',
                      hintText: 'Enter recipient / your name',
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'Mobile Number *',
                      hintText: '10-digit WhatsApp phone number',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _addressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Delivery Address & Flat/House No. *',
                      hintText: 'Complete home or temple address with landmark',
                      prefixIcon: const Icon(Icons.home_outlined, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _specialNotesController,
                    decoration: InputDecoration(
                      labelText: 'Any Special Instructions (Optional)',
                      hintText: 'e.g. Please leave flowers in door basket',
                      prefixIcon: const Icon(Icons.notes_rounded, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Subscription Guarantee Perks
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6FBF6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFD4EDDA)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildPerkItem(Icons.pause_circle_outline_rounded, 'Pause Anytime'),
                        _buildPerkItem(Icons.eco_outlined, '100% Farm Fresh'),
                        _buildPerkItem(Icons.delivery_dining_outlined, 'Zero Delivery Fee'),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Subscribe Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitSubscription,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 3,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Text(
                              'START ${_currentPlan['duration'].toUpperCase()} SUBSCRIPTION • ₹${_currentPlan['price']}',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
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

  Widget _buildPerkItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: const Color(0xFF2E7D32), size: 16),
        const SizedBox(width: 4),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF1B5E20),
          ),
        ),
      ],
    );
  }
}
