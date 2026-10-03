import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/core/utils/auth_guard.dart';
import 'package:flower_studio/features/checkout/presentation/screens/checkout_details_screen.dart';
import 'package:flower_studio/features/products/presentation/screens/product_list_screen.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  String _selectedCategory = 'General Gifting';
  final Map<int, TextEditingController> _cakeMessageControllers = {};

  final List<String> _categories = [
    'General Gifting',
    'Father\'s Day',
    'Birthday',
    'Anniversary',
  ];

  final List<Map<String, dynamic>> _allGreetingCards = [
    {
      'name': 'Message Card',
      'price': 0.0,
      'image': 'message_card',
      'category': 'General Gifting',
    },
    {
      'name': 'Thankyou Premium Greeting Card',
      'price': 95.0,
      'image': 'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=200&q=80',
      'category': 'General Gifting',
    },
    {
      'name': 'You Mean the World to me Card',
      'price': 95.0,
      'image': 'https://images.unsplash.com/photo-1516589178581-6cd7833ae3b2?w=200&q=80',
      'category': 'General Gifting',
    },
    {
      'name': 'Best Wishes Card',
      'price': 75.0,
      'image': 'https://images.unsplash.com/photo-1607344645866-009c320b63e0?w=200&q=80',
      'category': 'General Gifting',
    },
    {
      'name': 'Warm Birthday Wishes Card',
      'price': 85.0,
      'image': 'https://images.unsplash.com/photo-1530103862676-de8c9debad1d?w=200&q=80',
      'category': 'Birthday',
    },
    {
      'name': 'Happy Father\'s Day Classic Card',
      'price': 99.0,
      'image': 'https://images.unsplash.com/photo-1561181286-d3fee7d55364?w=200&q=80',
      'category': 'Father\'s Day',
    },
    {
      'name': 'Best Dad Ever Card',
      'price': 95.0,
      'image': 'https://images.unsplash.com/photo-1626806787461-102c1bfaaea1?w=200&q=80',
      'category': 'Father\'s Day',
    },
    {
      'name': 'Anniversary Love Card',
      'price': 95.0,
      'image': 'https://images.unsplash.com/photo-1518199266791-5375a83190b7?w=200&q=80',
      'category': 'Anniversary',
    },
  ];

  @override
  void dispose() {
    for (var controller in _cakeMessageControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _showRemoveConfirmationDialog(BuildContext context, int index, String title) {
    showDialog(
      context: context,
      builder: (ctx) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          backgroundColor: Colors.white,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.delete_outline, color: Colors.pink, size: 44),
                const SizedBox(height: 12),
                Text(
                  'Remove Item',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Do you really want to remove "$title" from your cart?',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    // Left button: Remove with pink border
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                          Provider.of<CartProvider>(context, listen: false).removeItem(index);
                        },
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: Colors.pink, width: 1.5),
                          foregroundColor: Colors.pink,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Remove',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.pink,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Right button: Cancel filled pink button
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          Navigator.of(ctx).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.pink,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        child: Text(
                          'Cancel',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _onProceedPressed() {
    AuthGuard.requireAuth(
      context,
      onAuthenticated: () {
        if (mounted) {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const CheckoutDetailsScreen()),
          );
        }
      },
    );
  }

  void _showGreetingCardBottomSheet(BuildContext context, Map<String, dynamic> initialCard) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return _GreetingCardModal(
          initialCard: initialCard,
          allCards: _allGreetingCards,
          categories: _categories,
          onSave: (name, price, imageUrl, message, anonymous, blank) {
            final cartProvider = Provider.of<CartProvider>(context, listen: false);
            cartProvider.selectGreetingCard(
              name: name,
              price: price,
              imageUrl: imageUrl,
              message: message,
              anonymous: anonymous,
              blank: blank,
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);
    final items = cartProvider.items;

    if (items.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
          title: Text(
            'Cart Summary',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 16),
          ),
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.shopping_cart_outlined, size: 80, color: Colors.grey),
              const SizedBox(height: 16),
              Text(
                'Your Cart is Empty',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
              ),
              const SizedBox(height: 8),
              Text(
                'Add some beautiful flowers and gifts to start your order!',
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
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
                  backgroundColor: AppTheme.errorColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                ),
                child: Text('EXPLORE NOW', style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white)),
              ),
            ],
          ),
        ),
      );
    }

    final double itemsSub = cartProvider.itemsSubtotal + cartProvider.addOnsSubtotal;
    final double cardPrice = cartProvider.selectedCardPrice;
    final double totalAmount = itemsSub + cardPrice;

    return Scaffold(
      backgroundColor: const Color(0xFFF9F9F9),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Cart Summary',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Greeting Cards Block
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: cartProvider.selectedCardName != null
                          ? _buildGreetingCardAdded(context, cartProvider)
                          : _buildGreetingCardSelection(context),
                    ),
                    const SizedBox(height: 12),

                    // 2. Order Total section
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Order Total',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              Text(
                                '₹${totalAmount.toStringAsFixed(0)}',
                                style: GoogleFonts.inter(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: items.length,
                            separatorBuilder: (context, index) => const Divider(height: 24, color: Color(0xFFEEEEEE)),
                            itemBuilder: (context, index) {
                              final item = items[index];
                              final controller = _cakeMessageControllers.putIfAbsent(
                                index,
                                () => TextEditingController(text: item.cakeMessage ?? ''),
                              );

                              final String category = item.product.category.toLowerCase();
                              final String subCat = item.product.subCategory.toLowerCase();
                              final String title = item.product.title.toLowerCase();
                              final bool isCakeProduct = category.contains('cake') || subCat.contains('cake') || title.contains('cake');

                              final double itemDiscountPercent = item.product.mrp > item.product.salePrice
                                  ? (((item.product.mrp - item.product.salePrice) / item.product.mrp) * 100)
                                  : 0;

                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Main Product Item Tile
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      // Image
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: AppCachedImage(
                                          imageUrl: item.product.imageUrl,
                                          width: 80,
                                          height: 80,
                                          fit: BoxFit.cover,
                                          errorWidget: Container(
                                            color: Colors.grey.shade200,
                                            width: 80,
                                            height: 80,
                                            child: const Icon(Icons.image, color: Colors.grey),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    item.product.title,
                                                    style: GoogleFonts.inter(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 14,
                                                      color: Colors.black87,
                                                    ),
                                                    maxLines: 2,
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                IconButton(
                                                  padding: EdgeInsets.zero,
                                                  constraints: const BoxConstraints(),
                                                  icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                                  onPressed: () => _showRemoveConfirmationDialog(context, index, item.product.title),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                if (item.product.mrp > item.product.salePrice) ...[
                                                  Text(
                                                    '₹${item.product.mrp.toStringAsFixed(0)}',
                                                    style: GoogleFonts.inter(
                                                      fontSize: 11,
                                                      color: Colors.grey,
                                                      decoration: TextDecoration.lineThrough,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 6),
                                                ],
                                                Text(
                                                  '₹${item.product.salePrice.toStringAsFixed(0)}',
                                                  style: GoogleFonts.inter(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 14,
                                                    color: Colors.black87,
                                                  ),
                                                ),
                                                if (itemDiscountPercent > 0) ...[
                                                  const SizedBox(width: 6),
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFE8F5E9),
                                                      borderRadius: BorderRadius.circular(4),
                                                    ),
                                                    child: Text(
                                                      '${itemDiscountPercent.toStringAsFixed(0)}% OFF',
                                                      style: GoogleFonts.inter(
                                                        color: const Color(0xFF2E7D32),
                                                        fontSize: 10,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.end,
                                              children: [
                                                // Single Quantity Control Box
                                                Container(
                                                  decoration: BoxDecoration(
                                                    border: Border.all(color: Colors.grey.shade300),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Row(
                                                    children: [
                                                      InkWell(
                                                        onTap: () {
                                                          if (item.quantity > 1) {
                                                            cartProvider.updateQuantity(index, item.quantity - 1);
                                                          } else {
                                                            _showRemoveConfirmationDialog(context, index, item.product.title);
                                                          }
                                                        },
                                                        child: const Padding(
                                                          padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                          child: Icon(Icons.remove, size: 14, color: AppTheme.errorColor),
                                                        ),
                                                      ),
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 6),
                                                        child: Text(
                                                          '${item.quantity}',
                                                          style: GoogleFonts.inter(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 12,
                                                            color: Colors.black87,
                                                          ),
                                                        ),
                                                      ),
                                                      Builder(
                                                        builder: (context) {
                                                          final int maxStock = item.product.stock > 0 ? item.product.stock.toInt() : 999999;
                                                          final bool canIncrement = item.product.stock > 0 ? (item.quantity < maxStock) : true;
                                                          return InkWell(
                                                            onTap: canIncrement
                                                                ? () {
                                                                    cartProvider.updateQuantity(index, item.quantity + 1);
                                                                  }
                                                                : null,
                                                            child: Padding(
                                                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                              child: Icon(
                                                                Icons.add,
                                                                size: 14,
                                                                color: canIncrement ? AppTheme.errorColor : Colors.grey.shade300,
                                                              ),
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),

                                  // Add-ons treated as equal priority standalone items
                                  if (item.addOns.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    Column(
                                      children: item.addOns.map((addOn) {
                                        final double addOnDiscPercent = addOn.product.mrp > addOn.product.salePrice
                                            ? (((addOn.product.mrp - addOn.product.salePrice) / addOn.product.mrp) * 100)
                                            : 0;
                                        return Padding(
                                          padding: const EdgeInsets.only(top: 10.0),
                                          child: Row(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              ClipRRect(
                                                borderRadius: BorderRadius.circular(10),
                                                child: AppCachedImage(
                                                  imageUrl: addOn.product.imageUrl,
                                                  width: 80,
                                                  height: 80,
                                                  fit: BoxFit.cover,
                                                  errorWidget: Container(
                                                    color: Colors.grey.shade200,
                                                    width: 80,
                                                    height: 80,
                                                    child: const Icon(Icons.image, color: Colors.grey),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Row(
                                                      crossAxisAlignment: CrossAxisAlignment.start,
                                                      children: [
                                                        Expanded(
                                                          child: Text(
                                                            addOn.product.title,
                                                            style: GoogleFonts.inter(
                                                              fontWeight: FontWeight.bold,
                                                              fontSize: 14,
                                                              color: Colors.black87,
                                                            ),
                                                            maxLines: 2,
                                                            overflow: TextOverflow.ellipsis,
                                                          ),
                                                        ),
                                                        IconButton(
                                                          padding: EdgeInsets.zero,
                                                          constraints: const BoxConstraints(),
                                                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                                          onPressed: () => cartProvider.removeAddOnFromItem(index, addOn.product.id),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Row(
                                                      children: [
                                                        if (addOn.product.mrp > addOn.product.salePrice) ...[
                                                          Text(
                                                            '₹${addOn.product.mrp.toStringAsFixed(0)}',
                                                            style: GoogleFonts.inter(
                                                              fontSize: 11,
                                                              color: Colors.grey,
                                                              decoration: TextDecoration.lineThrough,
                                                            ),
                                                          ),
                                                          const SizedBox(width: 6),
                                                        ],
                                                        Text(
                                                          '₹${addOn.product.salePrice.toStringAsFixed(0)}',
                                                          style: GoogleFonts.inter(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: 14,
                                                            color: Colors.black87,
                                                          ),
                                                        ),
                                                        if (addOnDiscPercent > 0) ...[
                                                          const SizedBox(width: 6),
                                                          Container(
                                                            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                                            decoration: BoxDecoration(
                                                              color: const Color(0xFFE8F5E9),
                                                              borderRadius: BorderRadius.circular(4),
                                                            ),
                                                            child: Text(
                                                              '${addOnDiscPercent.toStringAsFixed(0)}% OFF',
                                                              style: GoogleFonts.inter(
                                                                color: const Color(0xFF2E7D32),
                                                                fontSize: 10,
                                                                fontWeight: FontWeight.bold,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Row(
                                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                      children: [
                                                        Text(
                                                          'Add-on Item',
                                                          style: GoogleFonts.inter(
                                                            fontSize: 11,
                                                            fontWeight: FontWeight.w600,
                                                            color: Colors.grey.shade600,
                                                          ),
                                                        ),
                                                        // Single Quantity Control Box
                                                        Container(
                                                          decoration: BoxDecoration(
                                                            border: Border.all(color: Colors.grey.shade300),
                                                            borderRadius: BorderRadius.circular(6),
                                                          ),
                                                          child: Row(
                                                            children: [
                                                              InkWell(
                                                                onTap: () {
                                                                  if (addOn.quantity > 1) {
                                                                    cartProvider.updateAddOnQuantity(index, addOn.product.id, addOn.quantity - 1);
                                                                  } else {
                                                                    cartProvider.removeAddOnFromItem(index, addOn.product.id);
                                                                  }
                                                                },
                                                                child: const Padding(
                                                                  padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                  child: Icon(Icons.remove, size: 14, color: AppTheme.errorColor),
                                                                ),
                                                              ),
                                                              Padding(
                                                                padding: const EdgeInsets.symmetric(horizontal: 6),
                                                                child: Text(
                                                                  '${addOn.quantity}',
                                                                  style: GoogleFonts.inter(
                                                                    fontWeight: FontWeight.bold,
                                                                    fontSize: 12,
                                                                    color: Colors.black87,
                                                                  ),
                                                                ),
                                                              ),
                                                              Builder(
                                                                builder: (context) {
                                                                  final int addOnMaxStock = addOn.product.stock > 0 ? addOn.product.stock.toInt() : 999999;
                                                                  final bool canIncrementAddon = addOn.product.stock > 0 ? (addOn.quantity < addOnMaxStock) : true;
                                                                  return InkWell(
                                                                    onTap: canIncrementAddon
                                                                        ? () {
                                                                            cartProvider.updateAddOnQuantity(index, addOn.product.id, addOn.quantity + 1);
                                                                          }
                                                                        : null,
                                                                    child: Padding(
                                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                                      child: Icon(
                                                                        Icons.add,
                                                                        size: 14,
                                                                        color: canIncrementAddon ? AppTheme.errorColor : Colors.grey.shade300,
                                                                      ),
                                                                    ),
                                                                  );
                                                                },
                                                              ),
                                                            ],
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                  ],

                                  // Cake Message Row ONLY rendered when product is a CAKE
                                  if (isCakeProduct) ...[
                                    Padding(
                                      padding: const EdgeInsets.only(top: 14),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Message on cake:',
                                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade600),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Container(
                                                  height: 38,
                                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                                  decoration: BoxDecoration(
                                                    color: Colors.grey.shade100,
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: TextField(
                                                    controller: controller,
                                                    maxLength: 25,
                                                    style: GoogleFonts.inter(fontSize: 13),
                                                    decoration: const InputDecoration(
                                                      hintText: 'Enter message here...',
                                                      border: InputBorder.none,
                                                      counterText: '',
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              SizedBox(
                                                height: 38,
                                                child: ElevatedButton(
                                                  onPressed: () {
                                                    cartProvider.updateCakeMessage(index, controller.text);
                                                    ScaffoldMessenger.of(context).showSnackBar(
                                                      const SnackBar(
                                                        content: Text('Message saved to cake!'),
                                                        duration: Duration(seconds: 1),
                                                      ),
                                                    );
                                                  },
                                                  style: ElevatedButton.styleFrom(
                                                    backgroundColor: AppTheme.errorColor,
                                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                    padding: const EdgeInsets.symmetric(horizontal: 16),
                                                  ),
                                                  child: Text(
                                                    'ADD',
                                                    style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    const SizedBox(height: 12),

                    // Billing Details Card
                    Builder(
                      builder: (context) {
                        double calcTotalDiscount = 0.0;
                        double calcTotalMrp = 0.0;
                        for (var item in items) {
                          final double unitMrp = item.product.mrp > 0 ? item.product.mrp : item.product.salePrice;
                          calcTotalMrp += unitMrp * item.quantity;
                          final d = (unitMrp - item.product.salePrice).clamp(0.0, double.infinity);
                          calcTotalDiscount += d * item.quantity;
                          for (var addOn in item.addOns) {
                            final double addOnMrp = addOn.product.mrp > 0 ? addOn.product.mrp : addOn.product.salePrice;
                            calcTotalMrp += addOnMrp * addOn.quantity;
                            final ad = (addOnMrp - addOn.product.salePrice).clamp(0.0, double.infinity);
                            calcTotalDiscount += ad * addOn.quantity;
                          }
                        }
                        calcTotalMrp += cardPrice;

                        return Container(
                          color: Colors.white,
                          padding: const EdgeInsets.all(20.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Billing Details',
                                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              const SizedBox(height: 16),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Total Items', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                                  Text('${cartProvider.itemCount}', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Sub Total', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                                  Text('₹${calcTotalMrp.toStringAsFixed(0)}', style: GoogleFonts.inter(fontWeight: FontWeight.w500, fontSize: 13)),
                                ],
                              ),
                              if (calcTotalDiscount > 0) ...[
                                const SizedBox(height: 10),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text('Total Discount', style: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13)),
                                    Text(
                                      '-₹${calcTotalDiscount.toStringAsFixed(0)}',
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF2E7D32),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ],

                              const Divider(height: 24, color: Color(0xFFEEEEEE)),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Total Amount :',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                  Text(
                                    '₹${totalAmount.toStringAsFixed(0)}',
                                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),

            // Bottom Sticky Bar (Location + Checkout button)
            Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2)),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Location Pin Row
                  Container(
                    width: double.infinity,
                    color: const Color(0xFFFFF0F2),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.location_on, color: AppTheme.errorColor, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'Chandigarh - 160030',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Proceed Button
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _onProceedPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.errorColor,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        child: Text(
                          'PROCEED TO CHECKOUT',
                          style: GoogleFonts.inter(
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingCardAdded(BuildContext context, CartProvider cart) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.check_circle, color: Colors.green, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Greeting Card Added',
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '"${cart.selectedCardMessage}"',
                    style: GoogleFonts.inter(fontSize: 12, fontStyle: FontStyle.italic, color: Colors.grey.shade700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                GestureDetector(
                  onTap: () {
                    final selectedCard = _allGreetingCards.firstWhere(
                      (c) => c['name'] == cart.selectedCardName,
                      orElse: () => _allGreetingCards[0],
                    );
                    _showGreetingCardBottomSheet(context, selectedCard);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B52AB),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Icon(Icons.edit_outlined, color: Colors.white, size: 18),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => cart.removeGreetingCard(),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade200,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Icon(Icons.delete_outline, color: Colors.grey.shade700, size: 18),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGreetingCardSelection(BuildContext context) {
    // Filter cards by category
    final filteredCards = _allGreetingCards.where((c) => c['category'] == _selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Greeting Cards',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 15, color: Colors.black87),
          ),
        ),
        const SizedBox(height: 2),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Pick a card from below to add your message',
            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
          ),
        ),
        const SizedBox(height: 14),

        // Categories List (Horizontal Tabs)
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _categories.length,
            itemBuilder: (context, idx) {
              final cat = _categories[idx];
              final isSelected = cat == _selectedCategory;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedCategory = cat;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFFF7F2FA) : Colors.white,
                      border: Border.all(
                        color: isSelected ? const Color(0xFF7B52AB) : Colors.grey.shade300,
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      cat,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: isSelected ? const Color(0xFF7B52AB) : Colors.black87,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 14),

        // Cards Row
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filteredCards.length,
            itemBuilder: (context, idx) {
              final card = filteredCards[idx];
              final isFree = card['price'] == 0.0;

              return Padding(
                padding: const EdgeInsets.only(right: 12.0),
                child: GestureDetector(
                  onTap: () => _showGreetingCardBottomSheet(context, card),
                  child: SizedBox(
                    width: 110,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Card visual mockup
                        Expanded(
                          child: Stack(
                            children: [
                              Container(
                                decoration: BoxDecoration(
                                  color: isFree ? const Color(0xFFF0EAF8) : Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: Colors.grey.shade200),
                                ),
                                alignment: Alignment.center,
                                child: isFree
                                    ? Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(Icons.article_outlined, color: Color(0xFF7B52AB), size: 26),
                                          const SizedBox(height: 4),
                                          Text(
                                            'Message\nCard',
                                            textAlign: TextAlign.center,
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: const Color(0xFF7B52AB),
                                            ),
                                          ),
                                        ],
                                      )
                                    : ClipRRect(
                                        borderRadius: BorderRadius.circular(8),
                                        child: AppCachedImage(
                                          imageUrl: card['image'] as String,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          height: double.infinity,
                                        ),
                                      ),
                              ),
                              if (!isFree)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black54,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.fullscreen, color: Colors.white, size: 14),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        // Label
                        Text(
                          isFree ? 'Message Card' : card['name'],
                          style: GoogleFonts.inter(fontSize: 10, color: Colors.black87),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isFree ? '(FREE)' : '₹${card['price'].toStringAsFixed(0)}',
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isFree ? Colors.green.shade600 : AppTheme.errorColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// Inner Modal State class
class _GreetingCardModal extends StatefulWidget {
  final Map<String, dynamic> initialCard;
  final List<Map<String, dynamic>> allCards;
  final List<String> categories;
  final Function(String name, double price, String? imageUrl, String message, bool anonymous, bool blank) onSave;

  const _GreetingCardModal({
    required this.initialCard,
    required this.allCards,
    required this.categories,
    required this.onSave,
  });

  @override
  State<_GreetingCardModal> createState() => _GreetingCardModalState();
}

class _GreetingCardModalState extends State<_GreetingCardModal> {
  late Map<String, dynamic> _selectedCard;
  late String _selectedCategory;
  final TextEditingController _msgController = TextEditingController();
  bool _sendBlank = false;
  bool _sendAnonymous = false;

  @override
  void initState() {
    super.initState();
    _selectedCard = widget.initialCard;
    _selectedCategory = widget.initialCard['category'];

    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (cartProvider.selectedCardName == _selectedCard['name']) {
      _msgController.text = cartProvider.selectedCardMessage;
      _sendBlank = cartProvider.sendBlankCard;
      _sendAnonymous = cartProvider.sendAnonymously;
    }
  }

  @override
  void dispose() {
    _msgController.dispose();
    super.dispose();
  }

  void _generateGenieMessage() {
    // Generate AI response based on card / category name
    final List<String> generalMsgs = [
      "A little card to say a big Thank You! Hope you love this surprise.",
      "You are appreciated more than you know. Thanks for everything!",
      "Sending you happy thoughts and warm wishes today!",
    ];
    final List<String> dadsMsgs = [
      "Happy Father's Day! Thanks for always being my hero and guiding light.",
      "To the best dad in the world: hope your day is as amazing as you are!",
      "Dad, you're the absolute best! Wishing you a wonderful Father's Day.",
    ];
    final List<String> bdayMsgs = [
      "Happy Birthday! Wishing you a year ahead filled with happiness and success.",
      "May your special day bring you all the joy and smiles you deserve!",
      "Happy Birthday! Hope your day is as bright and beautiful as you are.",
    ];
    final List<String> annivMsgs = [
      "Happy Anniversary! Wishing you many more years of love, laughter, and joy together.",
      "Cheers to another year of love! Hope your anniversary is absolutely wonderful.",
      "Happy Anniversary to an amazing couple! Sending you lots of love.",
    ];

    List<String> pool = generalMsgs;
    if (_selectedCategory.contains('Father')) {
      pool = dadsMsgs;
    } else if (_selectedCategory.contains('Birth')) {
      pool = bdayMsgs;
    } else if (_selectedCategory.contains('Anniv')) {
      pool = annivMsgs;
    }

    // Pick one
    final randomMsg = (pool..shuffle()).first;
    setState(() {
      _msgController.text = randomMsg;
      _sendBlank = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.allCards.where((c) => c['category'] == _selectedCategory).toList();

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Your Greeting Card',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.black87),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFFEEEEEE)),

            // Tabs Row
            const SizedBox(height: 12),
            SizedBox(
              height: 38,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: widget.categories.length,
                itemBuilder: (context, idx) {
                  final cat = widget.categories[idx];
                  final isSelected = cat == _selectedCategory;

                  return Padding(
                    padding: const EdgeInsets.only(right: 8.0),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCategory = cat;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFF7F2FA) : Colors.white,
                          border: Border.all(
                            color: isSelected ? const Color(0xFF7B52AB) : Colors.grey.shade300,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          cat,
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: isSelected ? const Color(0xFF7B52AB) : Colors.black87,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            // Horizontal cards list row (inside the sheet)
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: filtered.length,
                itemBuilder: (context, idx) {
                  final card = filtered[idx];
                  final isSelected = card['name'] == _selectedCard['name'];
                  final isFree = card['price'] == 0.0;

                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedCard = card;
                        });
                      },
                      child: Container(
                        width: 76,
                        height: 100,
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: isSelected ? const Color(0xFF7B52AB) : Colors.grey.shade300,
                            width: isSelected ? 2 : 1,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: isFree
                            ? Container(
                                color: const Color(0xFFF0EAF8),
                                alignment: Alignment.center,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.article_outlined, color: Color(0xFF7B52AB), size: 18),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Message\nCard',
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.inter(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 9,
                                        color: const Color(0xFF7B52AB),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: AppCachedImage(
                                  imageUrl: card['image'] as String,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),

            // Send blank card checkbox
            Container(
              color: const Color(0xFFFFF5F5), // Light warm tint
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.edit_note, color: Colors.grey, size: 24),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Send a blank card',
                          style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        Text(
                          'I prefer to write the message myself',
                          style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade600),
                        ),
                      ],
                    ),
                  ),
                  Checkbox(
                    value: _sendBlank,
                    activeColor: AppTheme.errorColor,
                    onChanged: (val) {
                      setState(() {
                        _sendBlank = val ?? false;
                        if (_sendBlank) {
                          _msgController.clear();
                        }
                      });
                    },
                  ),
                ],
              ),
            ),

            // Say it your way Box
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Say it your way',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.black87),
                  ),
                  const SizedBox(height: 10),

                  // Message text area
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey.shade300),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: TextField(
                      controller: _msgController,
                      maxLines: 4,
                      readOnly: _sendBlank,
                      style: GoogleFonts.inter(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: _sendBlank ? 'Blank card selected' : 'Write your sweet message here...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Genie AI link
                  InkWell(
                    onTap: _sendBlank ? null : _generateGenieMessage,
                    child: Row(
                      children: [
                        const Icon(Icons.auto_awesome, color: AppTheme.errorColor, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Say It Better With Genie AI',
                                style: GoogleFonts.inter(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                              Text(
                                'Turn your thoughts into perfect messages',
                                style: GoogleFonts.inter(fontSize: 10, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: Colors.grey, size: 18),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Send anonymously checkbox
                  Row(
                    children: [
                      SizedBox(
                        width: 24,
                        height: 24,
                        child: Checkbox(
                          value: _sendAnonymous,
                          activeColor: AppTheme.errorColor,
                          onChanged: (val) {
                            setState(() {
                              _sendAnonymous = val ?? false;
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Send anonymously',
                        style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade700),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // SAVE & PREVIEW
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () {
                        widget.onSave(
                          _selectedCard['name'],
                          _selectedCard['price'],
                          _selectedCard['image'],
                          _sendBlank ? '' : _msgController.text,
                          _sendAnonymous,
                          _sendBlank,
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text(
                        'SAVE & PREVIEW',
                        style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
