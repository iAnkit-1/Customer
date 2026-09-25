import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/products/presentation/widgets/product_card.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';

class ProductListScreen extends StatefulWidget {
  final String category;
  final String categoryDisplayName;
  final String? initialSearchQuery;
  final String? filterTag;
  final bool showBackButton;

  const ProductListScreen({
    super.key,
    required this.category,
    required this.categoryDisplayName,
    this.initialSearchQuery,
    this.filterTag,
    this.showBackButton = true,
  });

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  late TextEditingController _searchController;
  late String _selectedCategory;
  List<Product>? _realDbProducts;
  bool _isLoading = true;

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
      'id': 'pooja',
      'name': 'Pooja Items',
      'image': 'https://m.media-amazon.com/images/I/71sAyOPIfIL._SL1500_.jpg',
    },
    {
      'id': 'daily',
      'name': 'Daily Flower',
      'image': 'https://images.unsplash.com/photo-1563241527-3004b7be0ffd?w=300&q=80',
    },
    {
      'id': 'custom',
      'name': 'Custom Orders',
      'image': 'https://images.unsplash.com/photo-1513151233558-d860c5398176?w=300&q=80',
    },
  ];

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery ?? '');
    _selectedCategory = widget.category;
    _fetchProducts();
  }

  void _fetchProducts() async {
    try {
      final products = await ApiService.fetchProductsFromDb();
      if (mounted) {
        setState(() {
          _realDbProducts = products;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildCategoryItem(Map<String, String> cat) {
    final isSelected = _selectedCategory.toLowerCase() == cat['id']!.toLowerCase();

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedCategory = isSelected ? 'All' : cat['id']!;
        });
      },
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isSelected ? AppTheme.primaryColor : AppTheme.borderColor,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
              fontSize: 11,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  String get _headerTitle {
    final cat = _selectedCategory.toLowerCase();
    switch (cat) {
      case 'flower':
        return 'All Flowers';
      case 'hamper':
        return 'All Hampers';
      case 'plants':
        return 'All Plants';
      case 'cake':
        return 'All Cakes';
      case 'jewellery':
        return 'All Floral Jewellery';
      case 'pooja':
        return 'All Pooja Items';
      case 'daily':
        return 'All Daily Flowers';
      case 'custom':
        return 'All Custom Orders';
      default:
        return widget.categoryDisplayName.isNotEmpty && widget.categoryDisplayName != 'All'
            ? '${widget.categoryDisplayName}'
            : 'All Gifts';
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    final allProducts = _realDbProducts ?? [];
    final String query = _searchController.text.toLowerCase().trim();

    List<Product> filteredProducts = allProducts.where((product) {
      final matchesCategory = _selectedCategory == 'All' || 
          product.category.toLowerCase() == _selectedCategory.toLowerCase();
      final matchesSearch = query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query);
      final matchesTag = widget.filterTag == null || widget.filterTag!.isEmpty ||
          (widget.filterTag!.toLowerCase().replaceAll(' ', '') == 'featured'
              ? product.isFeatured
              : widget.filterTag!.toLowerCase().replaceAll(' ', '').contains('bestseller')
                  ? product.isBestSeller
                  : product.tags.any((t) => t.trim().toLowerCase() == widget.filterTag!.trim().toLowerCase()));
      return matchesCategory && matchesSearch && matchesTag;
    }).toList();

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _headerTitle,
          style: GoogleFonts.inter(
            color: AppTheme.textPrimary,
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          // Shopping Cart Icon with Badge Counter (Matches Attached Image)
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
                    icon: const Icon(Icons.shopping_cart_outlined, color: AppTheme.primaryColor, size: 24),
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
          const SizedBox(width: 4),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 90),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Search Bar & Filter Icon Row (Matches Attached Image)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: const Color(0xFFF1F1F1), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          Icon(Icons.search_rounded, color: Colors.grey.shade500, size: 20),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) {
                                setState(() {});
                              },
                              decoration: InputDecoration(
                                hintText: 'Search gifts, hampers, flowers...',
                                hintStyle: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 13),
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                                isDense: true,
                                contentPadding: EdgeInsets.zero,
                              ),
                            ),
                          ),
                          if (_searchController.text.isNotEmpty)
                            GestureDetector(
                              onTap: () {
                                _searchController.clear();
                                setState(() {});
                              },
                              child: const Icon(Icons.close_rounded, color: AppTheme.textSecondary, size: 18),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Circular Filter Icon Button
                  GestureDetector(
                    onTap: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Filter options opened!', style: GoogleFonts.inter()),
                          backgroundColor: AppTheme.primaryColor,
                          duration: const Duration(seconds: 1),
                        ),
                      );
                    },
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(color: const Color(0xFFF1F1F1), width: 1.2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.02),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Center(
                        child: Icon(Icons.tune_rounded, color: AppTheme.primaryColor, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 8 Category Items Grid (2 Rows x 4 Columns - Matches Attached Image)
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              itemCount: _categories.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 12,
                mainAxisSpacing: 16,
                childAspectRatio: 0.76,
              ),
              itemBuilder: (context, index) {
                return _buildCategoryItem(_categories[index]);
              },
            ),

            const SizedBox(height: 16),

            // Gifts for Every Occasion Promo Banner (Matches Attached Image)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF0F5),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.accentPink.withOpacity(0.6)),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.primaryColor.withOpacity(0.05),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 55,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Gifts for Every Occasion',
                          style: GoogleFonts.inter(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w900,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Beautiful. Thoughtful. Timeless.',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: AppTheme.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () {},
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.primaryColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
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
                      borderRadius: BorderRadius.circular(16),
                      child: Image.network(
                        'https://giftcarnation.com/cdn/shop/products/Christmas_Gift_Hamper.png?v=1731157197',
                        fit: BoxFit.cover,
                        height: 110,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Trending Now Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Trending Now',
                    style: GoogleFonts.inter(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                  Text(
                    'View all',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            // 2-Column Floating Product Grid (Matches Attached Image)
            _isLoading
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Center(
                      child: CircularProgressIndicator(color: AppTheme.primaryColor),
                    ),
                  )
                : filteredProducts.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 40),
                          child: Text(
                            'No products found.',
                            style: GoogleFonts.inter(color: AppTheme.textSecondary),
                          ),
                        ),
                      )
                    : GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: filteredProducts.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 14,
                          mainAxisSpacing: 14,
                          childAspectRatio: 0.64,
                        ),
                        itemBuilder: (context, index) {
                          return ProductCard(product: filteredProducts[index]);
                        },
                      ),
          ],
        ),
      ),
    );
  }
}
