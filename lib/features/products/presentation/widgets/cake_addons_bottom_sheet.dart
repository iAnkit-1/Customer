import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/product_detail_screen.dart';

/// Modal bottom sheet widget displaying add-on categories and products for celebrations & cakes,
/// matching the exact rich design with circular image category tabs as Extra Special bottom sheet.
class CakeAddonsBottomSheet extends StatefulWidget {
  final Product product;
  final int quantity;
  final List<Product> allDbProducts;
  final List<Product>? initialSelectedAddOns;
  final Map<String, int>? initialSelectedQuantities;

  const CakeAddonsBottomSheet({
    super.key,
    required this.product,
    required this.quantity,
    required this.allDbProducts,
    this.initialSelectedAddOns,
    this.initialSelectedQuantities,
  });

  /// Static helper to display the bottom sheet easily from any screen
  static Future<void> show({
    required BuildContext context,
    required Product product,
    required int quantity,
    required List<Product> allDbProducts,
    List<Product>? initialSelectedAddOns,
    Map<String, int>? initialSelectedQuantities,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => CakeAddonsBottomSheet(
        product: product,
        quantity: quantity,
        allDbProducts: allDbProducts,
        initialSelectedAddOns: initialSelectedAddOns,
        initialSelectedQuantities: initialSelectedQuantities,
      ),
    );
  }

  @override
  State<CakeAddonsBottomSheet> createState() => _CakeAddonsBottomSheetState();
}

class _CakeAddonsBottomSheetState extends State<CakeAddonsBottomSheet> {
  String _activeCategory = 'all';

  final Map<String, int> _selectedAddonQuantities = {};
  final Map<String, Product> _selectedAddonProducts = {};

  List<Product> _celebrationProducts = [];

