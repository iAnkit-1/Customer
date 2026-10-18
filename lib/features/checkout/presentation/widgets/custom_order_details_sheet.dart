import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';

class CustomOrderDetailsSheet extends StatelessWidget {
  final Map<String, dynamic> itemMap;
  final Map<String, dynamic> order;

  const CustomOrderDetailsSheet({
    super.key,
    required this.itemMap,
    required this.order,
  });

  static Future<void> show(BuildContext context, {
    required Map<String, dynamic> itemMap,
    required Map<String, dynamic> order,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CustomOrderDetailsSheet(
        itemMap: itemMap,
        order: order,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String orderId = (order['orderId'] ?? order['id'] ?? 'CUSTOM-ORDER').toString();
    final String orderStatus = (order['orderStatus'] ?? order['delivery_status'] ?? order['status'] ?? 'Placed').toString();

    // 1. Extract Category
    String category = (order['category'] ?? itemMap['categoryName'] ?? '').toString();
    if (category.isEmpty || category.toLowerCase() == 'custom') {
      final rawTitle = (itemMap['productTitle'] ?? itemMap['product_title'] ?? itemMap['productName'] ?? '').toString();
      if (rawTitle.toLowerCase().startsWith('custom order:')) {
        category = rawTitle.substring('custom order:'.length).trim();
      } else if (rawTitle.isNotEmpty) {
        category = rawTitle;
      } else {
        category = 'Custom Floral Request';
      }
    }

    // 2. Extract Budget
    final double budget = double.tryParse((itemMap['orderPrice'] ?? itemMap['price'] ?? order['budget'] ?? order['grandTotal'] ?? 0).toString()) ?? 0.0;

    // 3. Extract Delivery Date & Time Slot
    String formattedDate = '';
    final rawDate = (itemMap['deliveryDate'] ?? order['requiredDate'] ?? order['deliveryDate'] ?? '').toString();
    if (rawDate.isNotEmpty) {
      try {
        final parsed = DateTime.parse(rawDate);
        formattedDate = DateFormat('dd MMM yyyy').format(parsed);
      } catch (_) {
        formattedDate = rawDate;
      }
    } else {
      formattedDate = 'As scheduled';
    }

    final String timeSlot = (itemMap['deliverySlot'] ?? order['timeSlot'] ?? order['deliverySlot'] ?? 'Standard Delivery Slot').toString();

    // 4. Extract Description / Notes
    final String description = (itemMap['cakeMessage'] ?? order['description'] ?? order['giftMessage'] ?? 'No specific design notes provided.').toString().trim();

    // 5. Extract Reference Images
    final List<String> referenceImages = [];
    final rawImages = itemMap['images'] ?? order['referenceImages'];
    if (rawImages is List) {
      for (var img in rawImages) {
        if (img != null && img.toString().trim().isNotEmpty) {
          referenceImages.add(img.toString().trim());
        }
      }
    }
    final singleImg = (itemMap['imageUrl'] ?? itemMap['product_image'] ?? '').toString().trim();
    if (singleImg.isNotEmpty && !referenceImages.contains(singleImg)) {
      referenceImages.insert(0, singleImg);
    }

    // 6. Recipient & Address Details
    final delDetails = order['deliveryDetails'] is Map<String, dynamic>
        ? order['deliveryDetails'] as Map<String, dynamic>
        : <String, dynamic>{};
    final String customerName = (delDetails['recipientName'] ?? order['recipientName'] ?? order['customerName'] ?? 'Customer').toString();
    final String customerPhone = (delDetails['recipientPhone'] ?? order['recipientPhone'] ?? order['customerPhone'] ?? order['userPhone'] ?? '').toString();
    final String address = (delDetails['fullAddress'] ?? order['deliveryAddress'] ?? order['delivery_address'] ?? 'Hand delivery').toString();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        children: [
          // Drag Handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4.5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.design_services_outlined,
                    color: AppTheme.errorColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Custom Order Details',
                        style: GoogleFonts.inter(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      Text(
                        'Order #$orderId',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTheme.errorColor, width: 1),
                  ),
                  child: Text(
                    orderStatus.toUpperCase(),
                    style: GoogleFonts.inter(
                      color: AppTheme.errorColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: Colors.black54),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          // Scrollable Content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reference Images Gallery / Carousel
                  if (referenceImages.isNotEmpty) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'REFERENCE PHOTOS (${referenceImages.length})',
                          style: GoogleFonts.inter(
                            fontSize: 11.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade600,
                            letterSpacing: 0.5,
                          ),
                        ),
                        Text(
                          'Tap photo to zoom',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: Colors.grey.shade500,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 120,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: referenceImages.length,
                        separatorBuilder: (context, index) => const SizedBox(width: 10),
                        itemBuilder: (context, index) {
                          final imgUrl = referenceImages[index];
                          return GestureDetector(
                            onTap: () => _openImageZoom(context, imgUrl),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Stack(
                                children: [
                                  AppCachedImage(
                                    imageUrl: imgUrl,
                                    width: 120,
                                    height: 120,
                                    fit: BoxFit.cover,
                                    errorWidget: Container(
                                      width: 120,
                                      height: 120,
                                      color: Colors.grey.shade200,
                                      child: const Icon(Icons.broken_image, color: Colors.grey),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.5),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.fullscreen_rounded,
                                        color: Colors.white,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 18),
                  ],

                  // Category & Estimated Budget Row
                  Row(
                    children: [
                      // Category Box
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBFBFB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFEBEBEB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.category_outlined, size: 16, color: AppTheme.errorColor),
                                  const SizedBox(width: 6),
                                  Text(
                                    'CATEGORY',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                category,
                                style: GoogleFonts.inter(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Budget Box
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFBFBFB),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFEBEBEB)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.currency_rupee_rounded, size: 16, color: AppTheme.errorColor),
                                  const SizedBox(width: 4),
                                  Text(
                                    'ESTIMATED BUDGET',
                                    style: GoogleFonts.inter(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey.shade600,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '₹${budget.toStringAsFixed(0)}',
                                style: GoogleFonts.inter(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),

                  // Delivery Schedule Box
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFBFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEBEBEB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.event_available_outlined, size: 16, color: AppTheme.errorColor),
                            const SizedBox(width: 6),
                            Text(
                              'DELIVERY SCHEDULE',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded, size: 14, color: Colors.black54),
                            const SizedBox(width: 6),
                            Text(
                              formattedDate,
                              style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                            ),
                            const SizedBox(width: 14),
                            const Icon(Icons.access_time_rounded, size: 14, color: Colors.black54),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                timeSlot,
                                style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Design Requirements & Description
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFBFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEBEBEB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.notes_rounded, size: 16, color: AppTheme.errorColor),
                            const SizedBox(width: 6),
                            Text(
                              'DESIGN REQUIREMENTS & NOTES',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          description.isNotEmpty ? description : 'No specific design notes provided.',
                          style: GoogleFonts.inter(
                            fontSize: 13,
                            color: Colors.black87,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Delivery Address
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFBFBFB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFEBEBEB)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.location_on_outlined, size: 16, color: AppTheme.errorColor),
                            const SizedBox(width: 6),
                            Text(
                              'DELIVERY RECIPIENT & ADDRESS',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          customerName,
                          style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.black87),
                        ),
                        if (customerPhone.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            customerPhone,
                            style: GoogleFonts.inter(fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                        const SizedBox(height: 4),
                        Text(
                          address,
                          style: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade800, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // WhatsApp Discussion Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      onPressed: () => _launchWhatsApp(orderId, category, referenceImages: referenceImages),
                      icon: const Icon(Icons.chat_bubble_rounded, color: Colors.white, size: 18),
                      label: Text(
                        'CHAT WITH FLOWER STUDIO',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 13,
                          letterSpacing: 0.5,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF25D366),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openImageZoom(BuildContext context, String imageUrl) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: Stack(
          alignment: Alignment.topRight,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: InteractiveViewer(
                minScale: 0.8,
                maxScale: 4.0,
                child: AppCachedImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: GestureDetector(
                onTap: () => Navigator.pop(ctx),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: const BoxDecoration(
                    color: Colors.black54,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, color: Colors.white, size: 20),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _launchWhatsApp(String orderId, String category, {List<String> referenceImages = const []}) async {
    final String imageLinks = referenceImages.isNotEmpty
        ? '\n\n📸 *Reference Images (${referenceImages.length}):*\n${referenceImages.map((u) => '• $u').join('\n')}'
        : '';
    final String message = Uri.encodeComponent(
      'Hello Flower Studio! I am inquiring about my Custom Order #$orderId ($category).$imageLinks',
    );
    final Uri whatsappUrl = Uri.parse('https://wa.me/919335401435?text=$message');
    try {
      if (await canLaunchUrl(whatsappUrl)) {
        await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
      } else {
        await launchUrl(whatsappUrl);
      }
    } catch (e) {
      debugPrint('Could not open WhatsApp for custom order: $e');
    }
  }
}
