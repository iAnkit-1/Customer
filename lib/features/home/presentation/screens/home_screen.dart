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
import 'package:flower_studio/features/home/presentation/widgets/daily_subscription_sheet.dart';
import 'package:flower_studio/features/home/presentation/widgets/custom_order_sheet.dart';
import 'package:flower_studio/features/home/presentation/widgets/interactive_promo_sections.dart';
import 'package:flower_studio/core/services/pincode_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _pageController = PageController();
  int _activeBannerIndex = 0;

  final List<Map<String, String>> _categories = [
    {
      'id': 'flower',
      'name': 'Flowers',
      'image': 'https://api.floraindia.com/upload/ZBH3UgnqXQ1777524815795.webp',
    },
    {
      'id': 'hamper',
      'name': 'Hampers',
      'image': 'https://giftcarnation.com/cdn/shop/products/Christmas_Gift_Hamper.png?v=1731157197',
    },
    {
      'id': 'plants',
      'name': 'Plants',
      'image': 'https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSjeUmerHzljyTxF861DFHHzubgBTahkKHnxybdxmEFbRoUQ1NdUG1BAzw&s=10',
    },
    {
      'id': 'cake',
      'name': 'Cakes',
      'image': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=300&q=80',
    },
    {
      'id': 'jewellery',
      'name': 'Floral Jewellery',
      'image': 'https://www.crunchyfashion.com/cdn/shop/files/CFFS0074_1.jpg?v=1735063148',
    },
    {
      'id': 'gift',
      'name': 'Gifts',
      'image': 'https://www.oyegifts.com/cdn/shop/files/Luxury-Personalized-Birthday-Gift-Hamper-for-Men.jpg?v=1779186267&width=980',
    },
    {
      'id': 'combo pack',
      'name': 'Combo Pack',
      'image': 'https://api.floraindia.com/upload/d84Npr06mv1778301377059.webp',
    },
    {
      'id': 'party specials',
      'name': 'Party Specials',
      'image': 'https://www.bbassets.com/media/uploads/p/l/40196531_3-b-vishal-party-poppers-assorted-30-cm.jpg',
    },
    {
      'id': 'pooja',
      'name': 'Pooja Flowers',
      'image': 'https://m.media-amazon.com/images/I/71sAyOPIfIL._SL1500_.jpg',
    },
    {
      'id': 'daily',
      'name': 'Daily Flowers',
      'image': 'https://images.unsplash.com/photo-1563241527-3004b7be0ffd?w=300&q=80',
    },
    {
      'id': 'custom',
      'name': 'Custom Orders',
      'image': 'https://images.unsplash.com/photo-1513151233558-d860c5398176?w=300&q=80',
    },
  ];

  final List<Map<String, String>> _banners = [
    {
      'title': 'Luxury Hampers',
      'highlight': 'Curated Gifts',
      'subtitle': 'Chocolates, Cakes & Blooms',
      'image': 'https://giftcarnation.com/cdn/shop/products/Christmas_Gift_Hamper.png?v=1731157197',
    },
    {
      'title': 'Make Every Moment',
      'highlight': 'Extra Special',
      'subtitle': 'With Fresh Luxury Flowers',
      'image': 'https://api.floraindia.com/upload/ZBH3UgnqXQ1777524815795.webp',
    },
    {
      'title': 'Midnight Delivery',
      'highlight': 'Surprise Them',
      'subtitle': 'Delivered at 12:00 AM sharp',
      'image': 'https://images.unsplash.com/photo-1563241527-3004b7be0ffd?w=600&q=80',
    },

  ];

  List<Product>? _realDbProducts;
  bool _isLoadingProducts = true;

  @override
  void initState() {
    super.initState();
    PincodeService.initialize();
    _initProducts();
  }

  void _showPincodeBottomSheet(BuildContext context) {
    final currentPin = PincodeService.savedPincode ?? '';
    final controller = TextEditingController(text: currentPin);
    String? statusMessage;
    bool? isAvailable;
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

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(sheetContext).viewInsets.bottom,
              ),
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppTheme.lightPinkBackground,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.location_on_rounded,
                            color: AppTheme.primaryColor,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Select Delivery Location',
                                style: GoogleFonts.playfairDisplay(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.textPrimary,
                                ),
                              ),
                              Text(
                                'Chandigarh, Mohali & Panchkula (Tricity)',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  color: AppTheme.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close, color: Colors.grey),
                          onPressed: () => Navigator.pop(sheetContext),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isAvailable == true
                              ? const Color(0xFF2E7D32)
                              : (isAvailable == false
                                  ? Colors.red.shade400
                                  : Colors.grey.shade300),
                          width: 1.5,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: controller,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              maxLength: 6,
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 2.0,
                              ),
                              onChanged: checkPin,
                              decoration: InputDecoration(
                                hintText: 'Enter 6-Digit Delivery Location Pincode',
                                hintStyle: GoogleFonts.inter(
                                  fontSize: 14,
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
                    const SizedBox(height: 20),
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
                              backgroundColor: AppTheme.primaryColor,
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
                ),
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

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildCategoryItem(Map<String, String> cat) {
    return GestureDetector(
      onTap: () {
        final catId = cat['id']!;
        if (catId == 'daily') {
          DailySubscriptionSheet.show(context);
        } else if (catId == 'custom') {
          CustomOrderSheet.show(context);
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

  Widget _buildHorizontalProductList(List<Product> products, {String? emptyFallbackCategory}) {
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
      return Container(
        height: 110,
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderColor),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppTheme.lightPinkBackground,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome_rounded, color: AppTheme.primaryColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Curating exclusive collection...',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12.5),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Fresh additions coming soon for this collection',
                    style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary),
                  ),
                ],
              ),
            ),
            if (emptyFallbackCategory != null)
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ProductListScreen(
                        category: emptyFallbackCategory,
                        categoryDisplayName: 'Explore Collection',
                      ),
                    ),
                  );
                },
                child: Text('Explore', style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
              ),
          ],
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

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    final displayProducts = _realDbProducts ?? [];

    // Filter products by category from single API data load
    final flowerProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('flower') || p.category.toLowerCase() == 'flowers')
        .toList();
    
    final hamperProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('hamper') || p.category.toLowerCase() == 'hampers' || p.category.toLowerCase() == 'gift')
        .toList();
    
    final cakeProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('cake') || p.category.toLowerCase() == 'cakes')
        .toList();
    
    final plantProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('plant') || p.category.toLowerCase() == 'plants')
        .toList();
    
    final jewelleryProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('jewel') || p.category.toLowerCase() == 'jewellery')
        .toList();
    
    final poojaProducts = displayProducts
        .where((p) => p.category.toLowerCase().contains('pooja') || p.category.toLowerCase() == 'puja')
        .toList();

    final featuredProducts = displayProducts.where((p) => p.isFeatured).toList();
    final bestSellers = displayProducts.where((p) => p.isBestSeller).toList();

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
                        style: GoogleFonts.playfairDisplay(
                          color: AppTheme.primaryColor,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
                        ),
                      ),
                      Text(
                        'Studio',
                        style: GoogleFonts.playfairDisplay(
                          color: const Color(0xFF2E7D32),
                          fontSize: 18.5,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.5,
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
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F5),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.accentPink.withOpacity(0.6)),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryColor.withOpacity(0.06),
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
                                    Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (context) => const ProductListScreen(
                                          category: 'All',
                                          categoryDisplayName: 'All Gifts',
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
                                    'SHOP NOW',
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
                        builder: (context) => const ProductListScreen(
                          category: 'All',
                          categoryDisplayName: 'Featured Products',
                          filterTag: 'Featured',
                        ),
                      ),
                    );
                  },
                ),
                _buildHorizontalProductList(featuredProducts),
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
                        builder: (context) => const ProductListScreen(
                          category: 'All',
                          categoryDisplayName: 'Best Sellers',
                          filterTag: 'Best Seller',
                        ),
                      ),
                    );
                  },
                ),
                _buildHorizontalProductList(bestSellers),
              ],

              // ═══════════════════════════════════════════════════════════════
              // SECTIONS JUST BELOW BEST SELLERS:
              // 1. Fresh Flowers
              // 2. Hampers
              // 3. Cakes
              // 4. Plants
              // 5. Floral Jewellery
              // 6. Pooja Items
              // 7. Daily Flowers (Subscription Model with Interactive Cards & Animations)
              // 8. Custom Orders (Image Upload, Budget, Delivery Date & Specs)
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
                flowerProducts.isNotEmpty ? flowerProducts : displayProducts.take(5).toList(),
                emptyFallbackCategory: 'flower',
              ),

              // 2. Hampers
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Luxury Hampers',
                subtitle: 'Curated gift boxes with flowers, chocolates & gourmet treats',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'hamper',
                        categoryDisplayName: 'Gift Hampers',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                hamperProducts.isNotEmpty ? hamperProducts : displayProducts.skip(2).take(5).toList(),
                emptyFallbackCategory: 'hamper',
              ),

              // 3. Cakes
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Freshly Baked Cakes',
                subtitle: 'Artisanal cakes for birthdays, anniversaries & celebrations',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'cake',
                        categoryDisplayName: 'Cakes',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                cakeProducts.isNotEmpty ? cakeProducts : displayProducts.skip(4).take(5).toList(),
                emptyFallbackCategory: 'cake',
              ),

              // 4. Plants
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Plants & Greenery',
                subtitle: 'Air-purifying plants, succulents & indoor greens',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'plants',
                        categoryDisplayName: 'Plants',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                plantProducts.isNotEmpty ? plantProducts : displayProducts.skip(1).take(5).toList(),
                emptyFallbackCategory: 'plants',
              ),

              // 5. Floral Jewellery
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Floral Jewellery',
                subtitle: 'Handcrafted fresh flower jewellery for Haldi, Mehendi & Weddings',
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
                jewelleryProducts.isNotEmpty ? jewelleryProducts : displayProducts.skip(3).take(5).toList(),
                emptyFallbackCategory: 'jewellery',
              ),

              // 6. Pooja Items
              const SizedBox(height: 14),
              _buildSectionHeader(
                'Pooja Items & Sacred Flowers',
                subtitle: 'Pure garlands, sacred flowers & puja essentials for rituals',
                onViewAll: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const ProductListScreen(
                        category: 'pooja',
                        categoryDisplayName: 'Pooja Items',
                      ),
                    ),
                  );
                },
              ),
              _buildHorizontalProductList(
                poojaProducts.isNotEmpty ? poojaProducts : displayProducts.take(4).toList(),
                emptyFallbackCategory: 'pooja',
              ),

              // 7. Interactive Daily Flowers Subscription Section
              const SizedBox(height: 16),
              const DailyFlowersInteractiveSection(),

              // 8. Interactive Custom Orders Section
              const SizedBox(height: 6),
              const CustomOrdersInteractiveSection(),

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
}
