import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/product_detail_screen.dart';

/// Modal bottom sheet displaying curated cross-sell & add-on categories and products
/// using the exact same rich, beautified ProductCard design as the Home Screen.
class ExtraSpecialBottomSheet extends StatefulWidget {
  final Product product;
  final int quantity;
  final List<Product> allDbProducts;
  final List<Product>? initialSelectedAddOns;
  final Map<String, int>? initialSelectedQuantities;

  const ExtraSpecialBottomSheet({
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
      builder: (sheetContext) => ExtraSpecialBottomSheet(
        product: product,
        quantity: quantity,
        allDbProducts: allDbProducts,
        initialSelectedAddOns: initialSelectedAddOns,
        initialSelectedQuantities: initialSelectedQuantities,
      ),
    );
  }

  @override
  State<ExtraSpecialBottomSheet> createState() => _ExtraSpecialBottomSheetState();
}

class _ExtraSpecialBottomSheetState extends State<ExtraSpecialBottomSheet> {
  String _activeCategory = 'All';

  final Map<String, int> _selectedAddonQuantities = {};
  final Map<String, Product> _selectedAddonProducts = {};

  // All categories except 'daily' (Daily Flowers) and 'custom' (Custom Orders)
  final List<Map<String, String>> _categories = [
    {
      'id': 'All',
      'name': 'All ✨',
      'image': 'assets/categories/gift.webp',
    },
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
  }

  bool _isExcludedCakeAddonOrCard(Product p) {
    final cat = p.category.toLowerCase().trim();
    final subCat = p.subCategory.toLowerCase().trim();
    final title = p.title.toLowerCase().trim();
    final tags = p.tags.map((t) => t.toLowerCase()).toList();

    final isCard = cat == 'greeting-card' ||
        cat == 'greeting-cards' ||
        cat == 'greeting card' ||
        cat == 'greeting cards' ||
        cat == 'greeting' ||
        cat == 'greetings' ||
        cat.contains('greeting-card') ||
        cat.contains('greeting card') ||
        cat.contains('greeting') ||
        subCat.contains('greeting-card') ||
        subCat.contains('greeting card') ||
        subCat.contains('greeting') ||
        tags.contains('greeting card') ||
        tags.contains('greeting-card') ||
        tags.contains('greeting') ||
        tags.contains('greeting-cards');

    final isTopper = cat == 'cake topper' ||
        cat == 'cake toppers' ||
        cat.contains('cake topper') ||
        cat.contains('topper') ||
        subCat.contains('cake topper') ||
        subCat.contains('topper') ||
        tags.contains('cake topper') ||
        tags.contains('topper') ||
        title.contains('topper');

    final isAccessories = cat == 'cake accessories' ||
        cat == 'cake accessory' ||
        cat.contains('cake accessories') ||
        cat.contains('cake accessory') ||
        cat.contains('candle') ||
        subCat.contains('cake accessories') ||
        subCat.contains('candle') ||
        tags.contains('cake accessories') ||
        tags.contains('candle') ||
        title.contains('candle') ||
        title.contains('knife') ||
        title.contains('sparkle');

    return isCard || isTopper || isAccessories;
  }

  bool _matchesCategory(Product p, String catId) {
    final cat = p.category.toLowerCase().trim();
    final subCat = p.subCategory.toLowerCase().trim();

    // Never show daily flowers or custom orders
    if (cat == 'daily' || cat == 'custom' || subCat.contains('daily') || subCat.contains('custom')) {
      return false;
    }

    if (catId == 'All') {
      // Exclude greeting card, cake topper, and cake accessories items from 'All' tab
      if (_isExcludedCakeAddonOrCard(p)) {
        return false;
      }
      return true;
    }

    final query = catId.toLowerCase().trim();
    if (query == 'cake' || query == 'cakes') {
      return (cat == 'cake' || cat == 'cakes') &&
          cat != 'cake accessories' &&
          cat != 'cake accessory' &&
          cat != 'cake topper' &&
          cat != 'cake toppers';
    }

    return cat == query ||
        cat.replaceAll(' ', '') == query.replaceAll(' ', '') ||
        subCat == query ||
        subCat.contains(query);
  }

  void _proceedToCart({required bool includeAddons}) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    // 1. Add main product
    cartProvider.addItem(
      product: widget.product,
      quantity: widget.quantity,
    );

    // 2. Add each selected extra special item directly into cart as a standard product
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
                    child: const Icon(Icons.local_florist, color: AppTheme.primaryColor, size: 24),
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