  // Curated Celebration Category Tabs with Circular Image Icons
  final List<Map<String, String>> _categories = [
    {
      'id': 'all',
      'name': 'All ✨',
      'image': 'assets/categories/cake.jpg',
    },
    {
      'id': 'cake topper',
      'name': 'Cake Toppers',
      'image': 'assets/categories/cake_topper.webp',
    },
    {
      'id': 'cake accessories',
      'name': 'Accessories',
      'image': 'assets/categories/cake_accessories.webp',
    },
    {
      'id': 'party specials',
      'name': 'Party Specials',
      'image': 'assets/categories/party_specials.webp',
    },
    {
      'id': 'gift',
      'name': 'Gifts',
      'image': 'assets/categories/gift.webp',
    },
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSelectedAddOns != null) {
      for (final p in widget.initialSelectedAddOns!) {
        final qty = widget.initialSelectedQuantities?[p.id] ?? 1;
        _selectedAddonQuantities[p.id] = qty;
        _selectedAddonProducts[p.id] = p;
      }
    }
    _celebrationProducts = widget.allDbProducts;
    _fetchCelebrationItems();
  }

  Future<void> _fetchCelebrationItems() async {
    try {
      final items = await ApiService.fetchCelebrationProducts();
      if (items.isNotEmpty && mounted) {
        setState(() {
          _celebrationProducts = items;
        });
      }
    } catch (e) {
      debugPrint('[CakeAddonsBottomSheet] Notice fetching celebration products: $e');
    }
  }

  bool _matchesCategory(Product p, String catId) {
    final cat = p.category.toLowerCase().trim();
    final subCat = p.subCategory.toLowerCase().trim();
    final title = p.title.toLowerCase().trim();
    final tags = p.tags.map((t) => t.toLowerCase().trim()).toList();

    // Never show daily flowers or custom orders
    if (cat == 'daily' || cat == 'custom' || subCat.contains('daily') || subCat.contains('custom')) {
      return false;
    }

    bool isTopper() =>
        cat == 'cake topper' ||
        cat == 'cake toppers' ||
        cat.contains('topper') ||
        subCat.contains('topper') ||
        title.contains('topper') ||
        tags.contains('topper') ||
        tags.contains('cake topper');

    bool isAccessories() =>
        cat == 'cake accessories' ||
        cat == 'cake accessory' ||
        cat.contains('accessor') ||
        subCat.contains('accessor') ||
        cat.contains('candle') ||
        subCat.contains('candle') ||
        title.contains('candle') ||
        title.contains('knife') ||
        subCat.contains('knife') ||
        title.contains('sparkle') ||
        tags.contains('accessories') ||
        tags.contains('candle') ||
        tags.contains('cake accessories');

    bool isPartySpecials() =>
        cat == 'party specials' ||
        cat == 'party special' ||
        cat.contains('party') ||
        subCat.contains('party') ||
        subCat.contains('popper') ||
        title.contains('popper') ||
        title.contains('balloon') ||
        subCat.contains('balloon') ||
        title.contains('snow') ||
        tags.contains('party') ||
        tags.contains('party specials');

    bool isGift() =>
        cat == 'gift' ||
        cat == 'gifts' ||
        subCat == 'gift' ||
        subCat == 'gifts' ||
        tags.contains('gift') ||
        tags.contains('gifts') ||
        (cat.contains('gift') && !cat.contains('hamper'));

    if (catId == 'all') {
      return isTopper() || isAccessories() || isPartySpecials() || isGift();
    } else if (catId == 'cake topper') {
      return isTopper();
    } else if (catId == 'cake accessories') {
      return isAccessories();
    } else if (catId == 'party specials') {
      return isPartySpecials();
    } else if (catId == 'gift') {
      return isGift();
    }
    return false;
  }

  void _proceedToCart({required bool includeAddons}) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    // 1. Add main cake product
    cartProvider.addItem(
      product: widget.product,
      quantity: widget.quantity,
    );

    // 2. Add each selected celebration item directly into cart as a standard product
    if (includeAddons) {
      _selectedAddonQuantities.forEach((prodId, q) {
        if (q > 0) {
          final p = _selectedAddonProducts[prodId];
          if (p != null) {
            cartProvider.addItem(
              product: p,
              quantity: q,
            );
          }
        }
      });
    }

    Navigator.pop(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CartScreen(),
      ),
    );
  }

  Widget _buildCategoryCircle(Map<String, String> cat, bool isSelected) {
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeCategory = cat['id']!;
        });
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 58,
              height: 58,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
                  width: isSelected ? 2.5 : 1.2,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppTheme.primaryColor.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
              ),
              child: ClipOval(
                child: AppCachedImage(
                  imageUrl: cat['image']!,
                  fit: BoxFit.cover,
                  errorWidget: Container(
                    color: AppTheme.lightPinkBackground,
                    child: const Icon(Icons.cake_outlined, color: AppTheme.primaryColor, size: 24),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            SizedBox(
              width: 68,
              child: Text(
                cat['name']!,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  fontSize: 10.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(Product item) {
    final int qty = _selectedAddonQuantities[item.id] ?? 0;
    final double discount = item.originalPrice > item.price
        ? ((item.originalPrice - item.price) / item.originalPrice * 100)
        : 0;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: item),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: qty > 0 ? AppTheme.primaryColor.withValues(alpha: 0.5) : AppTheme.borderColor,
            width: qty > 0 ? 1.4 : 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: qty > 0 ? 0.07 : 0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            // 1. Image Box with Best Seller Tag & Floating + ADD Stepper
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: AppTheme.lightPinkBackground.withValues(alpha: 0.3),
                      child: _AutoImageSlider(imageUrls: item.displayImages),
                    ),
                  ),
                ),

                // Best Seller tag overlay
                if (item.isBestSeller)
                  Positioned(
                    top: 6,
                    left: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryColor,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'Best Seller',
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: 8.5,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),

                // Floating Compact ADD / Stepper Button
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Builder(
                    builder: (context) {
                      final bool isNotify = item.isNotifyOnly;
                      final int maxStock = item.stock > 0 ? item.stock.toInt() : 0;
                      final bool canAdd = item.isAvailableForPurchase && (qty < maxStock);

                      if (item.isRequestOrder) {
                        return GestureDetector(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${item.title} is available on request order. Open product details to request! 📝',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(color: Color(0x4016A34A), blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.edit_note_rounded, color: Colors.white, size: 13),
                                const SizedBox(width: 3),
                                Text(
                                  'Request',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (item.isOutOfStockItem) {
                        return GestureDetector(
                          onTap: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  '${item.title} is currently out of stock. Open product details to get notified! 🔔',
                                  style: GoogleFonts.inter(fontWeight: FontWeight.bold),
                                ),
                                backgroundColor: const Color(0xFF16A34A),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: const Color(0xFF16A34A),
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(color: Color(0x4016A34A), blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.notifications_active_outlined, color: Colors.white, size: 12),
                                const SizedBox(width: 3),
                                Text(
                                  'Notify',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      if (qty == 0) {
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedAddonQuantities[item.id] = 1;
                              _selectedAddonProducts[item.id] = item;
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppTheme.primaryColor,
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [
                                BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.add, color: Colors.white, size: 12),
                                const SizedBox(width: 2),
                                Text(
                                  'ADD',
                                  style: GoogleFonts.inter(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor,
                          borderRadius: BorderRadius.circular(12),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 4, offset: Offset(0, 2)),
                          ],
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            GestureDetector(
                              onTap: () {
                                setState(() {
                                  if (qty > 1) {
                                    _selectedAddonQuantities[item.id] = qty - 1;
                                  } else {
                                    _selectedAddonQuantities.remove(item.id);
                                    _selectedAddonProducts.remove(item.id);
                                  }
                                });
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(Icons.remove, color: Colors.white, size: 12),
                              ),
                            ),
                            Text(
                              '$qty',
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            GestureDetector(
                              onTap: canAdd
                                  ? () {
                                      setState(() {
                                        _selectedAddonQuantities[item.id] = qty + 1;
                                      });
                                    }
                                  : null,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(
                                  Icons.add,
                                  color: canAdd ? Colors.white : Colors.white.withValues(alpha: 0.35),
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 6),

            // 2. Product Title
            Text(
              item.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.playfairDisplay(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary,
              ),
            ),

            const SizedBox(height: 2),

            // 3. Subtitle / Category
            Text(
              item.subCategory.isNotEmpty ? item.subCategory : item.category,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: AppTheme.textSecondary,
              ),
            ),

            const SizedBox(height: 4),

            // 4. Price & Rating Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Price + Strikethrough
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '₹${item.price.toInt()}',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                    if (discount > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        '₹${item.originalPrice.toInt()}',
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          color: Colors.grey.shade500,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                    ],
                  ],
                ),

                // Rating Badge
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.star_rounded, color: AppTheme.secondaryColor, size: 13),
                    const SizedBox(width: 1),
                    Text(
                      item.rating.toString(),
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.secondaryColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Product> availableProducts = _celebrationProducts.where((p) {
      if (p.id == widget.product.id) return false;
      return _matchesCategory(p, _activeCategory);
    }).toList();

    int totalAddonsCount = 0;
    double totalAddonsAmount = 0.0;
    _selectedAddonQuantities.forEach((prodId, qty) {
      if (qty > 0) {
        totalAddonsCount += qty;
        final prod = _selectedAddonProducts[prodId];
        if (prod != null) {
          totalAddonsAmount += prod.price * qty;
        }
      }
    });

    final double grandTotal = (widget.product.price * widget.quantity) + totalAddonsAmount;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(26),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 10),

          // Top Drag Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),

          const SizedBox(height: 12),

          // Header with Title & Close Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Make Celebration Special',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('🎂', style: TextStyle(fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Pair your cake with candles, toppers, props & gifts',
                        style: GoogleFonts.inter(
                          fontSize: 11.5,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Horizontally Scrollable Category Tabs with Circular Image Icons
          SizedBox(
            height: 88,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _categories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 2),
              itemBuilder: (context, index) {
                final cat = _categories[index];
                final isSelected = _activeCategory == cat['id'];
                return _buildCategoryCircle(cat, isSelected);
              },
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 10),

          // Products Grid (with rich ProductCard design)
          Expanded(
            child: availableProducts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.celebration_outlined,
                          size: 40,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No celebration items found in this category.',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  )
                : GridView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                    itemCount: availableProducts.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.72,
                    ),
                    itemBuilder: (context, index) {
                      final item = availableProducts[index];
                      return _buildProductCard(item);
                    },
                  ),
          ),

          // Bottom Sticky Sheet Action Bar
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(
                  color: Colors.grey.shade200,
                  width: 1,
                ),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (totalAddonsCount > 0) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '1 Cake + $totalAddonsCount Item${totalAddonsCount > 1 ? 's' : ''}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            'Total: ₹${grandTotal.toInt()}',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    children: [
                      if (totalAddonsCount > 0) ...[
                        Expanded(
                          flex: 1,
                          child: TextButton(
                            onPressed: () => _proceedToCart(includeAddons: false),
                            child: Text(
                              'Skip Extras',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton(
                          onPressed: () => _proceedToCart(includeAddons: true),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            elevation: 0,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                totalAddonsCount > 0
                                    ? 'CONTINUE WITH ITEMS (₹${grandTotal.toInt()})'
                                    : 'CONTINUE TO CART',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(Icons.arrow_forward_rounded, size: 16),
                            ],
                          ),
                        ),
                      ),
                    ],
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

/// Auto Image Slider for Celebration Product Cards
class _AutoImageSlider extends StatefulWidget {
  final List<String> imageUrls;
  const _AutoImageSlider({required this.imageUrls});

  @override
  State<_AutoImageSlider> createState() => _AutoImageSliderState();
}

class _AutoImageSliderState extends State<_AutoImageSlider> {
  late final PageController _pageController;
  Timer? _timer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    if (widget.imageUrls.length > 1) {
      _startAutoSlide();
    }
  }

  void _startAutoSlide() {
    _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
      if (!mounted || widget.imageUrls.length <= 1) return;
      _currentPage = (_currentPage + 1) % widget.imageUrls.length;
      if (_pageController.hasClients) {
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.imageUrls.isEmpty) {
      return Container(
        color: AppTheme.lightPinkBackground,
        child: const Center(
          child: Icon(Icons.local_florist, color: AppTheme.primaryColor, size: 28),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      physics: const BouncingScrollPhysics(),
      itemCount: widget.imageUrls.length,
      itemBuilder: (context, index) {
        final imgUrl = widget.imageUrls[index];
        return Center(
          child: AppCachedImage(
            imageUrl: imgUrl,
            fit: BoxFit.contain,
            errorWidget: Container(
              color: AppTheme.lightPinkBackground,
              child: const Center(
                child: Icon(Icons.local_florist, color: AppTheme.primaryColor, size: 28),
              ),
            ),
          ),
        );
      },
    );
  }
}
