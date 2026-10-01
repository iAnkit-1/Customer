import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class CustomOrderSheet extends StatefulWidget {
  final String? initialCategory;

  const CustomOrderSheet({super.key, this.initialCategory});

  static Future<void> show(BuildContext context, {String? category}) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CustomOrderSheet(initialCategory: category),
    );
  }

  @override
  State<CustomOrderSheet> createState() => _CustomOrderSheetState();
}

class _CustomOrderSheetState extends State<CustomOrderSheet> {
  final ImagePicker _picker = ImagePicker();
  final List<XFile> _selectedImages = [];
  
  String _selectedCategory = 'Bouquets & Arrangements';
  double _approxBudget = 2500;
  DateTime _deliveryDate = DateTime.now().add(const Duration(days: 1));
  String _selectedTimeSlot = 'Evening (4:00 PM – 7:00 PM)';
  
  final _descriptionController = TextEditingController();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _deliveryAddressController = TextEditingController();
  
  bool _isSubmitting = false;

  final List<String> _orderCategories = [
    'Bouquets & Arrangements',
    'Luxury Gift Hampers',
    'Floral Jewellery (Haldi/Mehendi)',
    'Event Stage / Car / Mandap Decor',
    'Custom Celebration Cake Combo',
    'Grand Puja Garland & Floral Offering',
  ];

  final List<double> _budgetPresets = [1000, 2000, 3500, 5000, 8000, 15000];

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
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    _deliveryAddressController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (image != null) {
        setState(() {
          _selectedImages.add(image);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not access image: $e')),
      );
    }
  }

