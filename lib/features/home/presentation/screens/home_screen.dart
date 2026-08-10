import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/products/presentation/widgets/product_card.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/features/products/presentation/screens/product_list_screen.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/account/presentation/screens/account_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/favorites_screen.dart';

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
      'image': 'https://images.unsplash.com/photo-1526047932273-341f2a7631f9?w=300&q=80',
    },
    {
      'id': 'hamper',
      'name': 'Hampers',
      'image': 'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=300&q=80',
    },
    {
      'id': 'plants',
      'name': 'Plants',
      'image': 'https://images.unsplash.com/photo-1463936575829-25148e1db1b8?w=300&q=80',
    },
    {
      'id': 'cake',
      'name': 'Cakes',
      'image': 'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=300&q=80',
    },
    {
      'id': 'jewellery',
      'name': 'Floral Jewellery',
      'image': 'https://images.unsplash.com/photo-1599643478518-a784e5dc4c8f?w=300&q=80',
    },
    {
      'id': 'pooja',
      'name': 'Pooja Items',
      'image': 'https://images.unsplash.com/photo-1534009502677-4e5080efa8c6?w=300&q=80',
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
      'title': 'Make Every Moment',
      'highlight': 'Extra Special',
      'subtitle': 'With Fresh Luxury Flowers',
      'image': 'https://images.unsplash.com/photo-1526047932273-341f2a7631f9?w=600&q=80',
    },
    {
      'title': 'Midnight Delivery',
      'highlight': 'Surprise Them',
      'subtitle': 'Delivered at 12:00 AM sharp',
      'image': 'https://images.unsplash.com/photo-1563241527-3004b7be0ffd?w=600&q=80',
    },
    {
      'title': 'Luxury Hampers',
      'highlight': 'Curated Gifts',
      'subtitle': 'Chocolates, Cakes & Blooms',
      'image': 'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=600&q=80',
    },
  ];

  List<Product>? _realDbProducts;
  bool _isLoadingProducts = true;

  @override
  void initState() {
    super.initState();
    _fetchRealProducts();
  }

  void _fetchRealProducts() async {
    try {
      final products = await ApiService.fetchProductsFromDb();
      if (mounted) {
        setState(() {
          _realDbProducts = products;
          _isLoadingProducts = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _realDbProducts = [];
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
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ProductListScreen(
              category: cat['id']!,
              categoryDisplayName: cat['name']!,
            ),
          ),
        );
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
              child: Image.network(
                cat['image']!,
                fit: BoxFit.cover,
                errorBuilder: (c, e, s) => const Icon(Icons.local_florist, color: AppTheme.primaryColor),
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

  Widget _buildSectionHeader(String title, {VoidCallback? onViewAll}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          if (onViewAll != null)
            GestureDetector(
              onTap: onViewAll,
              child: Text(
                'View all',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildHorizontalProductList(List<Product> products) {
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

    if (products.isEmpty) return const SizedBox.shrink();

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
    final bestSellerProducts = displayProducts.where((p) => p.tags.contains('bestseller')).toList();
    final featuredProducts = displayProducts.where((p) => p.tags.contains('featured')).isNotEmpty
        ? displayProducts.where((p) => p.tags.contains('featured')).toList()
        : displayProducts.take(6).toList();
    final bestSellers = bestSellerProducts.isNotEmpty
        ? bestSellerProducts
        : displayProducts.skip(featuredProducts.length).take(6).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        toolbarHeight: 68,
        automaticallyImplyLeading: false,
        title: Row(
          children: [
            // Logo Image at Left of Branding
            Image.asset(
              'assets/images/logo.png',
              height: 42,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.local_florist,
                color: AppTheme.primaryColor,
                size: 30,
              ),
            ),
            const SizedBox(width: 8),
            // Designer Branding Typography
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'FLOWER',
                  style: GoogleFonts.playfairDisplay(
                    color: AppTheme.primaryColor,
                    fontSize: 19.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    height: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'S T U D I O',
                  style: GoogleFonts.playfairDisplay(
                    color: const Color(0xFF2E7D32), // Dhani Green #2E7D32
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3.0,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          // My Account Icon
          IconButton(
            icon: const Icon(Icons.person_outline_rounded, color: AppTheme.textPrimary, size: 26),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const AccountScreen()),
              );
            },
          ),

          // Cart Icon Button with Red Circle Badge Counter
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Rounded Search Bar (Matches Attached Image Exactly)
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

            // Hero Banner Carousel (Matches Mockup Image Exactly)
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
                            child: Image.network(
                              banner['image']!,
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

            const SizedBox(height: 20),

            // Shop by Category Grid
            _buildSectionHeader('Shop by Category', onViewAll: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const ProductListScreen(category: 'All', categoryDisplayName: 'All Categories'),
                ),
              );
            }),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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

            if (_isLoadingProducts || featuredProducts.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSectionHeader('Featured Products', onViewAll: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProductListScreen(category: 'All', categoryDisplayName: 'Featured Products'),
                  ),
                );
              }),
              _buildHorizontalProductList(featuredProducts),
            ],

            if (_isLoadingProducts || bestSellers.isNotEmpty) ...[
              const SizedBox(height: 16),
              _buildSectionHeader('Best Sellers', onViewAll: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (context) => const ProductListScreen(category: 'All', categoryDisplayName: 'Best Sellers'),
                  ),
                );
              }),
              _buildHorizontalProductList(bestSellers),
            ],

            const SizedBox(height: 24),
          ],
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
