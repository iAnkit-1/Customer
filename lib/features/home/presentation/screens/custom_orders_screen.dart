import 'dart:io';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/utils/auth_guard.dart';
import 'package:flower_studio/features/cart/presentation/screens/cart_screen.dart';
import 'package:flower_studio/features/checkout/presentation/screens/order_success_screen.dart';

class CustomOrdersScreen extends StatefulWidget {
  final String? initialCategory;

  const CustomOrdersScreen({super.key, this.initialCategory});

  static Future<void> open(BuildContext context, {String? category}) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => CustomOrdersScreen(initialCategory: category),
      ),
    );
  }

  @override
  State<CustomOrdersScreen> createState() => _CustomOrdersScreenState();
}

class _CustomOrdersScreenState extends State<CustomOrdersScreen> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];

  String _selectedCategory = 'Bouquets & Arrangements';
  double _approxBudget = 1500;
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTimeSlot = 'Evening (4:00 PM – 7:00 PM)';

  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _deliveryAddressController = TextEditingController();

  bool _isSubmitting = false;
  String _uploadStatusText = '';

  final List<String> _orderCategories = [
    'Bouquets & Arrangements',
    'Luxury Gift Hampers',
    'Floral Jewellery (Haldi / Mehendi)',
    'Event Stage & Car Decor',
    'Cake & Flowers Combo',
    'Puja Garland & Floral Offering',
  ];

  // Approximate budget presets from 500 to 5000
  final List<double> _budgetPresets = [500, 1000, 1500, 2000, 2500, 3500, 5000];

  final List<String> _deliveryTimeSlots = [
    'Morning (9:00 AM – 1:00 PM)',
    'Afternoon (1:00 PM – 4:00 PM)',
    'Evening (4:00 PM – 7:00 PM)',
    'Midnight Surprise (11:00 PM – 12:00 AM)',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialCategory != null && _orderCategories.contains(widget.initialCategory)) {
      _selectedCategory = widget.initialCategory!;
    }
    _prefillUserData();
  }

  Future<void> _prefillUserData() async {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();

    final phone = cartProvider.userPhone.isNotEmpty
        ? cartProvider.userPhone
        : (prefs.getString('user_phone') ?? user?.phoneNumber ?? '');

    final name = cartProvider.userName.isNotEmpty
        ? cartProvider.userName
        : (prefs.getString('user_name') ?? user?.displayName ?? '');

    final address = cartProvider.deliveryAddress.isNotEmpty
        ? cartProvider.deliveryAddress
        : (prefs.getString('user_address') ?? '');

    if (mounted) {
      setState(() {
        if (_phoneController.text.isEmpty && phone.isNotEmpty) {
          _phoneController.text = phone.replaceAll('+91', '').trim();
        }
        if (_nameController.text.isEmpty && name.isNotEmpty) {
          _nameController.text = name;
        }
        if (_deliveryAddressController.text.isEmpty && address.isNotEmpty) {
          _deliveryAddressController.text = address;
        }
      });
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _deliveryAddressController.dispose();
    super.dispose();
  }

  /// Directly picks images from Gallery (Take a photo option removed)
  Future<void> _pickGalleryImages() async {
    try {
      if (_selectedImages.length >= 5) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Maximum 5 reference photos allowed.')),
        );
        return;
      }

      // Pick multiple images from gallery
      final List<XFile> images = await _picker.pickMultiImage(
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );

      if (images.isNotEmpty) {
        setState(() {
          for (final img in images) {
            if (_selectedImages.length < 5) {
              _selectedImages.add(img);
            }
          }
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not access gallery: $e')),
        );
      }
    }
  }

  /// Main entry point for submission - Requires login first
  void _handleSubmitTapped() {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final desc = _descriptionController.text.trim();

    if (desc.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please describe your custom order requirements.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (phone.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Please enter your phone number.',
            style: GoogleFonts.inter(fontWeight: FontWeight.w500),
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    // Enforce Login Guard before submitting custom order
    AuthGuard.requireAuth(
      context,
      onAuthenticated: () {
        _prefillUserData();
        _executeOrderSubmission();
      },
    );
  }

  /// Executes custom order creation and stores it as a placed order
  Future<void> _executeOrderSubmission() async {
    final name = _nameController.text.trim().isNotEmpty
        ? _nameController.text.trim()
        : 'Valued Customer';
    final phone = _phoneController.text.trim();
    final desc = _descriptionController.text.trim();
    final address = _deliveryAddressController.text.trim().isNotEmpty
        ? _deliveryAddressController.text.trim()
        : 'Direct Custom Floral Delivery';

    final user = FirebaseAuth.instance.currentUser;
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    final userId = user?.uid ?? (cartProvider.isLoggedIn ? cartProvider.userPhone : '');

    setState(() {
      _isSubmitting = true;
      _uploadStatusText = 'Uploading reference photos...';
    });

    final List<String> uploadedCdnUrls = [];

    // 1. Upload reference photos to Cloudflare R2
    for (int i = 0; i < _selectedImages.length; i++) {
      final img = _selectedImages[i];
      try {
        final bytes = await img.readAsBytes();
        final ext = img.name.contains('.') ? img.name.split('.').last : 'jpg';
        final uploadedUrl = await ApiService.uploadImageToR2(
          bytes: bytes,
          fileName: 'custom_order_${DateTime.now().millisecondsSinceEpoch}_$i.$ext',
          folder: 'custom-orders',
        );
        if (uploadedUrl != null && uploadedUrl.isNotEmpty) {
          uploadedCdnUrls.add(uploadedUrl);
        }
      } catch (uploadErr) {
        debugPrint('Custom order image upload error: $uploadErr');
      }
    }

    setState(() {
      _uploadStatusText = 'Placing your custom order...';
    });

    String createdOrderId = '';

    // 2. Create the order with 'PLACED' status in backend orders collection
    try {
      final orderRes = await ApiService.createOrder(
        userId: userId,
        userPhone: phone,
        recipientName: name,
        recipientPhone: phone,
        deliveryAddress: address,
        giftMessage: desc,
        items: [
          {
            'productId': 'custom-${DateTime.now().millisecondsSinceEpoch}',
            'productTitle': 'Custom Order: $_selectedCategory',
            'category': 'custom',
            'quantity': 1,
            'listingPrice': _approxBudget,
            'orderPrice': _approxBudget,
            'imageUrl': uploadedCdnUrls.isNotEmpty ? uploadedCdnUrls.first : '',
            'images': uploadedCdnUrls,
            'cakeMessage': desc,
            'deliveryDate': _deliveryDate.toIso8601String(),
            'deliverySlot': _selectedTimeSlot,
          }
        ],
        itemsSubtotalListing: _approxBudget,
        totalDiscount: 0.0,
        addonsSubtotal: 0.0,
        deliveryTotal: 0.0,
        grandTotal: _approxBudget,
        paymentMethod: 'COD',
      );

      createdOrderId = (orderRes['orderId'] ?? orderRes['order_id'] ?? '').toString();
      if (createdOrderId.isNotEmpty) {
        await ApiService.saveOrderIdLocally(createdOrderId);
      }
    } catch (orderErr) {
      debugPrint('[CustomOrdersScreen] createOrder notice: $orderErr');
    }

    // 3. Also store in custom_orders collection for the dedicated Florist desk
    try {
      await ApiService.createCustomOrder(
        customerName: name,
        customerPhone: phone,
        category: _selectedCategory,
        description: desc,
        budget: _approxBudget,
        requiredDate: _deliveryDate,
        timeSlot: _selectedTimeSlot,
        deliveryAddress: address,
        referenceImages: uploadedCdnUrls,
      );
    } catch (e) {
      debugPrint('[CustomOrdersScreen] createCustomOrder notice: $e');
    }

    // 4. Send WhatsApp Notification summary for fast florist coordination
    final formattedDate = DateFormat('dd MMM yyyy').format(_deliveryDate);
    final String imageLinksSection = uploadedCdnUrls.isNotEmpty
        ? '\n📸 *Reference Photos (${uploadedCdnUrls.length}):*\n${uploadedCdnUrls.map((u) => '• $u').join('\n')}\n'
        : (_selectedImages.isNotEmpty ? '📸 *Reference Images attached:* ${_selectedImages.length} image(s)\n' : '');

    final msg = '''✨ *NEW CUSTOM FLORAL ORDER PLACED* ✨
━━━━━━━━━━━━━━━━━━━━
📦 *Order ID:* ${createdOrderId.isNotEmpty ? createdOrderId : 'Custom Inquiry'}
🎨 *Category:* $_selectedCategory
💰 *Approx Budget:* ₹${_approxBudget.toStringAsFixed(0)}
📅 *Required Date:* $formattedDate
⏰ *Time Slot:* $_selectedTimeSlot
━━━━━━━━━━━━━━━━━━━━
📝 *Design Notes / Vision:*
$desc
━━━━━━━━━━━━━━━━━━━━
👤 *Customer Name:* $name
📱 *Phone:* $phone
${address.isNotEmpty ? '📍 *Delivery Location:* $address\n' : ''}$imageLinksSection━━━━━━━━━━━━━━━━━━━━
_Placed via Flower Studio Custom Studio_''';

    final whatsappUrl = Uri.parse('https://wa.me/919876543210?text=${Uri.encodeComponent(msg)}');

    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}

    if (!mounted) return;

    setState(() {
      _isSubmitting = false;
      _uploadStatusText = '';
    });

    // 5. Navigate to Order Success Screen showing order status 'PLACED' in My Orders
    if (createdOrderId.isNotEmpty) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => OrderSuccessScreen(
            databaseOrderId: createdOrderId,
            paymentMethod: 'Cash on Delivery / Custom Order',
            paymentStatus: 'PENDING_COD',
            orderStatus: 'PLACED',
            recipientName: name,
            deliveryAddress: address,
            grandTotal: _approxBudget,
          ),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Your custom order has been placed successfully! 🌸',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartProvider = Provider.of<CartProvider>(context);

    return Scaffold(
      backgroundColor: const Color(0xFFFAF8F5), // Warm organic luxury cream background
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black.withValues(alpha: 0.08),
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppTheme.textPrimary, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Custom Orders',
              style: GoogleFonts.cinzel(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E1E1E),
                letterSpacing: 0.5,
              ),
            ),
            Text(
              'Bespoke florals, cakes & hampers',
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.w400,
                color: Colors.grey.shade600,
              ),
            ),
          ],
        ),
        actions: [
          // Shopping Cart with Live Badge
          GestureDetector(
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (context) => const CartScreen()),
              );
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF4EBE8),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.shopping_bag_outlined,
                      color: Color(0xFF8B1E3F),
                      size: 20,
                    ),
                  ),
                  if (cartProvider.items.isNotEmpty)
                    Positioned(
                      right: 2,
                      top: 4,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(
                          color: Color(0xFFC00A2C),
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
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
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🌸 HERO HEADER WITH fg3.gif ON THE LEFT AND WARM TEXT ON THE RIGHT
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFE5EA)),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF8B1E3F).withValues(alpha: 0.04),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // Left: Backgroundless GIF Animation
                        SizedBox(
                          width: 92,
                          height: 92,
                          child: Image.asset(
                            'assets/images/fg3.gif',
                            width: 92,
                            height: 92,
                            fit: BoxFit.contain,
                            gaplessPlayback: true,
                            filterQuality: FilterQuality.medium,
                            errorBuilder: (context, error, stackTrace) {
                              return Container(
                                width: 88,
                                height: 88,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF0F3),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: const Icon(
                                  Icons.local_florist_rounded,
                                  color: Color(0xFFC00A2C),
                                  size: 38,
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Right: Thoughtfully Crafted Bespoke Text
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Crafted Just For You',
                                style: GoogleFonts.cinzel(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w700,
                                  color: const Color(0xFF8B1E3F),
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Share your vision, color palette, or reference photos. Our floral artists will handcraft it with fresh blooms.',
                                style: GoogleFonts.inter(
                                  fontSize: 11.5,
                                  color: const Color(0xFF5C5C5C),
                                  height: 1.35,
                                  fontWeight: FontWeight.w400,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 1. ORDER CATEGORY / OCCASION
                  _buildSectionCard(
                    stepNumber: '1',
                    title: 'Select Category',
                    subtitle: 'What would you like us to handcraft?',
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _orderCategories.map((cat) {
                        final isSelected = _selectedCategory == cat;
                        return ChoiceChip(
                          label: Text(cat),
                          selected: isSelected,
                          selectedColor: const Color(0xFFC00A2C),
                          labelStyle: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected ? Colors.white : const Color(0xFF2C2C2C),
                          ),
                          backgroundColor: const Color(0xFFF9F9F9),
                          elevation: 0,
                          pressElevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isSelected
                                  ? const Color(0xFFC00A2C)
                                  : Colors.grey.shade300,
                              width: isSelected ? 1.4 : 1.0,
                            ),
                          ),
                          onSelected: (selected) {
                            if (selected) setState(() => _selectedCategory = cat);
                          },
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 2. REFERENCE PHOTOS (GALLERY ONLY)
                  _buildSectionCard(
                    stepNumber: '2',
                    title: 'Upload Reference Photos',
                    subtitle: 'Optional • Choose up to 5 photos from gallery',
                    trailing: Text(
                      '${_selectedImages.length}/5',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFFC00A2C),
                      ),
                    ),
                    child: SizedBox(
                      height: 88,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          // Add Photo Card (Directly triggers Gallery)
                          GestureDetector(
                            onTap: _selectedImages.length >= 5 ? null : _pickGalleryImages,
                            child: Container(
                              width: 88,
                              height: 88,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFF5F6),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: const Color(0xFFFFCDD2),
                                  width: 1.2,
                                ),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Icon(
                                    Icons.add_photo_alternate_rounded,
                                    color: Color(0xFFC00A2C),
                                    size: 26,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Add Photo',
                                    style: GoogleFonts.inter(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      color: const Color(0xFFC00A2C),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                          // Selected Image Thumbnails
                          ..._selectedImages.asMap().entries.map((entry) {
                            final idx = entry.key;
                            final img = entry.value;
                            return Container(
                              width: 88,
                              height: 88,
                              margin: const EdgeInsets.only(right: 10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade300),
                                image: DecorationImage(
                                  image: kIsWeb
                                      ? NetworkImage(img.path)
                                      : FileImage(File(img.path)) as ImageProvider,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Align(
                                alignment: Alignment.topRight,
                                child: GestureDetector(
                                  onTap: () => setState(() => _selectedImages.removeAt(idx)),
                                  child: Container(
                                    margin: const EdgeInsets.all(4),
                                    padding: const EdgeInsets.all(4),
                                    decoration: const BoxDecoration(
                                      color: Colors.black87,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close_rounded,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 3. APPROXIMATE BUDGET (RANGE 500 TO 5000 + BUTTONS)
                  _buildSectionCard(
                    stepNumber: '3',
                    title: 'Approximate Budget',
                    subtitle: 'Select or slide to your desired budget',
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF0F3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFFCDD2)),
                      ),
                      child: Text(
                        '₹${_approxBudget.toInt()}',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: const Color(0xFFC00A2C),
                        ),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Budget Slider (500 to 5000)
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: const Color(0xFFC00A2C),
                            inactiveTrackColor: Colors.grey.shade200,
                            thumbColor: const Color(0xFFC00A2C),
                            overlayColor: const Color(0xFFC00A2C).withValues(alpha: 0.15),
                            trackHeight: 4,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                          ),
                          child: Slider(
                            value: _approxBudget.clamp(500, 5000),
                            min: 500,
                            max: 5000,
                            divisions: 45,
                            onChanged: (val) => setState(() => _approxBudget = val),
                          ),
                        ),

                        const SizedBox(height: 4),

                        // Quick Select Budget Preset Buttons (500 to 5000)
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _budgetPresets.map((b) {
                            final isSelected = (_approxBudget - b).abs() < 50;
                            return ActionChip(
                              label: Text('₹${b.toInt()}'),
                              backgroundColor: isSelected
                                  ? const Color(0xFFC00A2C)
                                  : Colors.white,
                              labelStyle: GoogleFonts.inter(
                                fontSize: 12,
                                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                color: isSelected ? Colors.white : const Color(0xFF333333),
                              ),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: isSelected
                                      ? const Color(0xFFC00A2C)
                                      : Colors.grey.shade300,
                                ),
                              ),
                              onPressed: () => setState(() => _approxBudget = b),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 4. DELIVERY DATE & TIME
                  _buildSectionCard(
                    stepNumber: '4',
                    title: 'Required Delivery Date & Time',
                    subtitle: 'When should we deliver or prepare this?',
                    child: Column(
                      children: [
                        InkWell(
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: _deliveryDate,
                              firstDate: DateTime.now(),
                              lastDate: DateTime.now().add(const Duration(days: 90)),
                              builder: (context, child) {
                                return Theme(
                                  data: Theme.of(context).copyWith(
                                    colorScheme: const ColorScheme.light(
                                      primary: Color(0xFFC00A2C),
                                      onPrimary: Colors.white,
                                      onSurface: Colors.black87,
                                    ),
                                  ),
                                  child: child!,
                                );
                              },
                            );
                            if (picked != null) {
                              setState(() => _deliveryDate = picked);
                            }
                          },
                          borderRadius: BorderRadius.circular(14),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF9F9F9),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: Colors.grey.shade300),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_rounded,
                                  color: Color(0xFFC00A2C),
                                  size: 20,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Delivery Date',
                                        style: GoogleFonts.inter(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEEE, dd MMMM yyyy').format(_deliveryDate),
                                        style: GoogleFonts.inter(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: const Color(0xFF1E1E1E),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Text(
                                  'CHANGE',
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFFC00A2C),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 12),

                        // Time Slots
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _deliveryTimeSlots.map((slot) {
                            final isSelected = _selectedTimeSlot == slot;
                            return ChoiceChip(
                              label: Text(slot),
                              selected: isSelected,
                              selectedColor: const Color(0xFFC00A2C),
                              labelStyle: GoogleFonts.inter(
                                fontSize: 11.5,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
                                color: isSelected ? Colors.white : const Color(0xFF333333),
                              ),
                              backgroundColor: const Color(0xFFF9F9F9),
                              elevation: 0,
                              pressElevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                                side: BorderSide(
                                  color: isSelected
                                      ? const Color(0xFFC00A2C)
                                      : Colors.grey.shade300,
                                ),
                              ),
                              onSelected: (selected) {
                                if (selected) setState(() => _selectedTimeSlot = slot);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // 5. DESIGN NOTES & CONTACT INFO
                  _buildSectionCard(
                    stepNumber: '5',
                    title: 'Your Vision & Details',
                    subtitle: 'Tell us how you want it designed',
                    child: Column(
                      children: [
                        TextField(
                          controller: _descriptionController,
                          maxLines: 3,
                          decoration: InputDecoration(
                            hintText:
                                'Tell us flower colors, custom cake message, specific theme, or details... *',
                            hintStyle: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade500),
                            filled: true,
                            fillColor: const Color(0xFFF9F9F9),
                            contentPadding: const EdgeInsets.all(14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFC00A2C), width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        TextField(
                          controller: _nameController,
                          decoration: InputDecoration(
                            hintText: 'Your Name',
                            hintStyle: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade500),
                            prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                            filled: true,
                            fillColor: const Color(0xFFF9F9F9),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFC00A2C), width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        TextField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: InputDecoration(
                            hintText: 'WhatsApp / Contact Number *',
                            hintStyle: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade500),
                            prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                            filled: true,
                            fillColor: const Color(0xFFF9F9F9),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFC00A2C), width: 1.5),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        TextField(
                          controller: _deliveryAddressController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: 'Delivery Location / Address (Optional)',
                            hintStyle: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade500),
                            prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                            filled: true,
                            fillColor: const Color(0xFFF9F9F9),
                            contentPadding: const EdgeInsets.all(14),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: Colors.grey.shade300),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: const BorderSide(color: Color(0xFFC00A2C), width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 💎 STICKY BOTTOM ACTION BAR WITH 'Submit Order'
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 18),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade200)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _handleSubmitTapped,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFC00A2C),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Text(
                              _uploadStatusText.isNotEmpty
                                  ? _uploadStatusText
                                  : 'Submitting Order...',
                              style: GoogleFonts.inter(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.shopping_bag_rounded, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Submit Order (₹${_approxBudget.toInt()})',
                              style: GoogleFonts.inter(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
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
    );
  }

  /// Reusable Card Container for Eye-Friendly Sectioned UI
  Widget _buildSectionCard({
    required String stepNumber,
    required String title,
    required String subtitle,
    required Widget child,
    Widget? trailing,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Step Badge
              Container(
                width: 24,
                height: 24,
                decoration: const BoxDecoration(
                  color: Color(0xFFFFF0F3),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    stepNumber,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFFC00A2C),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF1E1E1E),
                      ),
                    ),
                    Text(
                      subtitle,
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}
