import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/products/presentation/widgets/product_card.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/products/presentation/screens/product_list_screen.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/account_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/favorites_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/featured_items_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/best_sellers_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/premium_items_screen.dart';
import 'package:flower_studio/features/home/presentation/screens/daily_flowers_screen.dart';
import 'package:flower_studio/features/home/presentation/screens/custom_orders_screen.dart';
import 'package:flower_studio/core/services/pincode_service.dart';
import 'package:flower_studio/core/services/location_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  int _activeBannerIndex = 0;
  Timer? _bannerTimer;

  final List<Map<String, String>> _categories = [
    {
      'id': 'flower',
      'name': 'Flowers',
      'image': 'assets/categories/flower.webp',
    },
    {
      'id': 'hamper',
      'name': 'Hampers',
      'image': 'assets/categories/hamper.webp',
    },
    {
      'id': 'plants',
      'name': 'Plants',
      'image': 'assets/categories/plant.webp',
    },
    {
      'id': 'cake',
      'name': 'Cakes',
      'image': 'assets/categories/cake.jpg',
    },
    {
      'id': 'jewellery',
      'name': 'Floral Jewellery',
      'image': 'assets/categories/jewellery.webp',
    },
    {
      'id': 'gift',
      'name': 'Gifts',
      'image': 'assets/categories/gift.webp',
    },
    {
      'id': 'combo pack',
      'name': 'Combo Pack',
      'image': 'assets/categories/combo.webp',
    },
    {
      'id': 'party specials',
      'name': 'Party Specials',
      'image': 'assets/categories/party_specials.webp',
    },
    {
      'id': 'pooja',
      'name': 'Pooja Flowers',
      'image': 'assets/categories/pooja_flower.jpg',
    },
    {
      'id': 'daily',
      'name': 'Daily Flowers',
      'image': 'assets/categories/daily_flower.png',
    },
    {
      'id': 'custom',
      'name': 'Custom Orders',
      'image': 'assets/categories/custom_order.webp',
    },
  ];

  final List<Map<String, String>> _banners = [
    {
      'title': 'Luxury Hampers',
      'highlight': 'Curated Gifts',
      'subtitle': 'Chocolates, Cakes & Blooms',
      'image': 'assets/categories/hamper.webp',
      'category': 'hamper',
      'categoryDisplayName': 'Luxury Hampers',
      'buttonText': 'SHOP NOW',
    },
    {
      'title': 'Grand Festive Celebrations',
      'highlight': 'Sparkle & Joy',
      'subtitle': 'Handcrafted Garlands & Festive Specials',
      'image': 'assets/categories/gift.webp',
      'category': 'All',
      'categoryDisplayName': 'Festive Specials',
      'buttonText': 'SHOP FESTIVE',
    },
    {
      'title': 'Make Every Moment',
      'highlight': 'Extra Special',
      'subtitle': 'With Fresh Luxury Flowers',
      'image': 'assets/categories/flower.webp',
      'category': 'flower',
      'categoryDisplayName': 'Fresh Flowers',
      'buttonText': 'ORDER NOW',
    },
    {
      'title': 'Midnight Delivery',
      'highlight': 'Surprise Them',
      'subtitle': 'Delivered at 12:00 AM sharp',
      'image': 'assets/categories/daily_flower.png',
      'category': 'All',
      'categoryDisplayName': 'Midnight Specials',
      'buttonText': 'ORDER NOW',
    },
  ];

  List<Product>? _realDbProducts;
  bool _isLoadingProducts = true;

  bool _hasPromptedLocation = false;

  @override
  void initState() {
    super.initState();
    _startAutoBannerScroll();
    _initLocationAndPincode();
    _initProducts();
  }

  void _startAutoBannerScroll() {
    _bannerTimer?.cancel();
    _bannerTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (_pageController.hasClients && _banners.isNotEmpty) {
        final nextPage = (_activeBannerIndex + 1) % _banners.length;
        _pageController.animateToPage(
          nextPage,
          duration: const Duration(milliseconds: 650),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initLocationAndPincode() async {
    await PincodeService.initialize();
    if (mounted && !_hasPromptedLocation) {
      final pin = PincodeService.savedPincode;
      if (pin == null || pin.trim().isEmpty) {
        _hasPromptedLocation = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && (PincodeService.savedPincode == null || PincodeService.savedPincode!.trim().isEmpty)) {
            _showPincodeBottomSheet(context);
          }
        });
      }
    }
  }

  void _showPincodeBottomSheet(BuildContext context) {
    final currentPin = PincodeService.savedPincode ?? '';
    final controller = TextEditingController(text: currentPin);
    String? statusMessage;
    bool? isAvailable;
    bool isGpsLoading = false;
    bool showManualInput = currentPin.isNotEmpty;
    bool isLocationDisabled = false;

    if (currentPin.length == 6) {
      isAvailable = PincodeService.isDeliveryAvailableSync(currentPin);
      final loc = PincodeService.getPincodeLocationInfoSync(currentPin);
      statusMessage = isAvailable
          ? (loc != null ? '✓ Deliverable to $loc' : '✓ Deliverable to $currentPin')
          : 'Delivery not available for this pincode yet';
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (sheetContext, setModalState) {
            void checkPin(String val) {
              final clean = val.trim().replaceAll(RegExp(r'\D'), '');
              if (clean.length == 6) {
                final available = PincodeService.isDeliveryAvailableSync(clean);
                final loc = PincodeService.getPincodeLocationInfoSync(clean);
                setModalState(() {
                  isAvailable = available;
                  statusMessage = available
                      ? (loc != null ? '✓ Deliverable to $loc' : '✓ Delivery available in Tricity region')
                      : 'Sorry, delivery is currently not available to $clean.';
                });
              } else {
                setModalState(() {
                  isAvailable = null;
                  statusMessage = null;
                });
              }
            }

            Future<void> onUseCurrentLocation() async {
              setModalState(() {
                isGpsLoading = true;
              });

              try {
                final locationData = await LocationService.fetchCurrentLocationAndAddress();
                final pin = locationData.pincode.trim().replaceAll(RegExp(r'\D'), '');

                if (pin.length == 6) {
                  final available = PincodeService.isDeliveryAvailableSync(pin);
                  final loc = locationData.city.isNotEmpty
                      ? '${locationData.roadName.isNotEmpty ? "${locationData.roadName}, " : ""}${locationData.city}'
                      : (PincodeService.getPincodeLocationInfoSync(pin) ?? pin);

                  setModalState(() {
                    isGpsLoading = false;
                    showManualInput = true;
                    controller.text = pin;
                    isAvailable = available;
                    statusMessage = available
                        ? (loc.isNotEmpty ? '✓ Deliverable to $loc' : '✓ Delivery available in Tricity region')
                        : 'Sorry, delivery is currently not available to $pin ($loc).';
                  });

                  if (available) {
                    await PincodeService.saveUserPincode(pin);
                    if (context.mounted) {
                      Navigator.pop(sheetContext);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('📍 Delivery location set to $pin ($loc)'),
                          backgroundColor: const Color(0xFF2E7D32),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    }
                  }
                } else {
                  setModalState(() {
                    isGpsLoading = false;
                    showManualInput = true;
                    if (locationData.pincode.isNotEmpty) {
                      controller.text = locationData.pincode;
                    }
                    statusMessage = 'GPS detected (${locationData.city}), but 6-digit pincode is required. Please enter manually.';
                    isAvailable = false;
                  });
                }
              } catch (e) {
                if (context.mounted) {
                  setModalState(() {
                    isGpsLoading = false;
                    isLocationDisabled = true;
                  });
                  final errorMsg = e.toString().replaceAll('Exception: ', '');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(errorMsg),
                      backgroundColor: Colors.red.shade700,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Floating Close Button
                  Align(
                    alignment: Alignment.center,
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: GestureDetector(
                        onTap: () => Navigator.pop(sheetContext),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.75),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ),

                  // Bottom Sheet Card
                  Container(
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Header GIF
                          Container(
                            width: double.infinity,
                            color: const Color(0xFFFFFFFF),
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            alignment: Alignment.center,
                            child: ClipRect(
                              child: Align(
                                alignment: Alignment.bottomCenter,
                                heightFactor: 0.98,
                                child: Image.asset(
                                  'assets/images/delivery_gif.gif',
                                  height: 180,
                                  fit: BoxFit.contain,
                                  gaplessPlayback: true,
                                  errorBuilder: (context, error, stackTrace) {
                                    debugPrint('[HomeScreen] delivery_gif.gif error: $error');
                                    return Container(
                                      height: 150,
                                      alignment: Alignment.center,
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.local_shipping_outlined,
                                            size: 56,
                                            color: Color(0xFF2E7D32),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            'Express Delivery Across Tricity 🌸',
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: const Color(0xFF2E7D32),
                                            ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),

                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Gift Receiver's Location card
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: Colors.grey.shade200),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Padding(
                                        padding: EdgeInsets.only(top: 2),
                                        child: Icon(
                                          Icons.location_on_outlined,
                                          color: Colors.black87,
                                          size: 22,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Gift Receiver’s Location',
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: Colors.black87,
                                              ),
                                            ),
                                            const SizedBox(height: 3),
                                            Text(
                                              'Check availability of gifts by sharing receiver location',
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                color: Colors.grey.shade600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                // Device location not enabled Banner (if permission denied / disabled)
                                if (isLocationDisabled) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFFFEBEE),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: const Color(0xFFFFCDD2)),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.location_off_outlined,
                                          color: Color(0xFFD32F2F),
                                          size: 22,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                'Device location not enabled',
                                                style: GoogleFonts.inter(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 13,
                                                  color: Colors.black87,
                                                ),
                                              ),
                                              Text(
                                                'Enable for a better delivery experience',
                                                style: GoogleFonts.inter(
                                                  fontSize: 11,
                                                  color: Colors.grey.shade600,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        ElevatedButton(
                                          onPressed: onUseCurrentLocation,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF2E7D32),
                                            foregroundColor: Colors.white,
                                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                            minimumSize: Size.zero,
                                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(18),
                                            ),
                                            elevation: 0,
                                          ),
                                          child: Text(
                                            'Enable',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],

                                const SizedBox(height: 18),
                                Text(
                                  'Select delivery location',
                                  style: GoogleFonts.inter(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 12),

                                // Use Current Location Button
                                InkWell(
                                  onTap: isGpsLoading ? null : onUseCurrentLocation,
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: Colors.grey.shade200),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.my_location,
                                          color: Color(0xFF2E7D32),
                                          size: 22,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Use current location',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 14,
                                              color: const Color(0xFF2E7D32),
                                            ),
                                          ),
                                        ),
                                        if (isGpsLoading)
                                          const SizedBox(
                                            width: 18,
                                            height: 18,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Color(0xFF2E7D32),
                                            ),
                                          )
                                        else
                                          Icon(
                                            Icons.chevron_right,
                                            color: Colors.grey.shade500,
                                            size: 20,
                                          ),
                                      ],
                                    ),
                                  ),
                                ),

                                const SizedBox(height: 10),

                                // Enter Manually Box (Transforms directly into input box when activated or when GPS fills)
                                if (!showManualInput)
                                  InkWell(
                                    onTap: () {
                                      setModalState(() {
                                        showManualInput = true;
                                      });
                                    },
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: Colors.grey.shade200),
                                      ),
                                      child: Row(
                                        children: [
                                          const Icon(
                                            Icons.add,
                                            color: Color(0xFF2E7D32),
                                            size: 22,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Text(
                                              'Enter manually',
                                              style: GoogleFonts.inter(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                color: const Color(0xFF2E7D32),
                                              ),
                                            ),
                                          ),
                                          Icon(
                                            Icons.chevron_right,
                                            color: Colors.grey.shade500,
                                            size: 20,
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                else ...[
                                  Container(
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: isAvailable == true
                                            ? const Color(0xFF2E7D32)
                                            : (isAvailable == false
                                                ? Colors.red.shade400
                                                : const Color(0xFF2E7D32)),
                                        width: 1.5,
                                      ),
                                    ),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.pin_drop_outlined,
                                          color: isAvailable == true
                                              ? const Color(0xFF2E7D32)
                                              : Colors.grey.shade600,
                                          size: 20,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: TextField(
                                            controller: controller,
                                            autofocus: true,
                                            keyboardType: TextInputType.number,
                                            maxLength: 6,
                                            style: GoogleFonts.inter(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              letterSpacing: 1.5,
                                            ),
                                            onChanged: checkPin,
                                            decoration: InputDecoration(
                                              hintText: 'Enter 6-digit pincode',
                                              hintStyle: GoogleFonts.inter(
                                                fontSize: 13,
                                                letterSpacing: 0,
                                                color: Colors.grey.shade400,
                                                fontWeight: FontWeight.normal,
                                              ),
                                              counterText: '',
                                              border: InputBorder.none,
                                              enabledBorder: InputBorder.none,
                                              focusedBorder: InputBorder.none,
                                            ),
                                          ),
                                        ),
                                        if (controller.text.isNotEmpty)
                                          IconButton(
                                            icon: const Icon(Icons.clear, size: 18, color: Colors.grey),
                                            onPressed: () {
                                              controller.clear();
                                              checkPin('');
                                            },
                                          ),
                                      ],
                                    ),
                                  ),

                                  if (statusMessage != null) ...[
                                    const SizedBox(height: 10),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: isAvailable == true
                                            ? const Color(0xFFE8F5E9)
                                            : Colors.red.shade50,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isAvailable == true ? Icons.check_circle : Icons.error_outline,
                                            size: 16,
                                            color: isAvailable == true
                                                ? const Color(0xFF2E7D32)
                                                : Colors.red.shade700,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              statusMessage!,
                                              style: GoogleFonts.inter(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w500,
                                                color: isAvailable == true
                                                    ? const Color(0xFF2E7D32)
                                                    : Colors.red.shade700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],

                                  const SizedBox(height: 16),
                                  Builder(
                                    builder: (context) {
                                      final cleanPin = controller.text.trim().replaceAll(RegExp(r'\D'), '');
                                      final bool isPinComplete = cleanPin.length == 6;

                                      return SizedBox(
                                        width: double.infinity,
                                        height: 48,
                                        child: ElevatedButton(
                                          onPressed: isPinComplete
                                              ? () async {
                                                  await PincodeService.saveUserPincode(cleanPin);
                                                  if (context.mounted) {
                                                    Navigator.pop(sheetContext);
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      SnackBar(
                                                        content: Text('Delivery location updated to $cleanPin 📍'),
                                                        backgroundColor: const Color(0xFF2E7D32),
                                                      ),
                                                    );
                                                  }
                                                }
                                              : null,
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: const Color(0xFF2E7D32),
                                            foregroundColor: Colors.white,
                                            disabledBackgroundColor: Colors.grey.shade300,
                                            disabledForegroundColor: Colors.grey.shade500,
                                            elevation: 0,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(14),
                                            ),
                                          ),
                                          child: Text(
                                            'Confirm Location',
                                            style: GoogleFonts.inter(
                                              fontSize: 15,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _initProducts() {
    // If ApiService already has products cached, display them instantly
    final cached = ApiService.cachedProducts;
    if (cached != null && cached.isNotEmpty) {
      _realDbProducts = cached;
      _isLoadingProducts = false;
    } else {
      _fetchRealProducts();
    }
  }

  Future<void> _fetchRealProducts({bool forceRefresh = false}) async {
    try {
      if (forceRefresh || _realDbProducts == null) {
        setState(() => _isLoadingProducts = true);
      }
      final products = await ApiService.fetchProductsFromDb(forceRefresh: forceRefresh);
      if (mounted) {
        setState(() {
          _realDbProducts = products;
          _isLoadingProducts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _realDbProducts = ApiService.cachedProducts ?? [];
          _isLoadingProducts = false;
        });
      }
    }
  }

  Widget _buildCategoryItem(Map<String, String> cat) {
    return GestureDetector(
      onTap: () {
        final catId = cat['id']!;
        if (catId == 'daily') {
          DailyFlowersScreen.open(context);
        } else if (catId == 'custom') {
          CustomOrdersScreen.open(context);
        } else {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ProductListScreen(
                category: catId,
                categoryDisplayName: cat['name']!,
              ),
            ),
          );
        }
      },
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: AppTheme.lightPinkBackground,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.accentPink.withOpacity(0.5)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AppCachedImage(
                imageUrl: cat['image']!,
                fit: BoxFit.cover,
                errorWidget: const Icon(Icons.local_florist, color: AppTheme.primaryColor),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            cat['name']!,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(
    String title, {
    String? subtitle,
    VoidCallback? onViewAll,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textPrimary,
                    letterSpacing: -0.2,
                  ),
                ),
              ),
              if (onViewAll != null)
                GestureDetector(
                  onTap: onViewAll,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppTheme.accentPink.withOpacity(0.35),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'View all',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(Icons.arrow_forward_ios_rounded, size: 10, color: AppTheme.primaryColor),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (subtitle != null && subtitle.isNotEmpty) ...[
            const SizedBox(height: 3),
            Text(
              subtitle,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: AppTheme.textSecondary,
                fontWeight: FontWeight.w400,
                height: 1.3,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildHorizontalProductList(
    List<Product> products, {
    required String categoryKey,
    required String categoryDisplayName,
    IconData categoryIcon = Icons.auto_awesome_rounded,
    String? demoTagline,
  }) {
    if (_isLoadingProducts) {
      return SizedBox(
        height: 265,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: 3,
          itemBuilder: (context, index) {
            return Container(
              width: 175,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderColor),
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.primaryColor),
                ),
              ),
            );
          },
        ),
      );
    }

    if (products.isEmpty) {
      // High-end artisanal Demo UI when no products exist yet for this category
      return SizedBox(
        height: 240,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: 3,
          itemBuilder: (context, index) {
            final demoTitles = [
              'Artisanal Selection',
              'Signature Collection',
              'Handcrafted Special'
            ];
            final demoTags = ['New Arrival', 'Limited Edition', 'Curator\'s Pick'];

            return Container(
              width: 175,
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderColor),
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
                  // Demo visual card header
                  Container(
                    height: 125,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppTheme.primaryColor.withOpacity(0.08),
                          AppTheme.lightPinkBackground,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
                    ),
                    child: Stack(
                      children: [
                        Center(
                          child: Icon(
                            categoryIcon,
                            size: 46,
                            color: AppTheme.primaryColor.withOpacity(0.55),
                          ),
                        ),
                        Positioned(
                          top: 8,
                          left: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              demoTags[index % demoTags.length],
                              style: GoogleFonts.inter(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          demoTitles[index % demoTitles.length],
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          demoTagline ?? 'Curating fresh $categoryDisplayName catalog...',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          height: 30,
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(color: AppTheme.primaryColor.withOpacity(0.4)),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                              padding: EdgeInsets.zero,
                            ),
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (context) => ProductListScreen(
                                    category: categoryKey,
                                    categoryDisplayName: categoryDisplayName,
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              'Explore',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );
    }

    return SizedBox(
      height: 265,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: products.length,
        itemBuilder: (context, index) {
          return Container(
            width: 175,
            margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: ProductCard(product: products[index]),
          );
        },
      ),
    );
  }

  bool _isExcludedHomeScreenProduct(Product p) {
    final cat = p.category.toLowerCase().trim();
    return cat == 'cake accessories' ||
           cat == 'cake topper' ||
           cat == 'cake toppers' ||
           cat == 'greeting card' ||
           cat == 'greeting cards' ||
           cat.contains('cake accessories') ||
           cat.contains('cake topper') ||
           cat.contains('greeting card');
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    // Filter out excluded items from all general feeds
    final allProducts = _realDbProducts ?? [];
    final displayProducts = allProducts.where((p) => !_isExcludedHomeScreenProduct(p)).toList();

    // 1. Fresh flowers: 'flower'
    final flowerProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'flower' ||
                      p.category.toLowerCase() == 'flowers' ||
                      p.category.toLowerCase().contains('flower'))
        .toList();
    
    // 2. Luxury hampers: 'hamper'
    final hamperProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'hamper' ||
                      p.category.toLowerCase() == 'hampers' ||
                      p.category.toLowerCase().contains('hamper'))
        .toList();
    
    // 3. Freshly baked cakes: 'cake' (strictly cakes only, no toppers/accessories)
    final cakeProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'cake' ||
                      p.category.toLowerCase() == 'cakes' ||
                      (p.category.toLowerCase().contains('cake') &&
                       !p.category.toLowerCase().contains('topper') &&
                       !p.category.toLowerCase().contains('accessories')))
        .toList();

    // 4. Party specials: 'party specials'
    final partySpecialProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'party specials' ||
                      p.category.toLowerCase() == 'party special' ||
                      p.category.toLowerCase().contains('party'))
        .toList();

    // 5. Combo pack: 'combo pack'
    final comboPackProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'combo pack' ||
                      p.category.toLowerCase() == 'combo packs' ||
                      p.category.toLowerCase().contains('combo'))
        .toList();
    
    // 6. Plants & greenery: 'plants'
    final plantProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'plants' ||
                      p.category.toLowerCase() == 'plant' ||
                      p.category.toLowerCase().contains('plant'))
        .toList();
    
    // 7. Floral jewellery: 'jewellery'
    final jewelleryProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'jewellery' ||
                      p.category.toLowerCase() == 'jewellery' ||
                      p.category.toLowerCase().contains('jewel'))
        .toList();

    // 8. Pooja flowers: 'pooja' (fetched from backend API)
    final poojaProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'pooja' ||
                      p.category.toLowerCase().contains('pooja'))
        .toList();

    // 9. Gift: 'gift'
    final giftProducts = displayProducts
        .where((p) => p.category.toLowerCase() == 'gift' ||
                      p.category.toLowerCase() == 'gifts' ||
                      (p.category.toLowerCase().contains('gift') && !p.category.toLowerCase().contains('hamper')))
        .toList();

    final featuredProducts = displayProducts.where((p) => p.isFeatured).toList();
    final bestSellers = displayProducts.where((p) => p.isBestSeller).toList();
    final premiumProducts = displayProducts.where((p) => p.isPremium).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 68,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            Image.asset(
              'assets/images/logo.png',
              height: 38,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.local_florist,
                color: AppTheme.primaryColor,
                size: 26,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'Flower ',
                        style: GoogleFonts.cinzel(
                          color: AppTheme.primaryColor,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                      Text(
                        'Studio',
                        style: GoogleFonts.cinzel(
                          color: const Color(0xFF2E7D32),
                          fontSize: 18.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  GestureDetector(
                    onTap: () => _showPincodeBottomSheet(context),
                    child: ValueListenableBuilder<String?>(
                      valueListenable: PincodeService.savedPincodeNotifier,
                      builder: (context, savedPin, _) {
                        final hasPin = savedPin != null && savedPin.isNotEmpty;
                        return Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 11.5,
                              color: hasPin ? const Color(0xFF2E7D32) : Colors.red.shade600,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              'Deliver To: ',
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Flexible(
                              child: Text(
                                hasPin ? savedPin : 'Enter Pincode',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 10,
                                  color: hasPin ? const Color(0xFF2E7D32) : Colors.red.shade600,
                                  fontWeight: FontWeight.bold,
                                  decoration: TextDecoration.none,
                                ),
                              ),
                            ),
                            const SizedBox(width: 1),
                            Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 13,
                              color: hasPin ? const Color(0xFF2E7D32) : Colors.red.shade600,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_outline_rounded, color: AppTheme.textPrimary, size: 26),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const AccountScreen()),
              );
            },
          ),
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
                    icon: const Icon(Icons.shopping_cart_outlined, color: AppTheme.textPrimary, size: 25),
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (context) => const CartScreen()),
                      );
                    },
                  ),
                  Positioned(
                    right: 4,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: AppTheme.primaryColor,
                        shape: BoxShape.circle,
                      ),
                      constraints: const BoxConstraints(
                        minWidth: 16,
                        minHeight: 16,
                      ),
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
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.primaryColor,
        onRefresh: () => _fetchRealProducts(forceRefresh: true),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 90),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Search Bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => const ProductListScreen(
                          category: 'All',
                          categoryDisplayName: 'All Products',
                        ),
                      ),
                    );
                  },
                  child: Container(
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: const Color(0xFFF1F1F1), width: 1.2),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, color: Colors.grey.shade500, size: 22),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Search flowers, gifts, hampers...',
                            style: GoogleFonts.inter(
                              color: Colors.grey.shade500,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ),
                        Container(
                          width: 38,
                          height: 38,
                          decoration: const BoxDecoration(
                            color: AppTheme.primaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.search_rounded, color: Colors.white, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Hero Banner Carousel
              SizedBox(
                height: 180,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _banners.length,
                  onPageChanged: (index) {
                    setState(() {
                      _activeBannerIndex = index;
                    });
                  },
                  itemBuilder: (context, index) {
                    final banner = _banners[index];
                    return GestureDetector(
                      onTap: () {
                        final cat = banner['category'] ?? 'All';
                        final name = banner['categoryDisplayName'] ?? 'All Gifts';
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (context) => ProductListScreen(
                              category: cat,
                              categoryDisplayName: name,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF0F5),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppTheme.accentPink.withValues(alpha: 0.6)),
                          boxShadow: [
                            BoxShadow(
                              color: AppTheme.primaryColor.withValues(alpha: 0.06),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 55,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    banner['title']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppTheme.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    banner['highlight']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w900,
                                      color: AppTheme.primaryColor,
                                      height: 1.1,
                                    ),
                                  ),
                                  Text(
                                    banner['subtitle']!,
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      color: AppTheme.textPrimary,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  ElevatedButton(
                                    onPressed: () {
                                      final cat = banner['category'] ?? 'All';
                                      final name = banner['categoryDisplayName'] ?? 'All Gifts';
                                      Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (context) => ProductListScreen(
                                            category: cat,
                                            categoryDisplayName: name,
                                          ),
                                        ),
                                      );
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryColor,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                                      elevation: 0,
                                    ),
                                    child: Text(
                                      banner['buttonText'] ?? 'SHOP NOW',
                                      style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 45,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(18),
                                child: AppCachedImage(
                                  imageUrl: banner['image']!,
                                  fit: BoxFit.cover,
                                  height: double.infinity,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              
              // Carousel Indicators
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _banners.length,
                  (index) => Container(
                    width: _activeBannerIndex == index ? 16 : 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      color: _activeBannerIndex == index ? AppTheme.primaryColor : Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 18),

              // Shop by Category Grid
              _buildSectionHeader('Shop by Category', subtitle: 'Explore all floral styles, gifts & services', onViewAll: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProductListScreen(category: 'All', categoryDisplayName: 'All Categories'),
                  ),
                );
              }),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                itemCount: _categories.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 16,
                  childAspectRatio: 0.78,
                ),
                itemBuilder: (context, index) {
                  return _buildCategoryItem(_categories[index]);
                },
              ),

              // Featured Products
              if (_isLoadingProducts || featuredProducts.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildSectionHeader(
                  'Featured Products',
                  subtitle: 'Top curated luxury blooms & festive hampers',
                  onViewAll: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => FeaturedItemsScreen(
                          initialProducts: featuredProducts,
                        ),
                      ),
                    );
                  },
                ),
                _buildHorizontalProductList(
                  featuredProducts,
                  categoryKey: 'All',
                  categoryDisplayName: 'Featured Products',
                  categoryIcon: Icons.star_rounded,
                  demoTagline: 'Curating featured collections...',
                ),
              ],

              // Best Sellers
              if (_isLoadingProducts || bestSellers.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildSectionHeader(
                  'Best Sellers',
                  subtitle: 'Customer favorites & trending arrangements',
                  onViewAll: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => BestSellersScreen(
                          initialProducts: bestSellers,
                        ),
                      ),
                    );
                  },
                ),
                _buildHorizontalProductList(
                  bestSellers,
                  categoryKey: 'All',
                  categoryDisplayName: 'Best Sellers',
                  categoryIcon: Icons.local_fire_department_rounded,
                  demoTagline: 'Trending bestsellers...',
                ),
              ],

              // Premium Items (Between Best Sellers and Fresh Flowers)
              if (_isLoadingProducts || premiumProducts.isNotEmpty) ...[
                const SizedBox(height: 12),
                _buildSectionHeader(
                  'Premium Items',
                  subtitle: 'Exclusive artisanal blooms & bespoke luxury creations',
                  onViewAll: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (context) => PremiumItemsScreen(
                          initialProducts: premiumProducts,
                        ),
                      ),
                    );
                  },
                ),
                _buildHorizontalProductList(
                  premiumProducts,
                  categoryKey: 'All',
                  categoryDisplayName: 'Premium Items',
                  categoryIcon: Icons.diamond_rounded,
                  demoTagline: 'Curating premium collections...',
                ),
              ],

              // ═══════════════════════════════════════════════════════════════
              // HOME SCREEN CATEGORY SECTIONS (Exact match with Demo UI fallback):
              // 1. Fresh Flowers ('flower')
              // 2. Luxury Hampers ('hamper')
              // 3. Freshly Baked Cakes ('cake')
              // 4. Party Specials ('party specials')
              // 5. Combo Packs ('combo pack')
              // 6. Plants & Greenery ('plants')
              // 7. Floral Jewellery ('jewellery')
              // 8. Pooja Flowers ('pooja')
              // 9. Gifts & Keepsakes ('gift')
              // 10. Daily Flowers (Subscription Model)
              // 11. Custom Orders (Interactive Studio)
              // ═══════════════════════════════════════════════════════════════

              // 1. Fresh Flowers
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Fresh Flowers',
                subtitle: 'Handpicked fresh luxury blooms, roses & exotic bouquets',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'flower',
                        categoryDisplayName: 'Fresh Flowers',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                flowerProducts,
                categoryKey: 'flower',
                categoryDisplayName: 'Fresh Flowers',
                categoryIcon: Icons.local_florist_rounded,
                demoTagline: 'Fresh luxury bouquets coming soon...',
              ),

              // 2. Luxury Hampers
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Luxury Hampers',
                subtitle: 'Curated gift boxes with flowers, chocolates & gourmet treats',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'hamper',
                        categoryDisplayName: 'Luxury Hampers',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                hamperProducts,
                categoryKey: 'hamper',
                categoryDisplayName: 'Luxury Hampers',
                categoryIcon: Icons.card_giftcard_rounded,
                demoTagline: 'Bespoke gift hampers coming soon...',
              ),

              // 3. Freshly Baked Cakes
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Freshly Baked Cakes',
                subtitle: 'Artisanal handcrafted cakes for birthdays, anniversaries & celebrations',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'cake',
                        categoryDisplayName: 'Freshly Baked Cakes',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                cakeProducts,
                categoryKey: 'cake',
                categoryDisplayName: 'Freshly Baked Cakes',
                categoryIcon: Icons.cake_rounded,
                demoTagline: 'Oven-fresh cakes coming soon...',
              ),

              // 4. Party Specials
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Party Specials',
                subtitle: 'Celebration props, party decor, balloons & festivity essentials',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'party specials',
                        categoryDisplayName: 'Party Specials',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                partySpecialProducts,
                categoryKey: 'party specials',
                categoryDisplayName: 'Party Specials',
                categoryIcon: Icons.celebration_rounded,
                demoTagline: 'Exciting party specials coming soon...',
              ),

              // 5. Combo Packs
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Combo Packs',
                subtitle: 'Value bouquets with cakes, plushies & chocolate pairings',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'combo pack',
                        categoryDisplayName: 'Combo Packs',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                comboPackProducts,
                categoryKey: 'combo pack',
                categoryDisplayName: 'Combo Packs',
                categoryIcon: Icons.inventory_2_rounded,
                demoTagline: 'Delightful combo sets coming soon...',
              ),

              // 6. Plants & Greenery
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Plants & Greenery',
                subtitle: 'Air-purifying plants, succulents & indoor greens',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'plants',
                        categoryDisplayName: 'Plants & Greenery',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                plantProducts,
                categoryKey: 'plants',
                categoryDisplayName: 'Plants & Greenery',
                categoryIcon: Icons.yard_rounded,
                demoTagline: 'Lush indoor plants coming soon...',
              ),

              // 7. Floral Jewellery
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Floral Jewellery',
                subtitle: 'Handcrafted fresh floral ornaments for Haldi, Mehendi & Weddings',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'jewellery',
                        categoryDisplayName: 'Floral Jewellery',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                jewelleryProducts,
                categoryKey: 'jewellery',
                categoryDisplayName: 'Floral Jewellery',
                categoryIcon: Icons.diamond_rounded,
                demoTagline: 'Handcrafted floral jewellery coming soon...',
              ),

              // 8. Pooja Flowers (Fetched directly from backend API)
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Pooja Flowers',
                subtitle: 'Get pooja flowers at your doorsteps',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'pooja',
                        categoryDisplayName: 'Pooja Flowers',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                poojaProducts,
                categoryKey: 'pooja',
                categoryDisplayName: 'Pooja Flowers',
                categoryIcon: Icons.spa_rounded,
                demoTagline: 'Fresh sacred pooja flowers coming soon...',
              ),

              // 9. Gifts & Keepsakes
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Gifts & Keepsakes',
                subtitle: 'Thoughtful personalized giftings, keepsakes & surprise tokens',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'gift',
                        categoryDisplayName: 'Gifts & Keepsakes',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                giftProducts,
                categoryKey: 'gift',
                categoryDisplayName: 'Gifts & Keepsakes',
                categoryIcon: Icons.redeem_rounded,
                demoTagline: 'Unique giftings coming soon...',
              ),

              // Daily Flowers Subscription Banner
              const SizedBox(height: 18),
              _buildDailyFlowersBanner(),

              // Custom Orders Studio Banner
              const SizedBox(height: 14),
              _buildCustomOrdersBanner(),

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 75),
        child: FloatingActionButton.small(
          heroTag: 'wishlist_floating_fab',
          backgroundColor: Colors.white,
          elevation: 4,
          shape: const CircleBorder(),
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(builder: (context) => const FavoritesScreen()),
            );
          },
          child: const Icon(Icons.favorite_rounded, color: AppTheme.primaryColor, size: 20),
        ),
      ),
    );
  }

  Widget _buildDailyFlowersBanner() {
    return GestureDetector(
      onTap: () => DailyFlowersScreen.open(context),
      child: Container(
        height: 180,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF8F0),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: const Color(0xFFFFCC80).withValues(alpha: 0.8), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE65100).withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              flex: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.repeat_rounded, size: 14, color: Color(0xFFE65100)),
                      const SizedBox(width: 4),
                      Text(
                        'DAILY SUBSCRIPTION',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFFE65100),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Daily Sacred Flowers',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: const Color(0xFFE65100),
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fresh sacred pooja blooms delivered at doorsteps daily.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textPrimary,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => DailyFlowersScreen.open(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFE65100),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'SUBSCRIBE NOW',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 13),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/categories/daily_flower.png',
                  fit: BoxFit.cover,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color(0xFFFFE0B2),
                    child: const Icon(Icons.local_florist_rounded, color: Color(0xFFE65100), size: 40),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomOrdersBanner() {
    return GestureDetector(
      onTap: () => CustomOrdersScreen.open(context),
      child: Container(
        height: 180,
        margin: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: const Color(0xFFFFF0F5),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.accentPink.withValues(alpha: 0.6), width: 1.2),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withValues(alpha: 0.08),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              flex: 56,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.auto_awesome_rounded, size: 14, color: AppTheme.primaryColor),
                      const SizedBox(width: 4),
                      Text(
                        'FLOWER STUDIO',
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.primaryColor,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Custom Floral Orders',
                    style: GoogleFonts.inter(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: AppTheme.primaryColor,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Upload photos & get tailored bouquets, hampers, cakes & decor.',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      color: AppTheme.textPrimary,
                      height: 1.25,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => CustomOrdersScreen.open(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'CUSTOMIZE NOW',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.arrow_forward_rounded, size: 13),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 44,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.asset(
                  'assets/categories/custom_order.webp',
                  fit: BoxFit.cover,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: const Color(0xFFFFD1DC),
                    child: const Icon(Icons.spa_rounded, color: AppTheme.primaryColor, size: 40),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
