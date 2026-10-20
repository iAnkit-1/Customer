import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/features/products/presentation/widgets/product_card.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/core/widgets/product_card_shimmer.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/home/presentation/screens/daily_flowers_screen.dart';
import 'package:flower_studio/features/home/presentation/screens/custom_orders_screen.dart';
import 'package:flower_studio/features/navigation/presentation/screens/main_navigation_screen.dart';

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
  String _selectedSubCategory = 'All';
  String _selectedOccasion = 'All';
  String _selectedSort = 'relevance';
  String? _selectedFilterTag;
  double? _maxPriceFilter;
  bool _sameDayOnly = false;
  bool _inStockOnly = false;

  List<Product>? _realDbProducts;
  bool _isLoading = true;

  final List<Map<String, String>> _categories = [
    {
      'id': 'All',
      'name': 'All Gifts',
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

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.initialSearchQuery ?? '');
    _selectedCategory = widget.category.isEmpty ? 'All' : widget.category;
    _selectedFilterTag = widget.filterTag;
    
    // Check if products are already cached in memory
    final cached = ApiService.cachedProducts;
    if (cached != null && cached.isNotEmpty) {
      _realDbProducts = cached;
      _isLoading = false;
    } else {
      _isLoading = true;
      _fetchProducts();
    }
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

  List<String> _getSubcategoriesForCategory(String catId) {
    final clean = catId.toLowerCase().trim();
    Set<String> subcats = {'All'};

    if (_realDbProducts != null) {
      for (final p in _realDbProducts!) {
        final pCat = p.category.toLowerCase().trim();
        final isAddonOrAccessory = pCat == 'cake accessories' ||
            pCat == 'cake accessory' ||
            pCat == 'cake topper' ||
            pCat == 'cake toppers' ||
            pCat == 'greeting card' ||
            pCat == 'greeting cards';

        bool matches = false;
        if (clean == 'all') {
          matches = !isAddonOrAccessory;
        } else if (clean == 'cake' || clean == 'cakes') {
          matches = (pCat == 'cake' || pCat == 'cakes') && !isAddonOrAccessory;
        } else {
          matches = pCat == clean || pCat.replaceAll(' ', '') == clean.replaceAll(' ', '');
        }

        if (matches && p.subCategory.trim().isNotEmpty) {
          subcats.add(p.subCategory.trim());
        }
      }
    }

    if (clean == 'flower') {
      subcats.addAll(['Roses', 'Bouquets', 'Carnations', 'Lilies', 'Orchids', 'Exotic Blooms']);
    } else if (clean == 'hamper') {
      subcats.addAll(['Chocolate Hampers', 'Gourmet Gift Boxes', 'Dry Fruits', 'Celebration Combos']);
    } else if (clean == 'plants') {
      subcats.addAll(['Indoor Plants', 'Air Purifying', 'Succulents', 'Bonsai', 'Money Plants']);
    } else if (clean == 'cake' || clean == 'cakes') {
      subcats.addAll(['Chocolate Truffle', 'Red Velvet', 'Black Forest', 'Cheesecake', 'Photo Cakes']);
    } else if (clean == 'jewellery') {
      subcats.addAll(['Haldi Sets', 'Mehendi Jewellery', 'Floral Tiara', 'Floral Bangles', 'Earrings']);
    } else if (clean == 'gift' || clean == 'gifts') {
      subcats.addAll(['Personalized Gifts', 'Greeting Mugs', 'Photo Frames', 'Soft Toys', 'Scented Candles']);
    } else if (clean == 'combo pack' || clean == 'combo') {
      subcats.addAll(['Flowers & Cake', 'Flowers & Chocolates', 'Cake & Teddy', 'Mega Celebration Combo']);
    } else if (clean == 'party specials' || clean == 'party special') {
      subcats.addAll(['Party Poppers', 'Snow Spray', 'Celebration Balloons', 'Sparkle Candles', 'Banners']);
    } else if (clean == 'pooja') {
      subcats.addAll(['Fresh Garlands', 'Temple Flowers', 'Puja Samagri', 'Marigold Strings', 'Lotus']);
    }

    return subcats.toList();
  }

  void _showSortBottomSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Sort Products',
                          style: GoogleFonts.inter(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.pop(context),
                        ),
                      ],
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 8),
                    _buildSortOption('relevance', 'Popularity / Relevance', Icons.auto_awesome_rounded, setModalState),
                    _buildSortOption('price_asc', 'Price: Low to High', Icons.arrow_upward_rounded, setModalState),
                    _buildSortOption('price_desc', 'Price: High to Low', Icons.arrow_downward_rounded, setModalState),
                    _buildSortOption('rating_desc', 'Customer Rating (High to Low)', Icons.star_rounded, setModalState),
                    _buildSortOption('discount_desc', 'Discount (% Off)', Icons.percent_rounded, setModalState),
                    _buildSortOption('newest', 'Newest Arrivals', Icons.fiber_new_rounded, setModalState),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSortOption(String value, String label, IconData icon, StateSetter setModalState) {
    final isSelected = _selectedSort == value;
    return InkWell(
      onTap: () {
        setModalState(() {
          _selectedSort = value;
        });
        setState(() {});
        Navigator.pop(context);
      },
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        child: Row(
          children: [
            Icon(icon, size: 20, color: isSelected ? AppTheme.primaryColor : Colors.grey.shade600),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
                ),
              ),
            ),
            if (isSelected)
              const Icon(Icons.check_circle_rounded, color: AppTheme.primaryColor, size: 20)
            else
              Icon(Icons.circle_outlined, color: Colors.grey.shade400, size: 20),
          ],
        ),
      ),
    );
  }

  void _showSubCategoryBottomSheet() {
    final subcategories = _getSubcategoriesForCategory(_selectedCategory);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Select Sub-Category',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: subcategories.map((subcat) {
                    final isSelected = _selectedSubCategory.toLowerCase() == subcat.toLowerCase();
                    return ChoiceChip(
                      label: Text(subcat),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                      ),
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                        ),
                      ),
                      onSelected: (selected) {
                        setState(() {
                          _selectedSubCategory = selected ? subcat : 'All';
                        });
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showFiltersBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Filters',
                          style: GoogleFonts.inter(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            setModalState(() {
                              _selectedFilterTag = null;
                              _maxPriceFilter = null;
                              _sameDayOnly = false;
                              _inStockOnly = false;
                              _selectedOccasion = 'All';
                            });
                            setState(() {});
                          },
                          child: Text(
                            'Reset All',
                            style: GoogleFonts.inter(
                              color: AppTheme.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SizedBox(height: 10),

                    // Quick Tag Filters
                    Text(
                      'Highlights & Tags',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip('Featured', _selectedFilterTag == 'Featured', () {
                          setModalState(() {
                            _selectedFilterTag = _selectedFilterTag == 'Featured' ? null : 'Featured';
                          });
                        }),
                        _buildFilterChip('Best Seller', _selectedFilterTag == 'Best Seller', () {
                          setModalState(() {
                            _selectedFilterTag = _selectedFilterTag == 'Best Seller' ? null : 'Best Seller';
                          });
                        }),
                        _buildFilterChip('⚡ 60-Min Same Day', _sameDayOnly, () {
                          setModalState(() {
                            _sameDayOnly = !_sameDayOnly;
                          });
                        }),
                        _buildFilterChip('In Stock Only', _inStockOnly, () {
                          setModalState(() {
                            _inStockOnly = !_inStockOnly;
                          });
                        }),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Price Range
                    Text(
                      'Budget Range',
                      style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip('Under ₹499', _maxPriceFilter == 499, () {
                          setModalState(() {
                            _maxPriceFilter = _maxPriceFilter == 499 ? null : 499;
                          });
                        }),
                        _buildFilterChip('Under ₹999', _maxPriceFilter == 999, () {
                          setModalState(() {
                            _maxPriceFilter = _maxPriceFilter == 999 ? null : 999;
                          });
                        }),
                        _buildFilterChip('Under ₹1,999', _maxPriceFilter == 1999, () {
                          setModalState(() {
                            _maxPriceFilter = _maxPriceFilter == 1999 ? null : 1999;
                          });
                        }),
                        _buildFilterChip('Luxury (₹2,000+)', _maxPriceFilter == 2000, () {
                          setModalState(() {
                            _maxPriceFilter = _maxPriceFilter == 2000 ? null : 2000;
                          });
                        }),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Apply Button
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: ElevatedButton(
                        onPressed: () {
                          setState(() {});
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Text(
                          'Apply Filters',
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showOccasionBottomSheet() {
    final occasions = [
      'All',
      'Birthday',
      'Anniversary',
      'Wedding',
      'Love & Romance',
      'Festive / Diwali / Pooja',
      'Congratulations',
      'Get Well Soon',
      'Sympathy',
    ];

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Select Occasion',
                      style: GoogleFonts.inter(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close_rounded, size: 20),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const Divider(height: 1),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: occasions.map((occ) {
                    final isSelected = _selectedOccasion.toLowerCase() == occ.toLowerCase();
                    return ChoiceChip(
                      label: Text(occ),
                      selected: isSelected,
                      selectedColor: AppTheme.primaryColor,
                      labelStyle: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? Colors.white : AppTheme.textPrimary,
                      ),
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(
                          color: isSelected ? AppTheme.primaryColor : Colors.transparent,
                        ),
                      ),
                      onSelected: (selected) {
                        setState(() {
                          _selectedOccasion = selected ? occ : 'All';
                        });
                        Navigator.pop(context);
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildFilterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppTheme.primaryColor.withValues(alpha: 0.12) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppTheme.primaryColor : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildCircleCategoryItem(Map<String, String> cat) {
    final catId = cat['id']!;
    final isSelected = _selectedCategory.toLowerCase() == catId.toLowerCase() ||
        (_selectedCategory == 'All' && catId == 'All');

    return GestureDetector(
      onTap: () {
        if (catId == 'daily') {
          DailyFlowersScreen.open(context);
        } else if (catId == 'custom') {
          CustomOrdersScreen.open(context);
        } else {
          setState(() {
            _selectedCategory = catId;
            _selectedSubCategory = 'All';
          });
        }
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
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
                          color: AppTheme.primaryColor.withValues(alpha: 0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : [],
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

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final allProducts = _realDbProducts ?? [];
    final String query = _searchController.text.toLowerCase().trim();

    List<Product> filteredProducts = allProducts.where((product) {
      final cleanCat = product.category.toLowerCase().trim();
      final isAddonOrAccessory = cleanCat == 'cake accessories' ||
          cleanCat == 'cake accessory' ||
          cleanCat == 'cake topper' ||
          cleanCat == 'cake toppers' ||
          cleanCat == 'greeting card' ||
          cleanCat == 'greeting cards';

      // 1. Category Filter
      final selectedCatClean = _selectedCategory.toLowerCase().trim();
      bool matchesCategory = false;

      if (selectedCatClean == 'all') {
        // "All Gifts" excludes cake accessories, cake toppers, greeting cards
        matchesCategory = !isAddonOrAccessory;
      } else if (selectedCatClean == 'cake' || selectedCatClean == 'cakes') {
        // Strictly only cake/cakes, NEVER cake accessories or cake toppers
        matchesCategory = (cleanCat == 'cake' || cleanCat == 'cakes') && !isAddonOrAccessory;
      } else {
        // Other categories (e.g. flower, hamper, plants, jewellery, gift, etc.)
        matchesCategory = cleanCat == selectedCatClean ||
            cleanCat.replaceAll(' ', '') == selectedCatClean.replaceAll(' ', '');
      }

      // 2. Subcategory Filter
      final matchesSubCat = _selectedSubCategory == 'All' ||
          product.subCategory.toLowerCase().contains(_selectedSubCategory.toLowerCase()) ||
          _selectedSubCategory.toLowerCase().contains(product.subCategory.toLowerCase());

      // 3. Occasion Filter
      final matchesOccasion = _selectedOccasion == 'All' ||
          product.occasions.any((occ) => occ.toLowerCase().contains(_selectedOccasion.toLowerCase()));

      // 4. Search Query
      final matchesSearch = query.isEmpty ||
          product.title.toLowerCase().contains(query) ||
          product.description.toLowerCase().contains(query) ||
          product.category.toLowerCase().contains(query) ||
          product.subCategory.toLowerCase().contains(query);

      // 5. Tag Filter
      final matchesTag = _selectedFilterTag == null || _selectedFilterTag!.isEmpty ||
          (_selectedFilterTag!.toLowerCase().replaceAll(' ', '') == 'featured'
              ? product.isFeatured
              : _selectedFilterTag!.toLowerCase().replaceAll(' ', '').contains('bestseller')
                  ? product.isBestSeller
                  : product.tags.any((t) => t.trim().toLowerCase() == _selectedFilterTag!.trim().toLowerCase()));

      // 6. Same Day Delivery Filter
      final matchesSameDay = !_sameDayOnly || product.isSameDayDelivery;

      // 7. Stock Filter
      final matchesStock = !_inStockOnly || product.stock > 0;

      // 8. Price Filter
      bool matchesPrice = true;
      if (_maxPriceFilter != null) {
        if (_maxPriceFilter == 2000) {
          matchesPrice = product.salePrice >= 2000;
        } else {
          matchesPrice = product.salePrice <= _maxPriceFilter!;
        }
      }

      return matchesCategory &&
          matchesSubCat &&
          matchesOccasion &&
          matchesSearch &&
          matchesTag &&
          matchesSameDay &&
          matchesStock &&
          matchesPrice;
    }).toList();

    // Sorting
    switch (_selectedSort) {
      case 'price_asc':
        filteredProducts.sort((a, b) => a.salePrice.compareTo(b.salePrice));
        break;
      case 'price_desc':
        filteredProducts.sort((a, b) => b.salePrice.compareTo(a.salePrice));
        break;
      case 'rating_desc':
        filteredProducts.sort((a, b) => b.ratings.compareTo(a.ratings));
        break;
      case 'discount_desc':
        filteredProducts.sort((a, b) => b.discountPercentage.compareTo(a.discountPercentage));
        break;
      default:
        // Default relevance
        break;
    }

    final hasActiveFilter = _selectedFilterTag != null ||
        _maxPriceFilter != null ||
        _sameDayOnly ||
        _inStockOnly ||
        _selectedOccasion != 'All' ||
        _selectedSubCategory != 'All' ||
        _selectedSort != 'relevance';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        automaticallyImplyLeading: false,
        leadingWidth: 46,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary, size: 24),
          onPressed: () {
            if (Navigator.canPop(context)) {
              Navigator.pop(context);
            } else {
              Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (context) => const MainNavigationScreen(initialIndex: 0),
                ),
              );
            }
          },
        ),
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 6),
          child: SizedBox(
            height: 42,
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.inter(fontSize: 13.5, color: AppTheme.textPrimary),
              textAlignVertical: TextAlignVertical.center,
              decoration: InputDecoration(
                hintText: 'Search flowers, hampers, cakes...',
                hintStyle: GoogleFonts.inter(color: Colors.grey.shade400, fontSize: 13.5),
                prefixIcon: const Icon(Icons.search_rounded, color: Color(0xFF757575), size: 20),
                prefixIconConstraints: const BoxConstraints(minWidth: 40, minHeight: 40),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary, size: 18),
                        splashRadius: 18,
                        onPressed: () {
                          _searchController.clear();
                          setState(() {});
                        },
                      )
                    : null,
                suffixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
                filled: true,
                fillColor: const Color(0xFFF4F4F6),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1.0),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: Color(0xFFE5E5EA), width: 1.0),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(22),
                  borderSide: const BorderSide(color: Color(0xFFD1D1D6), width: 1.2),
                ),
              ),
            ),
          ),
        ),
        actions: [
          // Shopping Cart with Badge Counter (Matches Home Screen Header)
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
                  if (cartProvider.items.isNotEmpty)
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
      body: Column(
        children: [
          // ═══════════════════════════════════════════════════════════════
          // STICKY FILTER BAR (Sort, Sub-Category, Occasion, Filters)
          // ═══════════════════════════════════════════════════════════════
          Container(
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: Colors.grey.shade200, width: 1),
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                // 1. Sort Button
                Expanded(
                  child: InkWell(
                    onTap: _showSortBottomSheet,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.swap_vert_rounded,
                            size: 16,
                            color: _selectedSort != 'relevance' ? AppTheme.primaryColor : AppTheme.textPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Sort',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: _selectedSort != 'relevance' ? FontWeight.bold : FontWeight.w500,
                              color: _selectedSort != 'relevance' ? AppTheme.primaryColor : AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Container(height: 20, width: 1, color: Colors.grey.shade300),

                // 2. Sub-Category Button
                Expanded(
                  child: InkWell(
                    onTap: _showSubCategoryBottomSheet,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _selectedSubCategory == 'All' ? 'Category' : _selectedSubCategory,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: _selectedSubCategory != 'All' ? FontWeight.bold : FontWeight.w500,
                                color: _selectedSubCategory != 'All' ? AppTheme.primaryColor : AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: _selectedSubCategory != 'All' ? AppTheme.primaryColor : Colors.grey.shade700,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Container(height: 20, width: 1, color: Colors.grey.shade300),

                // 3. Occasion Button
                Expanded(
                  child: InkWell(
                    onTap: _showOccasionBottomSheet,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              _selectedOccasion == 'All' ? 'Occasion' : _selectedOccasion,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: _selectedOccasion != 'All' ? FontWeight.bold : FontWeight.w500,
                                color: _selectedOccasion != 'All' ? AppTheme.primaryColor : AppTheme.textPrimary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 16,
                            color: _selectedOccasion != 'All' ? AppTheme.primaryColor : Colors.grey.shade700,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                Container(height: 20, width: 1, color: Colors.grey.shade300),

                // 4. Filters Button
                Expanded(
                  child: InkWell(
                    onTap: _showFiltersBottomSheet,
                    child: Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.tune_rounded,
                            size: 14,
                            color: (_selectedFilterTag != null || _maxPriceFilter != null || _sameDayOnly || _inStockOnly)
                                ? AppTheme.primaryColor
                                : AppTheme.textPrimary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Filters',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: (_selectedFilterTag != null || _maxPriceFilter != null || _sameDayOnly || _inStockOnly)
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                              color: (_selectedFilterTag != null || _maxPriceFilter != null || _sameDayOnly || _inStockOnly)
                                  ? AppTheme.primaryColor
                                  : AppTheme.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ═══════════════════════════════════════════════════════════════
          // HORIZONTALLY SCROLLABLE CIRCULAR CATEGORY ROW
          // ═══════════════════════════════════════════════════════════════
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SizedBox(
              height: 84,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                itemCount: _categories.length,
                itemBuilder: (context, index) {
                  return _buildCircleCategoryItem(_categories[index]);
                },
              ),
            ),
          ),

          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F1F1)),

          // ═══════════════════════════════════════════════════════════════
          // PRODUCT GRID
          // ═══════════════════════════════════════════════════════════════
          Expanded(
            child: Container(
              color: const Color(0xFFF7F7F8),
              child: (_isLoading || _realDbProducts == null || (_realDbProducts!.isEmpty && !hasActiveFilter && _searchController.text.trim().isEmpty))
                  ? ProductCardShimmer.grid(count: 6)
                  : filteredProducts.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off_rounded, size: 56, color: Colors.grey.shade400),
                                const SizedBox(height: 12),
                                Text(
                                  'No gifts found',
                                  style: GoogleFonts.inter(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Try adjusting your search query, filters, or selected category.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.inter(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary,
                                  ),
                                ),
                                if (hasActiveFilter) ...[
                                  const SizedBox(height: 14),
                                  ElevatedButton(
                                    onPressed: () {
                                      setState(() {
                                        _selectedCategory = 'All';
                                        _selectedSubCategory = 'All';
                                        _selectedOccasion = 'All';
                                        _selectedFilterTag = null;
                                        _maxPriceFilter = null;
                                        _sameDayOnly = false;
                                        _inStockOnly = false;
                                        _selectedSort = 'relevance';
                                        _searchController.clear();
                                      });
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppTheme.primaryColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                    ),
                                    child: const Text('Clear Filters'),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : GridView.builder(
                          padding: const EdgeInsets.fromLTRB(10, 10, 10, 30),
                          itemCount: filteredProducts.length,
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 0.65,
                          ),
                          itemBuilder: (context, index) {
                            return ProductCard(product: filteredProducts[index]);
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}