  Future<void> _pickDeliveryDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
              onPrimary: Colors.white,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && picked != _deliveryDate) {
      setState(() {
        _deliveryDate = picked;
      });
    }
  }

  void _submitCustomOrder() async {
    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final description = _descriptionController.text.trim();
    final address = _deliveryAddressController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter your name.')),
      );
      return;
    }
    if (phone.isEmpty || phone.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a valid 10-digit mobile number.')),
      );
      return;
    }
    if (description.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe your desired flower or custom order details.')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    final formattedDate = DateFormat('dd MMM yyyy').format(_deliveryDate);
    final customOrderId = 'FS-CUST-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';

    try {
      // Submit custom order inquiry to backend API
      final customOrderData = {
        'id': customOrderId,
        'type': 'custom_order_inquiry',
        'category': _selectedCategory,
        'description': description,
        'approxBudget': _approxBudget,
        'budget': _approxBudget,
        'expectedDeliveryDate': formattedDate,
        'requiredDate': _deliveryDate.toIso8601String(),
        'deliveryTimeSlot': _selectedTimeSlot,
        'customerName': name,
        'customerPhone': phone,
        'customerEmail': '$phone@flowerstudio.in',
        'deliveryAddress': address,
        'imagesCount': _selectedImages.length,
        'status': 'inquiry_received',
        'createdAt': DateTime.now().toIso8601String(),
      };

      await ApiService.submitCustomOrder(customOrderData);

      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        Navigator.pop(context);

        // Show Success Confirmation Modal with WhatsApp CTA
        _showSuccessDialog(
          customOrderId,
          _selectedCategory,
          description,
          _approxBudget,
          formattedDate,
          _selectedTimeSlot,
          name,
          phone,
          address,
        );
      }
    } catch (err) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Submission notice: $err')),
        );
      }
    }
  }

  void _showSuccessDialog(
    String orderId,
    String category,
    String description,
    double budget,
    String deliveryDate,
    String timeSlot,
    String name,
    String phone,
    String address,
  ) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppTheme.secondaryColor.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_circle_rounded, color: AppTheme.secondaryColor, size: 28),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Custom Order Received!',
                style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Thank you, $name! Our master designer team is reviewing your custom requirements.',
                style: GoogleFonts.inter(fontSize: 13, color: AppTheme.textSecondary),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.lightPinkBackground,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppTheme.accentPink),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('🔖 Ref ID: $orderId', style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 12)),
                    const SizedBox(height: 4),
                    Text('🎨 Category: $category', style: GoogleFonts.inter(fontSize: 12)),
                    Text('💰 Approx Budget: ₹${budget.toStringAsFixed(0)}', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                    Text('📅 Expected Delivery: $deliveryDate ($timeSlot)', style: GoogleFonts.inter(fontSize: 12)),
                    if (_selectedImages.isNotEmpty)
                      Text('📸 Reference Photos: ${_selectedImages.length} attached', style: GoogleFonts.inter(fontSize: 12)),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'We will contact you via WhatsApp ($phone) within 15-30 minutes with tailored design samples and the final quotation.',
                style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textPrimary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Done', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              final msg = Uri.encodeComponent(
                'Hello Flower Studio! I just submitted a Custom Bespoke Order ($orderId):\n'
                '• Category: $category\n'
                '• Requirements: $description\n'
                '• Approx Budget: ₹${budget.toStringAsFixed(0)}\n'
                '• Delivery Date: $deliveryDate ($timeSlot)\n'
                '• Customer: $name ($phone)\n'
                '• Delivery Address: ${address.isNotEmpty ? address : 'Will specify on chat'}\n\n'
                'I would like to discuss design details and share photos directly!',
              );
              final whatsappUrl = Uri.parse('https://wa.me/919999999999?text=$msg');
              if (await canLaunchUrl(whatsappUrl)) {
                await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
              }
            },
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: Text('Chat on WhatsApp', style: GoogleFonts.inter(fontWeight: FontWeight.bold)),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF25D366),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.92,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(height: 12),

          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF6A11CB), Color(0xFF2575FC)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Custom & Bespoke Order',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                      ),
                      Text(
                        'Upload reference images & specify your dream design',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppTheme.textSecondary),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          const Divider(height: 20),

          // Form Body
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(20, 0, 20, bottomInset + 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Step 1: Upload Reference Photos
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 1',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Upload Reference Photos',
                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Have an Instagram or Pinterest reference? Upload it below:',
                    style: GoogleFonts.inter(fontSize: 12, color: AppTheme.textSecondary),
                  ),
                  const SizedBox(height: 12),

                  // Image Upload Gallery Row
                  SizedBox(
                    height: 100,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      children: [
                        // Add Button (Camera/Gallery)
                        GestureDetector(
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (ctx) => SafeArea(
                                child: Wrap(
                                  children: [
                                    ListTile(
                                      leading: const Icon(Icons.photo_library_rounded, color: AppTheme.primaryColor),
                                      title: Text('Choose from Gallery', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _pickImage(ImageSource.gallery);
                                      },
                                    ),
                                    ListTile(
                                      leading: const Icon(Icons.camera_alt_rounded, color: AppTheme.primaryColor),
                                      title: Text('Take a Photo', style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        _pickImage(ImageSource.camera);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: Container(
                            width: 100,
                            height: 100,
                            decoration: BoxDecoration(
                              color: AppTheme.lightPinkBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.accentPink, style: BorderStyle.solid, width: 1.5),
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.add_a_photo_rounded, color: AppTheme.primaryColor, size: 28),
                                const SizedBox(height: 6),
                                Text(
                                  'Add Photo',
                                  style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                                ),
                              ],
                            ),
                          ),
                        ),

                        // Thumbnails of picked images
                        ..._selectedImages.asMap().entries.map((entry) {
                          final idx = entry.key;
                          final img = entry.value;
                          return Container(
                            width: 100,
                            height: 100,
                            margin: const EdgeInsets.only(left: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppTheme.borderColor),
                            ),
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(16),
                                  child: kIsWeb
                                      ? Image.network(img.path, fit: BoxFit.cover, width: 100, height: 100)
                                      : Image.file(File(img.path), fit: BoxFit.cover, width: 100, height: 100),
                                ),
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: GestureDetector(
                                    onTap: () {
                                      setState(() {
                                        _selectedImages.removeAt(idx);
                                      });
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: Colors.black54,
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(Icons.close, color: Colors.white, size: 14),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Step 2: Select Type & Category
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 2',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Category & Requirements',
                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Category Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedCategory,
                    decoration: InputDecoration(
                      labelText: 'Order Type / Occasion',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    items: _orderCategories.map((c) {
                      return DropdownMenuItem(value: c, child: Text(c, style: GoogleFonts.inter(fontSize: 13)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedCategory = val);
                    },
                  ),

                  const SizedBox(height: 12),

                  // Description Text Field
                  TextField(
                    controller: _descriptionController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: 'Describe Your Custom Requirement *',
                      hintText: 'e.g., 50 Red Roses bouquet with baby breath and personalized wooden tag, gold wrapping paper...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Step 3: Budget & Delivery Date
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 3',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Budget & Schedule',
                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Approx Budget Slider & Chips
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Approx. Target Budget',
                        style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.textPrimary),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          '₹${_approxBudget.toStringAsFixed(0)}',
                          style: GoogleFonts.inter(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: AppTheme.primaryColor,
                      thumbColor: AppTheme.primaryColor,
                      overlayColor: AppTheme.primaryColor.withOpacity(0.15),
                    ),
                    child: Slider(
                      value: _approxBudget,
                      min: 500,
                      max: 20000,
                      divisions: 39,
                      onChanged: (val) => setState(() => _approxBudget = val),
                    ),
                  ),

                  // Quick Preset Chips
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: _budgetPresets.map((b) {
                      final isSelected = _approxBudget == b;
                      return ChoiceChip(
                        label: Text('₹${b.toInt()}', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold)),
                        selected: isSelected,
                        selectedColor: AppTheme.primaryColor,
                        labelStyle: TextStyle(color: isSelected ? Colors.white : AppTheme.textPrimary),
                        onSelected: (val) {
                          if (val) setState(() => _approxBudget = b);
                        },
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 14),

                  // Delivery Date Picker Tile
                  GestureDetector(
                    onTap: _pickDeliveryDate,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppTheme.borderColor),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded, color: AppTheme.primaryColor, size: 20),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Expected Delivery Date', style: GoogleFonts.inter(fontSize: 11, color: AppTheme.textSecondary)),
                                Text(
                                  DateFormat('EEEE, dd MMMM yyyy').format(_deliveryDate),
                                  style: GoogleFonts.inter(fontSize: 13.5, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                                ),
                              ],
                            ),
                          ),
                          Text('Select Date', style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: AppTheme.primaryColor)),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Delivery Slot Dropdown
                  DropdownButtonFormField<String>(
                    value: _selectedTimeSlot,
                    decoration: InputDecoration(
                      labelText: 'Preferred Time Slot',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    items: _deliveryTimeSlots.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s, style: GoogleFonts.inter(fontSize: 12.5)));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedTimeSlot = val);
                    },
                  ),

                  const SizedBox(height: 18),

                  // Step 4: Contact Details
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'STEP 4',
                          style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold, color: AppTheme.primaryColor),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Your Contact & Delivery City',
                        style: GoogleFonts.inter(fontSize: 15, fontWeight: FontWeight.bold, color: AppTheme.textPrimary),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: 'Your Name *',
                      prefixIcon: const Icon(Icons.person_outline_rounded, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'WhatsApp Mobile Number *',
                      hintText: '10-digit number to receive quote & photos',
                      prefixIcon: const Icon(Icons.phone_outlined, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _deliveryAddressController,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: 'Delivery Address / City / Venue',
                      hintText: 'e.g. Sector 18, Noida / Wedding Lawn / Home',
                      prefixIcon: const Icon(Icons.location_on_outlined, size: 20),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                  ),

                  const SizedBox(height: 22),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _isSubmitting ? null : _submitCustomOrder,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF6A11CB),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        elevation: 3,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(Icons.auto_awesome_rounded, size: 18),
                                const SizedBox(width: 8),
                                Text(
                                  'SUBMIT CUSTOM INQUIRY & GET QUOTE',
                                  style: GoogleFonts.inter(
                                    fontSize: 13,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ],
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
}
