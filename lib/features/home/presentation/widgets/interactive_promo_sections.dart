import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/home/presentation/widgets/daily_subscription_sheet.dart';
import 'package:flower_studio/features/home/presentation/widgets/custom_order_sheet.dart';

class DailyFlowersInteractiveSection extends StatefulWidget {
  const DailyFlowersInteractiveSection({super.key});

  @override
  State<DailyFlowersInteractiveSection> createState() => _DailyFlowersInteractiveSectionState();
}

class _DailyFlowersInteractiveSectionState extends State<DailyFlowersInteractiveSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _pulseAnimation;
  int _selectedPlanIndex = 3; // Default to Monthly

  final List<Map<String, dynamic>> _quickPlans = [
    {
      'id': 'navratri',
      'label': '🪔 Navratri (9 Days)',
      'price': '₹499',
      'tag': 'Festive',
      'color': Color(0xFFE65100),
    },
    {
      'id': 'weekly',
      'label': '📅 Weekly (7 Days)',
      'price': '₹349',
      'tag': 'Trial',
      'color': Color(0xFF0288D1),
    },
    {
      'id': '15days',
      'label': '✨ 15 Days Pack',
      'price': '₹699',
      'tag': 'Value',
      'color': Color(0xFF7B1FA2),
    },
    {
      'id': 'monthly',
      'label': '⭐ Monthly (30 Days)',
      'price': '₹1,299',
      'tag': 'Popular',
      'color': AppTheme.primaryColor,
    },
    {
      'id': 'yearly',
      'label': '👑 Yearly (365 Days)',
      'price': '₹13,999',
      'tag': 'Save 45%',
      'color': Color(0xFF2E7D32),
    },
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final activePlan = _quickPlans[_selectedPlanIndex];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFFFF3E0), // Warm festive peach
            Color(0xFFFFEBEE), // Soft floral blush
            Color(0xFFF3E5F5), // Subtle lavender tint
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFFFCC80).withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFE65100).withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Animated Badge & Icon
          Row(
            children: [
              ScaleTransition(
                scale: _pulseAnimation,
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE65100),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE65100).withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: const Icon(Icons.autorenew_rounded, color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'DAILY FLOWERS',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: const Color(0xFFBF360C),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE65100),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'SUBSCRIPTION',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Fresh Mandir & Decor Blooms by 6:00 AM Daily',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Tagline & Value Props
          Text(
            'Never worry about morning puja flowers again. Choose a flexible plan for festivals or daily rituals:',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 12),

          // Interactive Horizontal Plan Selector
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _quickPlans.asMap().entries.map((entry) {
                final idx = entry.key;
                final plan = entry.value;
                final isSelected = _selectedPlanIndex == idx;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedPlanIndex = idx;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : Colors.white.withOpacity(0.6),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? (plan['color'] as Color) : Colors.transparent,
                        width: isSelected ? 2 : 1,
                      ),
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: (plan['color'] as Color).withOpacity(0.18),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ]
                          : [],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              plan['label'],
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                                color: isSelected ? (plan['color'] as Color) : AppTheme.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: (plan['color'] as Color).withOpacity(0.12),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                plan['tag'],
                                style: GoogleFonts.inter(
                                  fontSize: 8.5,
                                  fontWeight: FontWeight.bold,
                                  color: plan['color'] as Color,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          plan['price'],
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: isSelected ? (plan['color'] as Color) : AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 14),

          // Features Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildFeatureBadge(Icons.access_time_filled_rounded, '6:00 AM Delivery'),
              _buildFeatureBadge(Icons.pause_circle_filled_rounded, 'Pause Anytime'),
              _buildFeatureBadge(Icons.local_shipping_rounded, 'Free Doorstep Drop'),
            ],
          ),

          const SizedBox(height: 16),

          // Action CTA Button
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () {
                DailySubscriptionSheet.show(context, planId: activePlan['id']);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE65100),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'SUBSCRIBE ${activePlan['label'].split('(')[0].trim().toUpperCase()} • ${activePlan['price']}',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward_rounded, size: 18),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFeatureBadge(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: const Color(0xFFE65100)),
        const SizedBox(width: 4),
        Text(
          text,
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: const Color(0xFF4E342E),
          ),
        ),
      ],
    );
  }
}

class CustomOrdersInteractiveSection extends StatefulWidget {
  const CustomOrdersInteractiveSection({super.key});

  @override
  State<CustomOrdersInteractiveSection> createState() => _CustomOrdersInteractiveSectionState();
}

class _CustomOrdersInteractiveSectionState extends State<CustomOrdersInteractiveSection>
    with SingleTickerProviderStateMixin {
  late AnimationController _sparkleController;

  final List<String> _popularStyles = [
    'Haldi Floral Jewellery',
    'Custom Box Hampers',
    'Stage / Car Flower Decor',
    'Bespoke Rose Bouquets',
    'Cake + Bloom Combos',
  ];

  @override
  void initState() {
    super.initState();
    _sparkleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _sparkleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFFEDE7F6), // Deep soft violet
            Color(0xFFE8EAF6), // Indigo mist
            Color(0xFFFCE4EC), // Pastel Rose
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFB39DDB).withOpacity(0.8), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF6A11CB).withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row with Bespoke Tag
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF6A11CB).withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          'CUSTOM & BESPOKE',
                          style: GoogleFonts.inter(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                            color: const Color(0xFF4A148C),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF6A11CB),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            'MADE FOR YOU',
                            style: GoogleFonts.inter(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Upload Images & Get Tailored Floral Creations',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Text(
            'Have a special Pinterest idea, wedding moodboard, or custom budget? Upload your reference images and our floral stylists will craft it to perfection!',
            style: GoogleFonts.inter(
              fontSize: 12,
              color: AppTheme.textSecondary,
              height: 1.35,
            ),
          ),

          const SizedBox(height: 12),

          // Visual Highlights Row (Photo Upload • Exact Budget • Delivery Time)
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.7),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildOrderStep(Icons.add_photo_alternate_rounded, 'Upload Photos'),
                const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Colors.grey),
                _buildOrderStep(Icons.currency_rupee_rounded, 'Set Your Budget'),
                const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: Colors.grey),
                _buildOrderStep(Icons.local_shipping_rounded, 'Doorstep Delivery'),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // Quick Preset Occasion Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _popularStyles.map((style) {
                return GestureDetector(
                  onTap: () {
                    CustomOrderSheet.show(context, category: style);
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFD1C4E9)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.spa_outlined, size: 12, color: Color(0xFF6A11CB)),
                        const SizedBox(width: 4),
                        Text(
                          style,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFF4A148C),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 16),

          // Action CTA Buttons
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      CustomOrderSheet.show(context);
                    },
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(
                      'UPLOAD & CUSTOMIZE',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF6A11CB),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderStep(IconData icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: const Color(0xFF6A11CB)),
        const SizedBox(height: 2),
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppTheme.textPrimary,
          ),
        ),
      ],
    );
  }
}
