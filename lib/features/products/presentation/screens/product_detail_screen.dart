import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:image/image.dart' as img;
import 'package:flower_studio/features/products/presentation/widgets/product_card.dart';
import 'package:flower_studio/features/products/presentation/widgets/cake_addons_bottom_sheet.dart';
import 'package:flower_studio/features/products/presentation/widgets/extra_special_bottom_sheet.dart';
import 'package:flower_studio/features/products/presentation/widgets/bulk_enquiry_bottom_sheet.dart';
import 'package:flower_studio/features/products/presentation/widgets/request_order_bottom_sheet.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/core/services/pincode_service.dart';
import 'package:flower_studio/core/services/api_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final Product product;

  const ProductDetailScreen({
    super.key,
    required this.product,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  final TextEditingController _pincodeController =
      TextEditingController();

  late Product _currentProduct;
  bool _isNotifyRequested = false;
  bool _isSubmittingNotify = false;
  bool _isSharing = false;

  bool _isPincodeChecked = false;
  bool _isPincodeValid = false;
  String? _pincodeMessage;
  bool _isFavorite = false;

  late final PageController _galleryPageController;

  int _activeGalleryIndex = 0;
  int _quantity = 1;

  final List<Product> _selectedAddOns = [];
  final Map<String, int> _selectedAddOnQuantities = {};

  List<Product> _allDbProducts = ApiService.cachedProducts ?? [];

  @override
  void initState() {
    super.initState();

    _currentProduct = widget.product;
    _galleryPageController = PageController();

    _refreshProductFromBackend();
    _checkNotifyStatus();

    PincodeService.initialize().then((_) {
      if (mounted) {
        final savedPin = PincodeService.savedPincode;
        if (savedPin != null && savedPin.length == 6) {
          _pincodeController.text = savedPin;
          _checkPincode();
        }
      }
    });

    final currentPin = PincodeService.savedPincode;
    if (currentPin != null && currentPin.length == 6) {
      _pincodeController.text = currentPin;
      _checkPincode();
    }

    if (_allDbProducts.isEmpty) {
      _fetchDbProducts();
    }
  }

  void _fetchDbProducts() async {
    try {
      final list = await ApiService.fetchProductsFromDb();

      if (mounted) {
        setState(() {
          _allDbProducts = list;
        });
      }
    } catch (_) {}
  }

  void _refreshProductFromBackend() async {
    try {
      final freshProduct = await ApiService.fetchProductById(widget.product.id);
      if (freshProduct != null && mounted) {
        setState(() {
          _currentProduct = freshProduct;
        });
      }
    } catch (_) {}
  }

  void _checkNotifyStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final localRequested = prefs.getBool('notified_product_${widget.product.id}') ?? false;
      if (localRequested) {
        if (mounted) {
          setState(() {
            _isNotifyRequested = true;
          });
        }
        return;
      }

      if (!mounted) return;
      final user = FirebaseAuth.instance.currentUser;
      final cartProvider = Provider.of<CartProvider>(context, listen: false);
      final phone = cartProvider.userPhone.isNotEmpty
          ? cartProvider.userPhone
          : (user?.phoneNumber ?? '');

      final isRequestedOnBackend = await ApiService.checkNotifyRequestStatus(
        productId: widget.product.id,
        userId: user?.uid,
        phone: phone,
      );

      if (isRequestedOnBackend && mounted) {
        setState(() {
          _isNotifyRequested = true;
        });
        prefs.setBool('notified_product_${widget.product.id}', true);
      }
    } catch (_) {}
  }

  Future<void> _shareProduct() async {
    if (_isSharing) return;
    setState(() {
      _isSharing = true;
    });

    final product = _currentProduct;
    final shareUrl = 'https://flowerstudiobypushpraj.com/product/${product.id}';
    final shareText = 'Check out ${product.title} on Flower Studio! ❤️\n$shareUrl';

    try {
      XFile? imageFile;
      final imageUrl = product.imageUrl;

      if (imageUrl.isNotEmpty && (imageUrl.startsWith('http://') || imageUrl.startsWith('https://'))) {
        try {
          final response = await http.get(Uri.parse(imageUrl)).timeout(const Duration(seconds: 4));
          if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
            final tempDir = await getTemporaryDirectory();
            final filePath = '${tempDir.path}/share_mini_${product.id}.jpg';
            final file = File(filePath);

            List<int> bytesToSave = response.bodyBytes;
            try {
              // Convert to mini form (max dimension 600px) as requested
              final decoded = img.decodeImage(response.bodyBytes);
              if (decoded != null) {
                final isWider = decoded.width > decoded.height;
                final resized = img.copyResize(
                  decoded,
                  width: isWider ? 600 : null,
                  height: !isWider ? 600 : null,
                );
                bytesToSave = img.encodeJpg(resized, quality: 80);
              }
            } catch (_) {
              // fallback to original bytes
            }

            await file.writeAsBytes(bytesToSave);
            imageFile = XFile(file.path);
          }
        } catch (_) {
          // If image download times out or fails, share text cleanly
        }
      }

      if (imageFile != null) {
        await SharePlus.instance.share(
          ShareParams(
            text: shareText,
            files: [imageFile],
            subject: product.title,
          ),
        );
      } else {
        await SharePlus.instance.share(
          ShareParams(
            text: shareText,
            subject: product.title,
          ),
        );
      }
    } catch (_) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            text: shareText,
          ),
        );
      } catch (_) {}
    } finally {
      if (mounted) {
        setState(() {
          _isSharing = false;
        });
      }
    }
  }

  void _onNotifyMePressed() {
    if (_isNotifyRequested || _isSubmittingNotify) return;

    final user = FirebaseAuth.instance.currentUser;
    final cartProvider = Provider.of<CartProvider>(context, listen: false);

    final String name = cartProvider.userName.isNotEmpty
        ? cartProvider.userName
        : (user?.displayName ?? '');
    final String phone = cartProvider.userPhone.isNotEmpty
        ? cartProvider.userPhone
        : (user?.phoneNumber ?? '');
    final String email = user?.email ?? '';

    final cleanPhone = phone.replaceAll('+91', '').replaceAll(RegExp(r'\D'), '').trim();

    if (cleanPhone.length >= 10) {
      _submitNotifyRequest(
        customerName: name.isNotEmpty ? name : 'Customer',
        customerPhone: cleanPhone,
        customerEmail: email,
        userId: user?.uid,
      );
    } else {
      _showNotifyContactBottomSheet(
        initialName: name,
        initialPhone: cleanPhone,
        initialEmail: email,
        userId: user?.uid,
      );
    }
  }

  void _submitNotifyRequest({
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    String? userId,
  }) async {
    setState(() => _isSubmittingNotify = true);

    try {
      final res = await ApiService.submitNotifyRequest(
        productId: _currentProduct.id,
        customerName: customerName,
        customerPhone: customerPhone,
        customerEmail: customerEmail,
        userId: userId,
        productTitle: _currentProduct.title,
        productImage: _currentProduct.displayImages.isNotEmpty ? _currentProduct.displayImages.first : '',
        category: _currentProduct.category,
        subCategory: _currentProduct.subCategory,
        price: _currentProduct.salePrice > 0 ? _currentProduct.salePrice : _currentProduct.mrp,
        mrp: _currentProduct.mrp,
      );

      if (mounted) {
        setState(() {
          _isSubmittingNotify = false;
          _isNotifyRequested = true;
        });

        final prefs = await SharedPreferences.getInstance();
        prefs.setBool('notified_product_${_currentProduct.id}', true);

        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    res['message'] ?? 'Notification request recorded! We will alert you when back in stock. 🔔',
                    style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12),
                  ),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmittingNotify = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to submit request: $e'),
            backgroundColor: Colors.red.shade700,
          ),
        );
      }
    }
  }

  void _showNotifyContactBottomSheet({
    required String initialName,
    required String initialPhone,
    required String initialEmail,
    String? userId,
  }) {
    final nameCtrl = TextEditingController(text: initialName);
    final phoneCtrl = TextEditingController(text: initialPhone);
    final emailCtrl = TextEditingController(text: initialEmail);
    final formKey = GlobalKey<FormState>();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(bottomSheetContext).viewInsets.bottom,
          ),
          child: Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Form(
              key: formKey,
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
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.notifications_active_rounded,
                          color: Color(0xFF16A34A),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Notify Me When Available',
                              style: GoogleFonts.inter(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade900,
                              ),
                            ),
                            Text(
                              'We will message you as soon as this item is restocked!',
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey.shade500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Full Name',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: nameCtrl,
                    decoration: InputDecoration(
                      hintText: 'Enter your name',
                      prefixIcon: const Icon(Icons.person_outline, size: 18),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Please enter your name' : null,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Mobile Number (WhatsApp/SMS)',
                    style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      prefixText: '+91  ',
                      prefixStyle: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.grey.shade800),
                      hintText: '10-digit mobile number',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 18),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                    ),
                    validator: (v) {
                      final digits = (v ?? '').replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 10) return 'Please enter valid 10-digit number';
                      return null;
                    },
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        Navigator.pop(bottomSheetContext);
                        _submitNotifyRequest(
                          customerName: nameCtrl.text.trim(),
                          customerPhone: phoneCtrl.text.trim(),
                          customerEmail: emailCtrl.text.trim(),
                          userId: userId,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      child: Text(
                        'Submit Notification Request',
                        style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _pincodeController.dispose();
    _galleryPageController.dispose();

    super.dispose();
  }


  void _checkPincode() async {
    final pin = _pincodeController.text.trim();

    if (pin.length != 6 || !RegExp(r'^[0-9]+$').hasMatch(pin)) {
      setState(() {
        _isPincodeChecked = true;
        _isPincodeValid = false;
        _pincodeMessage = 'Please enter a valid 6-digit pincode.';
      });

      return;
    }

    final isServiceable =
        await PincodeService.isDeliveryAvailable(pin);

    final locationInfo =
        PincodeService.getPincodeLocationInfoSync(pin);

    if (!mounted) return;

    setState(() {
      _isPincodeChecked = true;
      _isPincodeValid = isServiceable;

      if (isServiceable) {
        _pincodeMessage = locationInfo != null
            ? '✓ Delivery available to $locationInfo! Same-Day & Midnight Delivery available.'
            : '✓ Delivery available to $pin for Same-Day & Express Shipping!';
        // Save to persistent storage and update global app state
        PincodeService.saveUserPincode(pin);
      } else {
        _pincodeMessage =
            'Sorry, delivery is currently not available to $pin. We currently serve Chandigarh, Mohali & Panchkula region.';
      }
    });
  }

  // ============================================================
  // CAKE PRODUCT CHECK & ADD TO CART
  // ============================================================

  bool get _isCakeProduct {
    final cat = _currentProduct.category.toLowerCase().trim();
    final subCat = _currentProduct.subCategory.toLowerCase().trim();
    final title = _currentProduct.title.toLowerCase().trim();
    final tags = _currentProduct.tags.map((t) => t.toLowerCase().trim()).toList();

    return cat.contains('cake') ||
        subCat.contains('cake') ||
        title.contains('cake') ||
        tags.contains('cake') ||
        tags.contains('cakes');
  }

  void _onAddToCartPressed() {
    final pin = _pincodeController.text.trim();

    if (pin.length != 6 ||
        !RegExp(r'^[0-9]+$').hasMatch(pin) ||
        !_isPincodeValid) {
      _checkPincode();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter a valid 6-digit delivery pincode before adding to cart! 📍',
            style: GoogleFonts.inter(
              fontWeight: FontWeight.bold,
            ),
          ),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 3),
        ),
      );

      return;
    }

    if (_isCakeProduct) {
      CakeAddonsBottomSheet.show(
        context: context,
        product: _currentProduct,
        quantity: _quantity,
        allDbProducts: _allDbProducts,
        initialSelectedAddOns: _selectedAddOns,
        initialSelectedQuantities: _selectedAddOnQuantities,
      );
    } else {
      ExtraSpecialBottomSheet.show(
        context: context,
        product: _currentProduct,
        quantity: _quantity,
        allDbProducts: _allDbProducts,
        initialSelectedAddOns: _selectedAddOns,
        initialSelectedQuantities: _selectedAddOnQuantities,
      );
    }
  }

  // ============================================================
  // FULL SCREEN IMAGE VIEWER
  // ============================================================

  void _openFullScreenImage(int initialIndex) {
    final images = _currentProduct.displayImages;
    if (images.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) {
          return _FullScreenImageViewer(
            images: images,
            initialIndex: initialIndex,
          );
        },
      ),
    );
  }

  // ============================================================
  // EXTRA SPECIAL BOTTOM SHEET
  // ============================================================

  void _showExtraSpecialBottomSheet() {
    ExtraSpecialBottomSheet.show(
      context: context,
      product: _currentProduct,
      quantity: _quantity,
      allDbProducts: _allDbProducts,
      initialSelectedAddOns: _selectedAddOns,
      initialSelectedQuantities: _selectedAddOnQuantities,
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final product = _currentProduct;

    final displayImages = product.displayImages;

    final double discount =
        product.originalPrice > product.price
            ? ((product.originalPrice - product.price) /
                    product.originalPrice *
                    100)
            : 0;

    final sameCategoryProducts = _allDbProducts
        .where(
          (p) =>
              p.id != product.id &&
              p.category.toLowerCase() ==
                  product.category.toLowerCase(),
        )
        .take(8)
        .toList();

    final similarProducts =
        sameCategoryProducts.isNotEmpty
            ? sameCategoryProducts
            : _allDbProducts
                .where((p) => p.id != product.id)
                .take(8)
                .toList();

    final recommendedProducts = _allDbProducts
        .where(
          (p) =>
              p.id != product.id &&
              !similarProducts.contains(p),
        )
        .take(8)
        .toList();

    final topPadding =
        MediaQuery.of(context).padding.top;

    // ==========================================================
    // PRODUCT IMAGE AREA
    //
    // 50% OF DEVICE SCREEN HEIGHT
    //
    // BoxFit.contain is intentionally used so the COMPLETE
    // PRODUCT IMAGE is visible and NEVER CROPPED.
    // ==========================================================

    final double imageHeight =
        MediaQuery.of(context).size.height * 0.45;

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: Stack(
        children: [
          // ======================================================
          // MAIN SCROLLABLE CONTENT
          // ======================================================

          SingleChildScrollView(
            padding: const EdgeInsets.only(
              bottom: 110,
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                // =================================================
                // HERO PRODUCT IMAGE
                // 50% SCREEN HEIGHT
                // COMPLETE IMAGE VISIBLE
                // =================================================

                Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: imageHeight,
                      maxWidth: MediaQuery.of(context).size.width,
                    ),
                    child: AspectRatio(
                      aspectRatio: 0.95,
                      child: displayImages.isEmpty
                          ? Container(
                              color: const Color(0xFFFFF0F5),
                              child: const Center(
                                child: Icon(
                                  Icons.local_florist_rounded,
                                  size: 64,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                            )
                          : PageView.builder(
                              controller: _galleryPageController,
                              itemCount: displayImages.length,
                              onPageChanged: (index) {
                                setState(() {
                                  _activeGalleryIndex = index;
                                });
                              },
                              itemBuilder: (context, index) {
                                return GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: () {
                                    _openFullScreenImage(index);
                                  },
                                  child: Hero(
                                    tag: 'product-image-${product.id}-$index',
                                    child: Container(
                                      alignment: Alignment.center,
                                      color: Colors.white,
                                      child: AppCachedImage(
                                        imageUrl: displayImages[index],
                                        fit: BoxFit.contain,
                                        errorWidget: Container(
                                          color: Colors.grey.shade100,
                                          child: const Center(
                                            child: Icon(
                                              Icons.image_not_supported_outlined,
                                              size: 50,
                                              color: Colors.grey,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // =================================================
                // THUMBNAILS
                // =================================================

                if (displayImages.length > 1)
                  SizedBox(
                    height: 60,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding:
                          const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      itemCount: displayImages.length,
                      itemBuilder: (context, index) {
                        final isSelected =
                            _activeGalleryIndex == index;

                        return GestureDetector(
                          onTap: () {
                            _galleryPageController
                                .animateToPage(
                              index,
                              duration: const Duration(
                                milliseconds: 300,
                              ),
                              curve: Curves.easeInOut,
                            );
                          },
                          child: Container(
                            width: 60,
                            margin:
                                const EdgeInsets.only(
                              right: 10,
                            ),
                            decoration: BoxDecoration(
                              borderRadius:
                                  BorderRadius.circular(
                                14,
                              ),
                              border: Border.all(
                                color: isSelected
                                    ? AppTheme.primaryColor
                                    : Colors
                                        .grey.shade300,
                                width:
                                    isSelected ? 2 : 1,
                              ),
                            ),
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(
                                12,
                              ),
                              child: AppCachedImage(
                                imageUrl: displayImages[index],
                                fit: BoxFit.cover,
                                errorWidget: const Icon(
                                  Icons
                                      .image_not_supported_outlined,
                                  color: Colors.grey,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 16),

                // =================================================
                // PRODUCT TITLE
                // =================================================

                Padding(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.title,
                        style: GoogleFonts.inter(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color:
                              AppTheme.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Row(
                        children: [
                          const Icon(
                            Icons.star_rounded,
                            color:
                                AppTheme.secondaryColor,
                            size: 16,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '${product.rating} (${product.reviewsCount} reviews)',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight:
                                  FontWeight.bold,
                              color: AppTheme
                                  .secondaryColor,
                            ),
                          ),

                          const SizedBox(width: 10),

                          if (product.tags.contains(
                                'bestseller',
                              ) ||
                              true)
                            Container(
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration:
                                  BoxDecoration(
                                color:
                                    const Color(
                                  0xFFFFF0F5,
                                ),
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  8,
                                ),
                                border: Border.all(
                                  color: AppTheme
                                      .accentPink,
                                ),
                              ),
                              child: Text(
                                'Bestseller',
                                style:
                                    GoogleFonts.inter(
                                  fontSize: 10,
                                  fontWeight:
                                      FontWeight.bold,
                                  color: AppTheme
                                      .primaryColor,
                                ),
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 14),

                      // =================================================
                      // PRICE + QUANTITY
                      // =================================================

                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment
                                .spaceBetween,
                        crossAxisAlignment:
                            CrossAxisAlignment.center,
                        children: [
                          Column(
                            crossAxisAlignment:
                                CrossAxisAlignment
                                    .start,
                            children: [
                              if (product.originalPrice >
                                  product.price)
                                Text(
                                  'MRP ₹${product.originalPrice.toStringAsFixed(0)}',
                                  style:
                                      GoogleFonts.inter(
                                    fontSize: 12,
                                    decoration:
                                        TextDecoration
                                            .lineThrough,
                                    color: AppTheme
                                        .textSecondary,
                                  ),
                                ),

                              Row(
                                children: [
                                  Text(
                                    '₹${product.price.toStringAsFixed(0)}',
                                    style:
                                        GoogleFonts
                                            .inter(
                                      fontSize: 22,
                                      fontWeight:
                                          FontWeight
                                              .bold,
                                      color: AppTheme
                                          .textPrimary,
                                    ),
                                  ),

                                  if (discount > 0) ...[
                                    const SizedBox(
                                      width: 8,
                                    ),
                                    Text(
                                      '(${discount.toStringAsFixed(0)}% OFF)',
                                      style:
                                          GoogleFonts
                                              .inter(
                                        color: AppTheme
                                            .secondaryColor,
                                        fontSize: 12,
                                        fontWeight:
                                            FontWeight
                                                .bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),

                      // Status pill or Quantity selector
                      if (product.isRequestOrder)
                        Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(
                              20,
                            ),
                            border: Border.all(
                              color: const Color(0xFF86EFAC),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.edit_note_rounded,
                                size: 16,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Request Order',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        )
                      else if (product.isOutOfStockItem)
                        Container(
                          height: 38,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(
                              20,
                            ),
                            border: Border.all(
                              color: const Color(0xFF86EFAC),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.notifications_active_outlined,
                                size: 14,
                                color: Color(0xFF16A34A),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                'Notify on Restock',
                                style: GoogleFonts.inter(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: const Color(0xFF15803D),
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Consumer<CartProvider>(
                          builder: (context, cartProvider, _) {
                              final int inCart = cartProvider.getQuantityInCart(product.id);
                              final int availableStock = product.stock > 0 ? (product.stock.toInt() - inCart).clamp(0, product.stock.toInt()) : 999999;
                              final bool canIncrement = product.stock > 0 ? (_quantity < availableStock) : true;
                              final bool canDecrement = _quantity > 1;

                              return Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(
                                    20,
                                  ),
                                  border: Border.all(
                                    color: AppTheme.borderColor,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    GestureDetector(
                                      onTap: canDecrement
                                          ? () {
                                              setState(() {
                                                _quantity--;
                                              });
                                            }
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: Icon(
                                          Icons.remove,
                                          size: 16,
                                          color: canDecrement ? Colors.grey.shade700 : Colors.grey.shade300,
                                        ),
                                      ),
                                    ),

                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Text(
                                        '$_quantity',
                                        style: GoogleFonts.inter(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),

                                    GestureDetector(
                                      onTap: canIncrement
                                          ? () {
                                              setState(() {
                                                _quantity++;
                                              });
                                            }
                                          : null,
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                        ),
                                        child: Icon(
                                          Icons.add,
                                          size: 16,
                                          color: canIncrement ? Colors.grey.shade700 : Colors.grey.shade300,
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
                ),

                const SizedBox(height: 14),

                // =================================================
                // LOW STOCK URGENCY RIBBON (< 4 stocks)
                // =================================================
                if (product.isAvailableForPurchase && product.stock > 0 && product.stock < 4) ...[
                  Container(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFFF3E0), Color(0xFFFFEBEE)],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: const Color(0xFFFF9800).withValues(alpha: 0.6),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFFF9800).withValues(alpha: 0.1),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Color(0xFFFF5722),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.local_fire_department_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: 'Only ',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFD84315),
                                  ),
                                ),
                                TextSpan(
                                  text: '${product.stock.toInt()} left',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFBF360C),
                                  ),
                                ),
                                TextSpan(
                                  text: ' in stock! Hurry up',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFD84315),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFF5722).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Fast Selling',
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFFE64A19),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                ],

                // =================================================
                // BULK OFFER
                // =================================================

                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F5),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.accentPink.withValues(alpha: 0.6),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Buy in Bulk & Save More!',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              'Buy 5 or more',
                              style: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            // Tag just below 'Buy 5 or more'
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3.5,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.local_offer_rounded,
                                    color: Colors.white,
                                    size: 11,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'GET 15% OFF',
                                    style: GoogleFonts.inter(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Animated Green WhatsApp Enquire Now Button
                      _AnimatedEnquireButton(
                        onTap: () {
                          BulkEnquiryBottomSheet.show(
                            context,
                            product: widget.product,
                          );
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // =================================================
                // PINCODE
                // =================================================

                Container(
                  margin:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  padding:
                      const EdgeInsets.all(14),
                  decoration:
                      BoxDecoration(
                    color:
                        const Color(0xFFF4F9F4),
                    borderRadius:
                        BorderRadius.circular(
                      20,
                    ),
                    border: Border.all(
                      color: AppTheme.secondaryColor
                          .withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: 'Check ',
                              style:
                                  GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme
                                    .textPrimary,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                            TextSpan(
                              text:
                                  'Delivery Availability',
                              style:
                                  GoogleFonts.inter(
                                fontSize: 13,
                                color: AppTheme
                                    .secondaryColor,
                                fontWeight:
                                    FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 10),

                      Row(
                        children: [
                          Expanded(
                            child: Container(
                              height: 42,
                              decoration:
                                  BoxDecoration(
                                color:
                                    Colors.white,
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  12,
                                ),
                                border: Border.all(
                                  color: Colors
                                      .grey.shade300,
                                ),
                              ),
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 12,
                              ),
                              child: TextField(
                                controller:
                                    _pincodeController,
                                keyboardType:
                                    TextInputType
                                        .number,
                                maxLength: 6,
                                onChanged: (val) {
                                  final clean = val.trim().replaceAll(RegExp(r'\D'), '');
                                  if (clean.length == 6) {
                                    _checkPincode();
                                  } else if (_isPincodeChecked && clean.length < 6) {
                                    setState(() {
                                      _isPincodeChecked = false;
                                      _isPincodeValid = false;
                                      _pincodeMessage = null;
                                    });
                                  }
                                },
                                decoration:
                                    InputDecoration(
                                  hintText:
                                      'Enter Pincode',
                                  hintStyle:
                                      GoogleFonts
                                          .inter(
                                    fontSize: 12,
                                    color: Colors
                                        .grey.shade400,
                                  ),
                                  counterText: '',
                                  border:
                                      InputBorder
                                          .none,
                                  enabledBorder:
                                      InputBorder
                                          .none,
                                  focusedBorder:
                                      InputBorder
                                          .none,
                                  contentPadding:
                                      const EdgeInsets
                                          .only(
                                    bottom: 6,
                                  ),
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(width: 10),

                          ElevatedButton(
                            onPressed:
                                _checkPincode,
                            style: ElevatedButton
                                .styleFrom(
                              backgroundColor:
                                  AppTheme
                                      .primaryColor,
                              shape:
                                  RoundedRectangleBorder(
                                borderRadius:
                                    BorderRadius
                                        .circular(
                                  12,
                                ),
                              ),
                              padding:
                                  const EdgeInsets
                                      .symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              elevation: 0,
                            ),
                            child: Text(
                              'Check',
                              style:
                                  GoogleFonts.inter(
                                fontWeight:
                                    FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),

                      if (_isPincodeChecked &&
                          _pincodeMessage !=
                              null) ...[
                        const SizedBox(height: 8),

                        Row(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,
                          children: [
                            Icon(
                              _isPincodeValid
                                  ? Icons
                                      .check_circle
                                  : Icons.cancel,
                              size: 14,
                              color: _isPincodeValid
                                  ? const Color(
                                      0xFF2E7D32)
                                  : Colors.red.shade700,
                            ),

                            const SizedBox(width: 6),

                            Expanded(
                              child: Text(
                                _pincodeMessage!,
                                style:
                                    GoogleFonts.inter(
                                  fontSize: 11.5,
                                  fontWeight:
                                      FontWeight.w600,
                                  color: _isPincodeValid
                                      ? const Color(
                                          0xFF2E7D32)
                                      : Colors
                                          .red.shade700,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // =================================================
                // DESCRIPTION
                // =================================================

                Padding(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Product Description',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight:
                              FontWeight.bold,
                          color:
                              AppTheme.textPrimary,
                        ),
                      ),

                      const SizedBox(height: 6),

                      Text(
                        product.description,
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color:
                              AppTheme.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                // =================================================
                // SIMILAR PRODUCTS
                // =================================================

                if (similarProducts.isNotEmpty) ...[
                  const SizedBox(height: 20),

                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    child: Row(
                      mainAxisAlignment:
                          MainAxisAlignment
                              .spaceBetween,
                      children: [
                        Text(
                          'Explore Similar Items',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight:
                                FontWeight.bold,
                            color: AppTheme
                                .textPrimary,
                          ),
                        ),
                        Text(
                          'View all',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight:
                                FontWeight.bold,
                            color: AppTheme
                                .primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 10),

                  GridView.builder(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    itemCount:
                        similarProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder:
                        (context, index) {
                      return ProductCard(
                        product:
                            similarProducts[index],
                      );
                    },
                  ),
                ],

                // =================================================
                // RECOMMENDED
                // =================================================

                if (recommendedProducts.isNotEmpty) ...[
                  const SizedBox(height: 20),

                  Padding(
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    child: Text(
                      'Recommended For You',
                      style: GoogleFonts.inter(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            AppTheme.textPrimary,
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  GridView.builder(
                    shrinkWrap: true,
                    physics:
                        const NeverScrollableScrollPhysics(),
                    padding:
                        const EdgeInsets.symmetric(
                      horizontal: 16,
                    ),
                    itemCount:
                        recommendedProducts.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder:
                        (context, index) {
                      return ProductCard(
                        product:
                            recommendedProducts[index],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),

          // ======================================================
          // TOP OVERLAY
          // ======================================================

          Positioned(
            top: topPadding + 8,
            left: 14,
            right: 14,
            child: Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween,
              children: [
                GestureDetector(
                  onTap: () =>
                      Navigator.pop(context),
                  child: Container(
                    padding:
                        const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white
                          .withValues(alpha: 0.85),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black
                              .withValues(alpha: 0.08),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.arrow_back_rounded,
                      color:
                          AppTheme.textPrimary,
                      size: 22,
                    ),
                  ),
                ),

                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        setState(() {
                          _isFavorite =
                              !_isFavorite;
                        });
                      },
                      child: Container(
                        padding:
                            const EdgeInsets.all(
                          8,
                        ),
                        decoration:
                            BoxDecoration(
                          color: Colors.white
                              .withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withValues(alpha: 0.08),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: Icon(
                          _isFavorite
                              ? Icons.favorite
                              : Icons
                                  .favorite_border_rounded,
                          color: _isFavorite
                              ? AppTheme
                                  .primaryColor
                              : AppTheme
                                  .textPrimary,
                          size: 20,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    GestureDetector(
                      onTap: _isSharing ? null : _shareProduct,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: _isSharing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    AppTheme.textPrimary,
                                  ),
                                ),
                              )
                            : const Icon(
                                Icons.share_outlined,
                                color: AppTheme.textPrimary,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ======================================================
          // BOTTOM ACTION BAR
          // ======================================================

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding:
                  const EdgeInsets.fromLTRB(
                16,
                12,
                16,
                20,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black
                        .withValues(alpha: 0.06),
                    blurRadius: 12,
                    offset:
                        const Offset(0, -4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed:
                          _showExtraSpecialBottomSheet,
                      icon: const Icon(
                        Icons
                            .shopping_cart_outlined,
                        color: AppTheme
                            .secondaryColor,
                        size: 16,
                      ),
                      label: Text(
                        'Extra Special✨',
                        style:
                            GoogleFonts.inter(
                          fontWeight:
                              FontWeight.bold,
                          color: AppTheme
                              .secondaryColor,
                          fontSize: 12,
                        ),
                      ),
                      style: OutlinedButton
                          .styleFrom(
                        backgroundColor:
                            const Color(
                          0xFFF4F9F4,
                        ),
                        side: BorderSide(
                          color: AppTheme
                              .secondaryColor
                              .withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                        shape:
                            RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(
                            16,
                          ),
                        ),
                        padding:
                            const EdgeInsets
                                .symmetric(
                          vertical: 12,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  Expanded(
                    child: product.isRequestOrder
                        ? ElevatedButton(
                            onPressed: () => RequestOrderBottomSheet.show(context, product),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF16A34A),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              padding: const EdgeInsets.symmetric(
                                vertical: 8,
                              ),
                              elevation: 0,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Request',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 13,
                                    height: 1.1,
                                  ),
                                ),
                                Text(
                                  'Order',
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 12,
                                    height: 1.1,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : (product.isOutOfStockItem
                            ? ElevatedButton.icon(
                                onPressed: (_isNotifyRequested || _isSubmittingNotify)
                                    ? null
                                    : _onNotifyMePressed,
                                icon: _isSubmittingNotify
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            Colors.white,
                                          ),
                                        ),
                                      )
                                    : Icon(
                                        _isNotifyRequested
                                            ? Icons.check_circle_rounded
                                            : Icons.notifications_active_outlined,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                label: Text(
                                  _isSubmittingNotify
                                      ? 'Saving...'
                                      : (_isNotifyRequested
                                          ? 'Request done'
                                          : 'Notify Me'),
                                  style: GoogleFonts.inter(
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _isNotifyRequested
                                      ? const Color(0xFF15803D)
                                      : const Color(0xFF16A34A),
                                  disabledBackgroundColor:
                                      const Color(0xFF15803D).withValues(alpha: 0.85),
                                  disabledForegroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  elevation: 0,
                                ),
                              )
                            : ElevatedButton.icon(
                                onPressed: _onAddToCartPressed,
                                icon: const Icon(
                                  Icons
                                      .shopping_cart_outlined,
                                  color: Colors.white,
                                  size: 16,
                                ),
                                label: Text(
                                  'Add to Cart',
                                  style:
                                      GoogleFonts.inter(
                                    fontWeight:
                                        FontWeight.bold,
                                    color: Colors.white,
                                    fontSize: 13,
                                  ),
                                ),
                                style:
                                    ElevatedButton.styleFrom(
                                  backgroundColor:
                                      AppTheme.primaryColor,
                                  shape:
                                      RoundedRectangleBorder(
                                    borderRadius:
                                        BorderRadius.circular(
                                      16,
                                    ),
                                  ),
                                  padding:
                                      const EdgeInsets
                                          .symmetric(
                                    vertical: 12,
                                  ),
                                  elevation: 0,
                                ),
                              )),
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

// ============================================================================
// FULL SCREEN IMAGE VIEWER (Double Tap Zoom & Smooth Pan)
// ============================================================================

class _FullScreenImageViewer extends StatefulWidget {
  final List<String> images;
  final int initialIndex;

  const _FullScreenImageViewer({
    required this.images,
    required this.initialIndex,
  });

  @override
  State<_FullScreenImageViewer> createState() =>
      _FullScreenImageViewerState();
}

class _FullScreenImageViewerState
    extends State<_FullScreenImageViewer> {
  late final PageController _pageController;
  late int _currentIndex;
  bool _isCurrentPageZoomed = false;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(
      initialPage: widget.initialIndex,
    );
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onZoomChanged(bool isZoomed) {
    if (_isCurrentPageZoomed != isZoomed) {
      setState(() {
        _isCurrentPageZoomed = isZoomed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            // ========================================================
            // ZOOMABLE IMAGE PAGES
            // ========================================================

            if (widget.images.isEmpty)
              const Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white54,
                  size: 60,
                ),
              )
            else
              PageView.builder(
                controller: _pageController,
                physics: _isCurrentPageZoomed
                    ? const NeverScrollableScrollPhysics()
                    : const BouncingScrollPhysics(),
                itemCount: widget.images.length,
                onPageChanged: (index) {
                  setState(() {
                    _currentIndex = index;
                    _isCurrentPageZoomed = false;
                  });
                },
                itemBuilder: (context, index) {
                  return _ZoomableImageItem(
                    imageUrl: widget.images[index],
                    index: index,
                    onZoomChanged: _onZoomChanged,
                  );
                },
              ),

            // ========================================================
            // CLOSE BUTTON (Top Center above image)
            // ========================================================

            Positioned(
              top: 24,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.25),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ),
            ),

            // ========================================================
            // IMAGE COUNTER
            // ========================================================

            if (widget.images.length > 1)
              Positioned(
                top: 18,
                right: 18,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${_currentIndex + 1} / ${widget.images.length}',
                    style: GoogleFonts.inter(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

            // ========================================================
            // BOTTOM HINT
            // ========================================================

            Positioned(
              bottom: 20,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.zoom_in_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          'Double tap or pinch to zoom • Drag to pan',
                          style: GoogleFonts.inter(
                            color: Colors.white,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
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

class _ZoomableImageItem extends StatefulWidget {
  final String imageUrl;
  final int index;
  final ValueChanged<bool> onZoomChanged;

  const _ZoomableImageItem({
    required this.imageUrl,
    required this.index,
    required this.onZoomChanged,
  });

  @override
  State<_ZoomableImageItem> createState() => _ZoomableImageItemState();
}

class _ZoomableImageItemState extends State<_ZoomableImageItem>
    with SingleTickerProviderStateMixin {
  late final TransformationController _transformationController;
  late final AnimationController _animationController;
  Animation<Matrix4>? _zoomAnimation;
  TapDownDetails? _doubleTapDetails;

  @override
  void initState() {
    super.initState();
    _transformationController = TransformationController();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    )..addListener(() {
        if (_zoomAnimation != null) {
          _transformationController.value = _zoomAnimation!.value;
        }
      });

    _transformationController.addListener(_onTransformationChanged);
  }

  void _onTransformationChanged() {
    final currentScale = _transformationController.value.getMaxScaleOnAxis();
    widget.onZoomChanged(currentScale > 1.05);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onTransformationChanged);
    _transformationController.dispose();
    _animationController.dispose();
    super.dispose();
  }

  void _handleDoubleTap() {
    final Matrix4 currentMatrix = _transformationController.value;
    final double currentScale = currentMatrix.getMaxScaleOnAxis();

    final Matrix4 targetMatrix;
    if (currentScale > 1.1) {
      // Zoom out back to normal 1.0x
      targetMatrix = Matrix4.identity();
    } else {
      // Zoom in to 2.8x at tapped point
      const double targetScale = 2.8;
      final Offset tapPosition = _doubleTapDetails?.localPosition ??
          Offset(
            MediaQuery.of(context).size.width / 2,
            MediaQuery.of(context).size.height / 2,
          );

      final double x = -tapPosition.dx * (targetScale - 1);
      final double y = -tapPosition.dy * (targetScale - 1);

      targetMatrix = Matrix4.diagonal3Values(targetScale, targetScale, 1.0)
        ..setTranslationRaw(x, y, 0.0);
    }

    _zoomAnimation = Matrix4Tween(
      begin: currentMatrix,
      end: targetMatrix,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOutCubic,
      ),
    );

    _animationController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onDoubleTapDown: (details) {
        _doubleTapDetails = details;
      },
      onDoubleTap: _handleDoubleTap,
      child: InteractiveViewer(
        transformationController: _transformationController,
        minScale: 1.0,
        maxScale: 5.0,
        panEnabled: true,
        scaleEnabled: true,
        clipBehavior: Clip.none,
        boundaryMargin: const EdgeInsets.all(0),
        child: Center(
          child: Hero(
            tag: 'product-image-full-${widget.index}',
            child: AppCachedImage(
              imageUrl: widget.imageUrl,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              errorWidget: const Center(
                child: Icon(
                  Icons.image_not_supported_outlined,
                  color: Colors.white54,
                  size: 60,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Animated WhatsApp Enquire Now Button with tactile tap micro-animation
class _AnimatedEnquireButton extends StatefulWidget {
  final VoidCallback onTap;

  const _AnimatedEnquireButton({required this.onTap});

  @override
  State<_AnimatedEnquireButton> createState() => _AnimatedEnquireButtonState();
}

class _AnimatedEnquireButtonState extends State<_AnimatedEnquireButton> {
  double _scale = 1.0;

  void _handleTap() async {
    setState(() => _scale = 0.88);
    await Future.delayed(const Duration(milliseconds: 90));
    if (mounted) setState(() => _scale = 1.06);
    await Future.delayed(const Duration(milliseconds: 90));
    if (mounted) setState(() => _scale = 1.0);
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _handleTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 100),
        curve: Curves.easeInOut,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8.5),
          decoration: BoxDecoration(
            color: const Color(0xFF25D366),
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF25D366).withValues(alpha: 0.35),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.chat_bubble_rounded,
                color: Colors.white,
                size: 15,
              ),
              const SizedBox(width: 6),
              Text(
                'Enquire Now',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}