  Widget _buildHomeScreenStyleProductCard(Product item) {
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
            // 1. Image Box with Wishlist Button, Best Seller Tag & Floating + ADD Stepper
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

                // Floating Compact ADD / Stepper Button (Identical to Home Screen)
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
                                  if (qty <= 1) {
                                    _selectedAddonQuantities.remove(item.id);
                                    _selectedAddonProducts.remove(item.id);
                                  } else {
                                    _selectedAddonQuantities[item.id] = qty - 1;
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
            const SizedBox(height: 8),

            // 2. Title
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 6),

            // 3. Price & Rating Row (Identical to Home Screen)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '₹${item.price.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (item.originalPrice > item.price) ...[
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '₹${item.originalPrice.toStringAsFixed(0)}',
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 9.5,
                              decoration: TextDecoration.lineThrough,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${discount.round()}%',
                          style: GoogleFonts.inter(
                            fontSize: 8.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 2),

                // Rating Badge (Dhani Green)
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
    final List<Product> availableProducts = widget.allDbProducts.where((p) {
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
                            'Make Extra Special',
                            style: GoogleFonts.inter(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text('✨', style: TextStyle(fontSize: 16)),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Add handcrafted gifts, cakes & blooms to complete your order',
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

          // Products Grid (with Home Screen style ProductCard)
          Expanded(
            child: availableProducts.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.inventory_2_outlined,
                          size: 40,
                          color: Colors.grey.shade400,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'No products found in this category.',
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
                      childAspectRatio: 0.64,
                    ),
                    itemBuilder: (context, index) {
                      final item = availableProducts[index];
                      return _buildHomeScreenStyleProductCard(item);
                    },
                  ),
          ),

          // Bottom Sticky Sheet Action Bar with Continue to Cart Button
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
                            '1 Item + $totalAddonsCount Item${totalAddonsCount > 1 ? 's' : ''}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                          Text(
                            'Total: ₹${grandTotal.toInt()}',
                            style: GoogleFonts.inter(
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      if (totalAddonsCount > 0)
                        TextButton(
                          onPressed: () => _proceedToCart(includeAddons: false),
                          child: Text(
                            'Skip Extras',
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        )
                      else
                        const Spacer(),
                      SizedBox(
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () => _proceedToCart(includeAddons: true),
                          icon: const Icon(
                            Icons.shopping_bag_outlined,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Continue to Cart',
                                style: GoogleFonts.inter(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.arrow_forward_rounded,
                                size: 16,
                                color: Colors.white,
                              ),
                            ],
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(horizontal: 22),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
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

class _AutoImageSlider extends StatefulWidget {
  final List<String> imageUrls;

  const _AutoImageSlider({required this.imageUrls});

  @override
  State<_AutoImageSlider> createState() => _AutoImageSliderState();
}

class _AutoImageSliderState extends State<_AutoImageSlider> {
  late final PageController _pageController;
  Timer? _sliderTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
    final isTesting = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (widget.imageUrls.length > 1 && !isTesting) {
      _sliderTimer = Timer.periodic(const Duration(milliseconds: 2800), (timer) {
        if (_pageController.hasClients) {
          final next = (_currentPage + 1) % widget.imageUrls.length;
          _pageController.animateToPage(
            next,
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeInOut,
          );
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant _AutoImageSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.imageUrls.length != oldWidget.imageUrls.length ||
        (widget.imageUrls.isNotEmpty && oldWidget.imageUrls.isNotEmpty && widget.imageUrls.first != oldWidget.imageUrls.first)) {
      _sliderTimer?.cancel();
      _sliderTimer = null;
      final isTesting = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
      if (widget.imageUrls.length > 1 && !isTesting) {
        _sliderTimer = Timer.periodic(const Duration(milliseconds: 2800), (timer) {
          if (_pageController.hasClients) {
            final next = (_currentPage + 1) % widget.imageUrls.length;
            _pageController.animateToPage(
              next,
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeInOut,
            );
          }
        });
      }
    }
  }

  @override
  void dispose() {
    _sliderTimer?.cancel();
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

    if (widget.imageUrls.length == 1) {
      return AppCachedImage(
        imageUrl: widget.imageUrls.first,
        fit: BoxFit.cover,
        errorWidget: Container(
          color: AppTheme.lightPinkBackground,
          child: const Center(
            child: Icon(Icons.local_florist, color: AppTheme.primaryColor, size: 28),
          ),
        ),
      );
    }

    return PageView.builder(
      controller: _pageController,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: widget.imageUrls.length,
      onPageChanged: (index) {
        _currentPage = index;
      },
      itemBuilder: (context, index) {
        return Center(
          child: AppCachedImage(
            imageUrl: widget.imageUrls[index],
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
