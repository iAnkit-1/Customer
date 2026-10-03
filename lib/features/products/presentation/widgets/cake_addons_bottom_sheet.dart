import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';

/// Modal bottom sheet widget displaying add-on categories and products for cakes.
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

  final List<Map<String, dynamic>> _cakeCategories = [
    {
      'id': 'all',
      'name': 'All',
      'icon': Icons.auto_awesome_rounded,
      'color': const Color(0xFFE91E63),
    },
    {
      'id': 'cake topper',
      'name': 'Cake Toppers',
      'icon': Icons.star_rounded,
      'color': const Color(0xFFFF9800),
    },
    {
      'id': 'cake accessories',
      'name': 'Accessories',
      'icon': Icons.local_fire_department_rounded,
      'color': const Color(0xFF9C27B0),
    },
    {
      'id': 'party specials',
      'name': 'Party Specials',
      'icon': Icons.celebration_rounded,
      'color': const Color(0xFF2196F3),
    },
    {
      'id': 'gourmet',
      'name': 'Gourmet',
      'icon': Icons.cookie_rounded,
      'color': const Color(0xFF4CAF50),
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

  bool _matchesCategory(Product p, String catId) {
    final cat = p.category.toLowerCase().trim();
    final subCat = p.subCategory.toLowerCase().trim();
    final title = p.title.toLowerCase().trim();
    final tags = p.tags.map((t) => t.toLowerCase().trim()).toList();

    bool isTopper() =>
        cat.contains('topper') ||
        subCat.contains('topper') ||
        title.contains('topper') ||
        tags.contains('topper');

    bool isAccessories() =>
        cat.contains('accessor') ||
        subCat.contains('accessor') ||
        cat.contains('candle') ||
        subCat.contains('candle') ||
        title.contains('candle') ||
        title.contains('knife') ||
        subCat.contains('knife') ||
        title.contains('sparkle') ||
        tags.contains('accessories') ||
        tags.contains('candle');

    bool isPartySpecials() =>
        cat.contains('party') ||
        subCat.contains('party') ||
        cat.contains('special') ||
        subCat.contains('popper') ||
        title.contains('popper') ||
        title.contains('balloon') ||
        subCat.contains('balloon') ||
        title.contains('snow') ||
        tags.contains('party') ||
        tags.contains('party specials');

    bool isGourmet() =>
        cat.contains('gourmet') ||
        subCat.contains('gourmet') ||
        cat.contains('chocolate') ||
        subCat.contains('chocolate') ||
        title.contains('chocolate') ||
        cat.contains('sweet') ||
        tags.contains('gourmet') ||
        tags.contains('chocolate');

    if (catId == 'all') {
      return isTopper() || isAccessories() || isPartySpecials() || isGourmet();
    } else if (catId == 'cake topper') {
      return isTopper();
    } else if (catId == 'cake accessories') {
      return isAccessories();
    } else if (catId == 'party specials') {
      return isPartySpecials();
    } else if (catId == 'gourmet') {
      return isGourmet();
    }
    return false;
  }

  void _proceedToCart({required bool includeAddons}) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    final List<CartAddOn> finalAddons = [];
    if (includeAddons) {
      _selectedAddonQuantities.forEach((prodId, q) {
        if (q > 0) {
          final p = _selectedAddonProducts[prodId];
          if (p != null) {
            finalAddons.add(CartAddOn(product: p, quantity: q));
          }
        }
      });
    }

    cartProvider.addItem(
      product: widget.product,
      quantity: widget.quantity,
      addOns: finalAddons,
    );

    Navigator.pop(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const CartScreen(),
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
                            'Make Celebration Special',
                            style: GoogleFonts.inter(
                              fontSize: 17,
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
                        'Pair your cake with candles, toppers, props & treats',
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

          // Horizontally Scrollable Category Tabs with Circular Icons
          SizedBox(
            height: 84,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _cakeCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 14),
              itemBuilder: (context, index) {
                final cat = _cakeCategories[index];
                final isSelected = _activeCategory == cat['id'];
                final IconData icon = cat['icon'] as IconData;
                final Color color = cat['color'] as Color;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _activeCategory = cat['id'] as String;
                    });
                  },
                  child: SizedBox(
                    width: 68,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 50,
                          height: 50,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? AppTheme.primaryColor
                                : Colors.grey.shade50,
                            border: Border.all(
                              color: isSelected
                                  ? AppTheme.primaryColor
                                  : Colors.grey.shade200,
                              width: isSelected ? 2.0 : 1.2,
                            ),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: AppTheme.primaryColor.withOpacity(0.35),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.02),
                                      blurRadius: 4,
                                      offset: const Offset(0, 1),
                                    ),
                                  ],
                          ),
                          child: Icon(
                            icon,
                            size: 24,
                            color: isSelected ? Colors.white : color,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          cat['name'] as String,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.w500,
                            color: isSelected
                                ? AppTheme.primaryColor
                                : AppTheme.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF0F0F0)),
          const SizedBox(height: 10),

          // Products Grid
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
                          'No add-on items found in this category.',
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
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.65,
                    ),
                    itemBuilder: (context, index) {
                      final item = availableProducts[index];
                      final int qty = _selectedAddonQuantities[item.id] ?? 0;
                      final double discount = item.originalPrice > item.price
                          ? ((item.originalPrice - item.price) / item.originalPrice * 100)
                          : 0;

                      return Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: qty > 0
                                ? AppTheme.primaryColor.withOpacity(0.5)
                                : AppTheme.borderColor,
                            width: qty > 0 ? 1.4 : 1.0,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(qty > 0 ? 0.06 : 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.all(8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Product Image Box with Badge
                            Stack(
                              children: [
                                AspectRatio(
                                  aspectRatio: 1.05,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      color: AppTheme.lightPinkBackground.withOpacity(0.3),
                                      child: AppCachedImage(
                                        imageUrl: item.displayImages.isNotEmpty
                                            ? item.displayImages.first
                                            : '',
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                                if (discount > 0)
                                  Positioned(
                                    top: 4,
                                    left: 4,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 5,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFF2E7D32),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '${discount.round()}% OFF',
                                        style: GoogleFonts.inter(
                                          color: Colors.white,
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),

                            const SizedBox(height: 8),

                            // Title
                            Text(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textPrimary,
                                height: 1.2,
                              ),
                            ),

                            const SizedBox(height: 3),

                            // Subtitle / Subcategory
                            Text(
                              item.subCategory.isNotEmpty
                                  ? item.subCategory
                                  : item.category,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10,
                                color: AppTheme.textSecondary,
                              ),
                            ),

                            const Spacer(),

                            // Price & Add Button Row
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '₹${item.price.toInt()}',
                                      style: GoogleFonts.inter(
                                        fontSize: 13,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                    if (item.originalPrice > item.price)
                                      Text(
                                        '₹${item.originalPrice.toInt()}',
                                        style: GoogleFonts.inter(
                                          fontSize: 9.5,
                                          color: Colors.grey.shade500,
                                          decoration: TextDecoration.lineThrough,
                                        ),
                                      ),
                                  ],
                                ),

                                // ADD BUTTON / QUANTITY CONTROLLER
                                Builder(
                                  builder: (context) {
                                    final int maxStock = item.stock > 0 ? item.stock.toInt() : 999999;
                                    final bool canAdd = item.stock > 0 ? (qty < maxStock) : true;
                                    final bool isOutOfStock = item.stock <= 0;

                                    if (qty == 0) {
                                      return GestureDetector(
                                        onTap: isOutOfStock
                                            ? null
                                            : () {
                                                setState(() {
                                                  _selectedAddonQuantities[item.id] = 1;
                                                  _selectedAddonProducts[item.id] = item;
                                                });
                                              },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4.5,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isOutOfStock ? Colors.grey.shade100 : Colors.white,
                                            borderRadius: BorderRadius.circular(10),
                                            border: Border.all(
                                              color: isOutOfStock ? Colors.grey.shade400 : AppTheme.primaryColor,
                                              width: 1.2,
                                            ),
                                            boxShadow: isOutOfStock
                                                ? []
                                                : [
                                                    BoxShadow(
                                                      color: AppTheme.primaryColor.withOpacity(0.12),
                                                      blurRadius: 4,
                                                      offset: const Offset(0, 2),
                                                    ),
                                                  ],
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                isOutOfStock ? Icons.block : Icons.add,
                                                color: isOutOfStock ? Colors.grey.shade500 : AppTheme.primaryColor,
                                                size: 11,
                                              ),
                                              const SizedBox(width: 2),
                                              Text(
                                                isOutOfStock ? 'OUT' : 'ADD',
                                                style: GoogleFonts.inter(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.bold,
                                                  color: isOutOfStock ? Colors.grey.shade500 : AppTheme.primaryColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      );
                                    }

                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppTheme.primaryColor,
                                        borderRadius: BorderRadius.circular(10),
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppTheme.primaryColor.withOpacity(0.3),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          ),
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
                                              child: Icon(
                                                Icons.remove,
                                                color: Colors.white,
                                                size: 12,
                                              ),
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
                              ],
                            ),
                          ],
                        ),
                      );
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
                  color: Colors.black.withOpacity(0.04),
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
                            '1 Cake + $totalAddonsCount Add-on${totalAddonsCount > 1 ? 's' : ''}',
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
                              'Skip Add-ons',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: () => _proceedToCart(includeAddons: true),
                          icon: const Icon(
                            Icons.shopping_cart_checkout_rounded,
                            color: Colors.white,
                            size: 16,
                          ),
                          label: Text(
                            totalAddonsCount > 0
                                ? 'Continue to Cart ($totalAddonsCount)'
                                : 'Continue to Cart',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            elevation: 0,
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
