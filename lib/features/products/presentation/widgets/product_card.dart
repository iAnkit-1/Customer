import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/favorites_provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/products/presentation/screens/product_detail_screen.dart';

class ProductCard extends StatefulWidget {
  final Product product;
  final bool isHorizontalCard;

  const ProductCard({
    super.key,
    required this.product,
    this.isHorizontalCard = false,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  @override
  Widget build(BuildContext context) {
    final product = widget.product;
    final double discount = product.originalPrice > product.price
        ? ((product.originalPrice - product.price) / product.originalPrice * 100)
        : 0;

    return GestureDetector(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ProductDetailScreen(product: product),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.borderColor, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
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
            // 1. Image Box with Wishlist Heart Button
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 1.0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      color: AppTheme.lightPinkBackground.withValues(alpha: 0.3),
                      child: _AutoImageSlider(imageUrls: product.displayImages),
                    ),
                  ),
                ),

                // Wishlist Heart Button (Connected to FavoritesProvider)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Consumer<FavoritesProvider>(
                    builder: (context, favProvider, child) {
                      final isFav = favProvider.isFavorite(product.id);
                      return GestureDetector(
                        onTap: () async {
                          final isAdded = await favProvider.toggleFavorite(product);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).hideCurrentSnackBar();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  isAdded ? 'Added to Favorites ❤️' : 'Removed from Favorites',
                                  style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600),
                                ),
                                backgroundColor: AppTheme.primaryColor,
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, 2)),
                            ],
                          ),
                          child: Icon(
                            isFav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                            color: isFav ? AppTheme.primaryColor : Colors.grey.shade600,
                            size: 16,
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // Bestseller tag overlay
                if (product.tags.contains('bestseller'))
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

                // Floating compact - + quantity controller on bottom right of product image
                Positioned(
                  bottom: 6,
                  right: 6,
                  child: Consumer<CartProvider>(
                    builder: (context, cartProvider, child) {
                      final itemInCart = cartProvider.items.firstWhere(
                        (item) => item.product.id == product.id,
                        orElse: () => CartItem(product: product, quantity: 0),
                      );
                      final int currentQty = itemInCart.quantity;
                      final bool isNotify = product.isNotifyOnly;
                      final int maxStock = product.stock > 0 ? product.stock.toInt() : 0;
                      final bool canAdd = product.isAvailableForPurchase && (currentQty < maxStock);

                      // Availability rules:
                      // 1. If availability is 'request order', show green 'Request' badge
                      // 2. If out of stock, show green 'Notify' badge
                      if (product.isRequestOrder) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductDetailScreen(product: product),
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

                      if (product.isOutOfStockItem) {
                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => ProductDetailScreen(product: product),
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

                      if (currentQty == 0) {
                        return GestureDetector(
                          onTap: () {
                            cartProvider.addItem(product: product);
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
                                if (currentQty > 1) {
                                  cartProvider.updateQuantityByProductId(product.id, currentQty - 1);
                                } else {
                                  cartProvider.removeProductById(product.id);
                                }
                              },
                              child: const Padding(
                                padding: EdgeInsets.symmetric(horizontal: 4),
                                child: Icon(Icons.remove, color: Colors.white, size: 12),
                              ),
                            ),
                            Text(
                              currentQty.toString(),
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            GestureDetector(
                              onTap: canAdd
                                  ? () {
                                      cartProvider.addItem(product: product);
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

            // 2. Title description
            Text(
              product.title,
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

            // 3. Price & Rating Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Price & Discount
                Flexible(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '₹${product.price.toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      if (product.originalPrice > product.price) ...[
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            '₹${product.originalPrice.toStringAsFixed(0)}',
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
                      product.rating.toString(),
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
        color: const Color(0xFFFFF0F5),
        child: const Center(
          child: Icon(
            Icons.local_florist_rounded,
            color: AppTheme.primaryColor,
            size: 28,
          ),
        ),
      );
    }
    return PageView.builder(
      controller: _pageController,
      itemCount: widget.imageUrls.length,
      onPageChanged: (index) {
        setState(() {
          _currentPage = index;
        });
      },
      itemBuilder: (context, index) {
        return Center(
          child: AppCachedImage(
            imageUrl: widget.imageUrls[index],
            fit: BoxFit.contain,
          ),
        );
      },
    );
  }
}
