import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/services/location_service.dart';
import 'package:flower_studio/core/services/pincode_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/widgets/app_cached_image.dart';
import 'package:flower_studio/features/checkout/presentation/screens/payment_screen.dart';

class SavedAddress {
  final String id;
  final String name;
  final String phone;
  final String alternatePhone;
  final String email;
  final String houseNo;
  final String roadName;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final String type; // 'Home', 'Work', 'Other'
  final double? latitude;
  final double? longitude;
  final bool isDefault;

  SavedAddress({
    required this.id,
    required this.name,
    required this.phone,
    this.alternatePhone = '',
    this.email = '',
    required this.houseNo,
    this.roadName = '',
    required this.city,
    this.district = '',
    required this.state,
    required this.pincode,
    this.type = 'Home',
    this.latitude,
    this.longitude,
    this.isDefault = false,
  });

  String get fullAddress {
    List<String> parts = [];
    if (houseNo.isNotEmpty) parts.add(houseNo);
    if (roadName.isNotEmpty) parts.add(roadName);
    if (city.isNotEmpty) parts.add(city);
    if (state.isNotEmpty) parts.add(state);
    if (pincode.isNotEmpty) parts.add(pincode);
    return parts.join(', ');
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phone': phone,
      'alternatePhone': alternatePhone,
      'email': email,
      'houseNo': houseNo,
      'roadName': roadName,
      'city': city,
      'district': district,
      'state': state,
      'pincode': pincode,
      'type': type,
      'latitude': latitude,
      'longitude': longitude,
      'isDefault': isDefault,
    };
  }

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    return SavedAddress(
      id: json['id'] as String? ?? 'ADDR_${DateTime.now().millisecondsSinceEpoch}',
      name: json['name'] as String? ?? '',
      phone: json['phone'] as String? ?? '',
      alternatePhone: json['alternatePhone'] as String? ?? '',
      email: json['email'] as String? ?? '',
      houseNo: json['houseNo'] as String? ?? '',
      roadName: json['roadName'] as String? ?? '',
      city: json['city'] as String? ?? '',
      district: json['district'] as String? ?? '',
      state: json['state'] as String? ?? '',
      pincode: json['pincode'] as String? ?? '',
      type: json['type'] as String? ?? 'Home',
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      isDefault: json['isDefault'] as bool? ?? false,
    );
  }
}

enum AddressFormMode { initial, autofilled, manual }

class CheckoutDetailsScreen extends StatefulWidget {
  const CheckoutDetailsScreen({super.key});

  @override
  State<CheckoutDetailsScreen> createState() => _CheckoutDetailsScreenState();
}

class _CheckoutDetailsScreenState extends State<CheckoutDetailsScreen> {
  final _formKey = GlobalKey<FormState>();

  AddressFormMode _formMode = AddressFormMode.initial;
  bool _isLoadingLocation = false;
  bool _isLoadingAddresses = true;
  bool _showAddNewForm = false;
  bool _isSavingAddress = false;

  List<SavedAddress> _savedAddresses = [];
  SavedAddress? _selectedAddress;
  String? _editingAddressId;
  String _selectedType = 'Home';

  double? _latitude;
  double? _longitude;

  // Eye Comforting Light Color Palette (Matching Cart Summary Screen)
  static const Color _screenBgColor = Color(0xFFF9F9F9); // Light off-white neutral
  static const Color _primaryPink = AppTheme.errorColor; // Color(0xFFD90429) Add-To-Cart pink
  static const Color _pinkLightBg = Color(0xFFFFF0F2);
  static const Color _softBorderColor = Color(0xFFEEEEEE);

  // Controllers
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _houseNoCtrl = TextEditingController();
  final _roadNameCtrl = TextEditingController();
  final _pincodeCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _stateCtrl = TextEditingController();

  bool _isAddressPincodeValid = false;
  String? _addressPincodeStatusMsg;

  bool get _isAfter8PmIst {
    final nowUtc = DateTime.now().toUtc();
    final nowIst = nowUtc.add(const Duration(hours: 5, minutes: 30));
    return nowIst.hour >= 20;
  }

  @override
  void initState() {
    super.initState();
    final nowUtc = DateTime.now().toUtc();
    final nowIst = nowUtc.add(const Duration(hours: 5, minutes: 30));
    if (nowIst.hour >= 20) {
      _checkoutDeliveryDate = DateTime.now().add(const Duration(days: 1));
    } else {
      _checkoutDeliveryDate = DateTime.now();
    }
    PincodeService.initialize();
    _pincodeCtrl.addListener(_onPincodeChanged);
    _loadSavedAddresses();
    _loadDeliveryCharges();
  }

  void _onPincodeChanged() {
    final pin = _pincodeCtrl.text.trim();
    if (pin.length == 6 && RegExp(r'^[0-9]+$').hasMatch(pin)) {
      final isServiceable = PincodeService.isDeliveryAvailableSync(pin);
      final locationInfo = PincodeService.getPincodeLocationInfoSync(pin);
      if (_isAddressPincodeValid != isServiceable || _addressPincodeStatusMsg == null) {
        setState(() {
          _isAddressPincodeValid = isServiceable;
          if (isServiceable) {
            _addressPincodeStatusMsg = locationInfo != null
                ? '✓ Delivery Available in $locationInfo'
                : '✓ Delivery Available to $pin (Tricity Region)';
          } else {
            _addressPincodeStatusMsg = 'Delivery NOT available to $pin (We deliver across Chandigarh, Mohali & Panchkula)';
          }
        });
      }
    } else {
      if (_addressPincodeStatusMsg != null || _isAddressPincodeValid) {
        setState(() {
          _isAddressPincodeValid = false;
          _addressPincodeStatusMsg = null;
        });
      }
    }
  }

  Future<void> _loadDeliveryCharges() async {
    try {
      final charges = await ApiService.fetchDeliveryCharges();
      if (mounted) {
        setState(() {
          _deliveryCharges = charges;
          _isLoadingCharges = false;
          // Refresh the cart with correct cost for the default (Standard = 0 from DB)
          final standardCharge = charges.firstWhere((c) => c.id == 'standard', orElse: () => DeliveryCharge.defaults.first);
          _checkoutDeliveryCost = standardCharge.charge;
        });
      }
    } catch (e) {
      debugPrint('[Checkout] Failed to load delivery charges: $e');
      if (mounted) setState(() => _isLoadingCharges = false);
    }
  }

  Future<void> _loadSavedAddresses() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final phone = prefs.getString('user_phone') ?? '';
      final name = prefs.getString('user_name') ?? '';

      // 1. Load local SharedPreferences addresses
      final rawLocalJson = prefs.getString('saved_user_addresses');
      List<SavedAddress> loaded = [];

      if (rawLocalJson != null && rawLocalJson.isNotEmpty) {
        try {
          final List<dynamic> decoded = json.decode(rawLocalJson);
          loaded = decoded.map((e) => SavedAddress.fromJson(e as Map<String, dynamic>)).toList();
        } catch (e) {
          debugPrint('Error parsing local addresses: $e');
        }
      }

      // 2. Load User Addresses via Backend API
      if (phone.isNotEmpty) {
        try {
          final profile = await ApiService.getUserProfile(phone);
          if (profile != null) {
            final rawAddresses = profile['addresses'] as List<dynamic>? ?? [];
            for (var item in rawAddresses) {
              if (item is Map<String, dynamic>) {
                final addr = SavedAddress.fromJson(item);
                if (!loaded.any((existing) => existing.id == addr.id || existing.fullAddress == addr.fullAddress)) {
                  loaded.add(addr);
                }
              }
            }
          }
        } catch (apiErr) {
          debugPrint('[Checkout] Error loading profile addresses: $apiErr');
        }
      }

      if (mounted) {
        setState(() {
          _savedAddresses = loaded;
          _isLoadingAddresses = false;

          if (phone.isNotEmpty) {
            _phoneCtrl.text = phone.replaceAll(RegExp(r'\D'), '').replaceFirst('91', '');
          }
          if (name.isNotEmpty && name != 'Flower Studio User' && name != 'Flower Customer') {
            _nameCtrl.text = name;
          }

          if (_savedAddresses.isNotEmpty) {
            _selectedAddress = _savedAddresses.first;
            _populateFormFromAddress(_selectedAddress!);
          } else {
            _showAddNewForm = false;
          }
        });
      }
    } catch (e) {
      debugPrint('Error in _loadSavedAddresses: $e');
      if (mounted) {
        setState(() {
          _isLoadingAddresses = false;
        });
      }
    }
  }

  void _populateFormFromAddress(SavedAddress address) {
    _nameCtrl.text = address.name;
    _phoneCtrl.text = address.phone.replaceAll(RegExp(r'\D'), '').replaceFirst('91', '');
    _houseNoCtrl.text = address.houseNo;
    _roadNameCtrl.text = address.roadName;
    _pincodeCtrl.text = address.pincode;
    _cityCtrl.text = address.city;
    _stateCtrl.text = address.state;
    _selectedType = address.type;
    _latitude = address.latitude;
    _longitude = address.longitude;
  }

  void _resetForm() {
    _houseNoCtrl.clear();
    _roadNameCtrl.clear();
    _pincodeCtrl.clear();
    _cityCtrl.clear();
    _stateCtrl.clear();
    _editingAddressId = null;
    _latitude = null;
    _longitude = null;
    _formMode = AddressFormMode.initial;
  }

  Future<void> _syncAddressesToStorage(List<SavedAddress> addresses) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = addresses.map((a) => a.toJson()).toList();
      await prefs.setString('saved_user_addresses', json.encode(jsonList));

      final user = FirebaseAuth.instance.currentUser;
      final phone = prefs.getString('user_phone') ?? '';

      // Sync to backend user profile
      if (phone.isNotEmpty || user != null) {
        await ApiService.updateUserProfile(
          phoneNumber: phone,
          userId: user?.uid,
          addresses: jsonList,
        );
      }
    } catch (e) {
      debugPrint('Error syncing addresses to storage: $e');
    }
  }

  Future<void> _deleteAddress(SavedAddress address) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Address',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.black87),
        ),
        content: Text(
          'Are you sure you want to delete this address from your profile?',
          style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: Colors.grey.shade700, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryPink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 0,
            ),
            child: Text('Delete', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _savedAddresses.removeWhere((a) => a.id == address.id);
        if (_selectedAddress?.id == address.id) {
          _selectedAddress = _savedAddresses.isNotEmpty ? _savedAddresses.first : null;
          if (_selectedAddress != null) {
            _populateFormFromAddress(_selectedAddress!);
          }
        }
      });

      await _syncAddressesToStorage(_savedAddresses);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Address deleted successfully'),
            duration: Duration(seconds: 2),
          ),
        );
      }
    }
  }

  void _editAddress(SavedAddress address) {
    setState(() {
      _editingAddressId = address.id;
      _populateFormFromAddress(address);
      _showAddNewForm = true;
      _formMode = AddressFormMode.manual;
    });
  }

  @override
  void dispose() {
    _pincodeCtrl.removeListener(_onPincodeChanged);
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _houseNoCtrl.dispose();
    _roadNameCtrl.dispose();
    _pincodeCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  void _fetchCurrentAddress() async {
    setState(() {
      _isLoadingLocation = true;
    });

    try {
      final locationData = await LocationService.fetchCurrentLocationAndAddress();

      if (mounted) {
        final bool isAllEmpty = locationData.houseNo.isEmpty &&
            locationData.roadName.isEmpty &&
            locationData.city.isEmpty &&
            locationData.state.isEmpty &&
            locationData.pincode.isEmpty;

        if (isAllEmpty) {
          throw Exception(
            'GPS position retrieved (${locationData.latitude.toStringAsFixed(4)}, ${locationData.longitude.toStringAsFixed(4)}), but street address components could not be resolved automatically. Please enter your address details manually.',
          );
        }

        setState(() {
          _isLoadingLocation = false;
          _formMode = AddressFormMode.autofilled;

          _latitude = locationData.latitude;
          _longitude = locationData.longitude;

          _houseNoCtrl.text = locationData.houseNo.isNotEmpty ? locationData.houseNo : '';
          _roadNameCtrl.text = locationData.roadName.isNotEmpty
              ? locationData.roadName
              : (locationData.houseNo.isNotEmpty ? locationData.houseNo : '');
          _pincodeCtrl.text = locationData.pincode;
          _cityCtrl.text = locationData.city;
          _stateCtrl.text = locationData.state;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📍 Location detected & address auto-filled successfully!'),
            backgroundColor: Color(0xFF2E7D32),
            duration: Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingLocation = false;
        });

        final errorMsg = e.toString().replaceAll('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: _primaryPink,
            duration: const Duration(seconds: 4),
            behavior: SnackBarBehavior.floating,
            action: SnackBarAction(
              label: 'Manual Entry',
              textColor: Colors.white,
              onPressed: () {
                setState(() {
                  _formMode = AddressFormMode.manual;
                });
              },
            ),
          ),
        );
      }
    }
  }

  bool get _isCurrentDeliveryEligible {
    if (!_showAddNewForm && _selectedAddress != null) {
      return PincodeService.isDeliveryAvailableSync(_selectedAddress!.pincode);
    }
    return _isAddressPincodeValid && _pincodeCtrl.text.trim().length == 6;
  }

  void _saveAddressAndContinue() async {
    if (_isSavingAddress) return;

    if (_showAddNewForm && _formMode == AddressFormMode.initial) {
      setState(() {
        _formMode = AddressFormMode.manual;
      });
      return;
    }

    if (!_isCurrentDeliveryEligible) {
      final String pin = (!_showAddNewForm && _selectedAddress != null)
          ? _selectedAddress!.pincode
          : _pincodeCtrl.text.trim();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            pin.isNotEmpty
                ? 'Delivery is currently not available to pincode $pin. We currently serve Chandigarh, Mohali & Panchkula only.'
                : 'Please enter a valid 6-digit delivery pincode in Chandigarh, Mohali or Panchkula.',
            style: GoogleFonts.inter(fontWeight: FontWeight.bold),
          ),
          backgroundColor: AppTheme.primaryColor,
          duration: const Duration(seconds: 4),
        ),
      );
      return;
    }

    // If using a saved address from list without adding/editing
    if (!_showAddNewForm && _selectedAddress != null) {
      setState(() {
        _isSavingAddress = true;
      });

      try {
        final cart = Provider.of<CartProvider>(context, listen: false);

        final recipientPhone = _selectedAddress!.phone;
        final formattedPhone = recipientPhone.startsWith('+91') ? recipientPhone : '+91 $recipientPhone';

        if (_selectedAddress!.latitude != null && _selectedAddress!.longitude != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('delivery_lat', _selectedAddress!.latitude!);
          await prefs.setDouble('delivery_lng', _selectedAddress!.longitude!);
        }

        cart.updateDeliveryDetails(
          name: _selectedAddress!.name,
          phone: formattedPhone,
          address: _selectedAddress!.fullAddress,
        );

        if (!mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(
              grandTotal: cart.grandTotal,
              itemsSubtotal: cart.itemsSubtotal,
              addonsSubtotal: 0.0,
              deliveryTotal: cart.deliveryTotal,
              recipientName: _selectedAddress!.name,
              recipientPhone: formattedPhone,
              deliveryAddress: _selectedAddress!.fullAddress,
              giftMessage: cart.selectedCardName != null
                  ? '${cart.selectedCardName}: "${cart.selectedCardMessage}"'
                  : cart.giftMessage,
              cartItems: cart.items,
            ),
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isSavingAddress = false;
          });
        }
      }
      return;
    }

    // Otherwise, validate the current address form
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isSavingAddress = true;
      });

      try {
        final cart = Provider.of<CartProvider>(context, listen: false);

        final String recipientName = _nameCtrl.text.trim();
        final String recipientPhone = _phoneCtrl.text.trim();

        final String houseNo = _houseNoCtrl.text.trim();
        final String roadName = _roadNameCtrl.text.trim();
        final String city = _cityCtrl.text.trim();
        final String state = _stateCtrl.text.trim();
        final String pincode = _pincodeCtrl.text.trim();

        final String newAddressId = _editingAddressId ?? 'ADDR_${DateTime.now().millisecondsSinceEpoch}';

        final SavedAddress newAddressObj = SavedAddress(
          id: newAddressId,
          name: recipientName,
          phone: recipientPhone.startsWith('+91') ? recipientPhone : '+91 $recipientPhone',
          houseNo: houseNo,
          roadName: roadName,
          city: city,
          district: city,
          state: state,
          pincode: pincode,
          type: _selectedType,
          latitude: _latitude,
          longitude: _longitude,
          isDefault: true,
        );

        // Append or Update in local list
        final int existingIdx = _savedAddresses.indexWhere((a) => a.id == newAddressId);
        if (existingIdx != -1) {
          _savedAddresses[existingIdx] = newAddressObj;
        } else {
          _savedAddresses.insert(0, newAddressObj);
        }

        _selectedAddress = newAddressObj;

        // Sync to SharedPreferences & Firestore Profile
        await _syncAddressesToStorage(_savedAddresses);

        final String formattedAddress = newAddressObj.fullAddress;

        if (_latitude != null && _longitude != null) {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setDouble('delivery_lat', _latitude!);
          await prefs.setDouble('delivery_lng', _longitude!);
        }

        cart.updateDeliveryDetails(
          name: recipientName,
          phone: recipientPhone.startsWith('+91') ? recipientPhone : '+91 $recipientPhone',
          address: formattedAddress,
        );

        if (!mounted) return;

        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentScreen(
              grandTotal: cart.grandTotal,
              itemsSubtotal: cart.itemsSubtotal,
              addonsSubtotal: 0.0,
              deliveryTotal: cart.deliveryTotal,
              recipientName: recipientName,
              recipientPhone: recipientPhone,
              deliveryAddress: formattedAddress,
              giftMessage: cart.selectedCardName != null
                  ? '${cart.selectedCardName}: "${cart.selectedCardMessage}"'
                  : cart.giftMessage,
              cartItems: cart.items,
            ),
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isSavingAddress = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _screenBgColor, // Light eye-comforting neutral off-white matching Cart Summary
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () {
            if (_showAddNewForm && _savedAddresses.isNotEmpty) {
              setState(() {
                _showAddNewForm = false;
              });
            } else {
              Navigator.pop(context);
            }
          },
        ),
        title: Text(
          _showAddNewForm
              ? (_editingAddressId != null ? 'Edit Delivery Details' : 'Add Delivery Details')
              : 'Delivery Details',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
      ),
      body: SafeArea(
        child: _isLoadingAddresses
            ? const Center(child: CircularProgressIndicator(color: _primaryPink))
            : Consumer<CartProvider>(
                builder: (context, cart, child) {
                  return Form(
                    key: _formKey,
                    child: Column(
                      children: [
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                // Dedicated Delivery Speed & Time Slot Card
                                _buildDeliverySpeedAndTimeSlotCard(cart),
                                const SizedBox(height: 16),

                                if (!_showAddNewForm) ...[
                                  if (_savedAddresses.isEmpty)
                                    _buildBeautifulEmptyState()
                                  else
                                    _buildSavedAddressesList(),
                                ] else ...[
                              // Address Entry Form: Recipient Details Card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _softBorderColor, width: 1),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'RECIPIENT DETAILS',
                                      style: GoogleFonts.inter(
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.black87,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 14),
                                    _buildUnderlineTextField(
                                      controller: _nameCtrl,
                                      label: 'Recipient Name',
                                      isRequired: true,
                                    ),
                                    const SizedBox(height: 16),
                                    _buildUnderlineTextField(
                                      controller: _phoneCtrl,
                                      label: 'Recipient Contact Number',
                                      hint: 'Enter 10-digit mobile number',
                                      keyboardType: TextInputType.phone,
                                      isRequired: true,
                                      inputFormatters: [
                                        FilteringTextInputFormatter.digitsOnly,
                                        LengthLimitingTextInputFormatter(10),
                                      ],
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'Recipient contact number is required';
                                        }
                                        final clean = val.replaceAll(RegExp(r'\D'), '');
                                        if (clean.length < 10) {
                                          return 'Please enter a valid 10-digit phone number';
                                        }
                                        return null;
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 14),

                              // Address Options / Fields Card
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: _softBorderColor, width: 1),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.02),
                                      blurRadius: 8,
                                      offset: const Offset(0, 2),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Address Type Selector (Home, Work, Other)
                                    Text(
                                      'SAVE ADDRESS AS',
                                      style: GoogleFonts.inter(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.grey.shade600,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Row(
                                      children: ['Home', 'Work', 'Other'].map((type) {
                                        final bool isSelected = _selectedType == type;
                                        return GestureDetector(
                                          onTap: () {
                                            if (_selectedType != type) {
                                              setState(() {
                                                _selectedType = type;
                                              });
                                            }
                                          },
                                          child: AnimatedContainer(
                                            duration: const Duration(milliseconds: 150),
                                            margin: const EdgeInsets.only(right: 10),
                                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: isSelected ? _primaryPink : Colors.white,
                                              borderRadius: BorderRadius.circular(8),
                                              border: Border.all(
                                                color: isSelected ? _primaryPink : Colors.grey.shade300,
                                                width: 1.2,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  type == 'Home'
                                                      ? Icons.home_outlined
                                                      : (type == 'Work'
                                                          ? Icons.work_outline
                                                          : Icons.location_on_outlined),
                                                  size: 15,
                                                  color: isSelected ? Colors.white : Colors.grey.shade700,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  type,
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.bold,
                                                    color: isSelected ? Colors.white : Colors.black87,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                    ),
                                    const SizedBox(height: 18),

                                    if (_formMode == AddressFormMode.initial) ...[
                                      // Primary Crimson Button
                                      SizedBox(
                                        width: double.infinity,
                                        height: 48,
                                        child: ElevatedButton.icon(
                                          onPressed: _isLoadingLocation ? null : _fetchCurrentAddress,
                                          icon: _isLoadingLocation
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child: CircularProgressIndicator(
                                                      strokeWidth: 2, color: Colors.white),
                                                )
                                              : const Icon(Icons.my_location, color: Colors.white, size: 18),
                                          label: Text(
                                            _isLoadingLocation
                                                ? 'Fetching Address...'
                                                : 'USE MY CURRENT LOCATION (GPS)',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: Colors.white,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          style: ElevatedButton.styleFrom(
                                            backgroundColor: _primaryPink,
                                            foregroundColor: Colors.white,
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            elevation: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),

                                      // Manual Entry Pink Outlined Button
                                      Center(
                                        child: OutlinedButton.icon(
                                          onPressed: () {
                                            setState(() {
                                              _formMode = AddressFormMode.manual;
                                            });
                                          },
                                          icon: const Icon(Icons.edit_outlined,
                                              color: _primaryPink, size: 18),
                                          label: Text(
                                            'Manually Enter Address',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 13,
                                              color: _primaryPink,
                                            ),
                                          ),
                                          style: OutlinedButton.styleFrom(
                                            backgroundColor: Colors.white,
                                            side: const BorderSide(color: _primaryPink, width: 1.2),
                                            shape: RoundedRectangleBorder(
                                              borderRadius: BorderRadius.circular(10),
                                            ),
                                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                          ),
                                        ),
                                      ),
                                    ] else if (_formMode == AddressFormMode.autofilled) ...[
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                        margin: const EdgeInsets.only(bottom: 16),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFE8F5E9),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: const Color(0xFFA5D6A7)),
                                        ),
                                        child: Row(
                                          children: [
                                            const Icon(Icons.check_circle, color: Color(0xFF2E7D32), size: 18),
                                            const SizedBox(width: 8),
                                            Expanded(
                                              child: Text(
                                                'Address auto-filled via GPS location',
                                                style: GoogleFonts.inter(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: const Color(0xFF1B5E20),
                                                ),
                                              ),
                                            ),
                                            InkWell(
                                              onTap: _fetchCurrentAddress,
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(horizontal: 4),
                                                child: Text(
                                                  'Re-detect',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: _primaryPink,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      _buildUnderlineTextField(
                                        controller: _houseNoCtrl,
                                        label: 'House no./ Building Name',
                                        showCheck: true,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildUnderlineTextField(
                                        controller: _roadNameCtrl,
                                        label: 'Road Name / Area / Colony',
                                        showCheck: true,
                                      ),
                                      const SizedBox(height: 16),
                                      _buildUnderlineTextField(
                                        controller: _pincodeCtrl,
                                        label: 'Pincode',
                                        showCheck: true,
                                        keyboardType: TextInputType.number,
                                      ),
                                      _buildPincodeAvailabilityIndicator(),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildUnderlineTextField(
                                              controller: _cityCtrl,
                                              label: 'City',
                                              showCheck: true,
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildUnderlineTextField(
                                              controller: _stateCtrl,
                                              label: 'State',
                                              showCheck: true,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ] else ...[
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          Text(
                                            'DELIVERY ADDRESS DETAILS',
                                            style: GoogleFonts.inter(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: Colors.black87,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          InkWell(
                                            onTap: _fetchCurrentAddress,
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                const Icon(Icons.my_location,
                                                    color: _primaryPink, size: 15),
                                                const SizedBox(width: 4),
                                                Text(
                                                  'Use GPS',
                                                  style: GoogleFonts.inter(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: _primaryPink,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 14),
                                      _buildUnderlineTextField(
                                        controller: _houseNoCtrl,
                                        label: 'House no./ Building Name',
                                      ),
                                      const SizedBox(height: 16),
                                      _buildUnderlineTextField(
                                        controller: _roadNameCtrl,
                                        label: 'Road Name / Area / Colony',
                                      ),
                                      const SizedBox(height: 16),
                                      _buildUnderlineTextField(
                                        controller: _pincodeCtrl,
                                        label: 'Pincode',
                                        keyboardType: TextInputType.number,
                                      ),
                                      _buildPincodeAvailabilityIndicator(),
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: _buildUnderlineTextField(
                                              controller: _cityCtrl,
                                              label: 'City',
                                            ),
                                          ),
                                          const SizedBox(width: 16),
                                          Expanded(
                                            child: _buildUnderlineTextField(
                                              controller: _stateCtrl,
                                              label: 'State',
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],

                            // Order Details & Greeting Card Review Card
                            _buildOrderDetailsSummaryCard(cart),
                            const SizedBox(height: 16),
                          ],
                        ),
                      ),
                    ),

                    // Sticky Bottom Clean Action Button Bar
                    Builder(
                      builder: (context) {
                        final bool isEligible = _isCurrentDeliveryEligible;
                        final bool showWarning = !isEligible &&
                            ((!_showAddNewForm && _selectedAddress != null) ||
                                _pincodeCtrl.text.trim().length == 6);

                        return Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black12,
                                blurRadius: 8,
                                offset: Offset(0, -2),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (showWarning) ...[
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                  margin: const EdgeInsets.only(bottom: 10),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEBEE),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(color: const Color(0xFFFFCDD2)),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Color(0xFFD32F2F), size: 16),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          'Delivery unavailable to this pincode. We serve Chandigarh, Mohali & Panchkula only.',
                                          style: GoogleFonts.inter(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFFC62828),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              SizedBox(
                                width: double.infinity,
                                height: 48,
                                child: ElevatedButton(
                                  onPressed: (isEligible && !_isSavingAddress) ? _saveAddressAndContinue : null,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: (isEligible && !_isSavingAddress) ? _primaryPink : Colors.grey.shade400,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    elevation: (isEligible && !_isSavingAddress) ? 0.5 : 0,
                                  ),
                                  child: _isSavingAddress
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2.2,
                                            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                          ),
                                        )
                                      : Text(
                                          !_showAddNewForm && _savedAddresses.isNotEmpty
                                              ? 'DELIVER TO THIS ADDRESS'
                                              : 'SAVE ADDRESS AND CONTINUE',
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                            color: Colors.white,
                                            letterSpacing: 0.5,
                                          ),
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
              );
            },
          ),
      ),
    );
  }

  DateTime _checkoutDeliveryDate = DateTime.now();
  String _checkoutDeliverySlotType = 'Standard Delivery';
  String? _checkoutSelectedSlot = 'Standard Delivery (9:00 AM - 7:00 PM)';
  double _checkoutDeliveryCost = 0.0;

  // Delivery charges fetched live from Firestore via backend API
  List<DeliveryCharge> _deliveryCharges = DeliveryCharge.defaults;
  bool _isLoadingCharges = true;

  Widget _buildOrderDetailsSummaryCard(CartProvider cart) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _softBorderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'ORDER DETAILS',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                  letterSpacing: 0.5,
                ),
              ),
              Text(
                '${cart.itemCount} ${cart.itemCount == 1 ? "item" : "items"}',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Cart Items & Add-ons List
          ...cart.items.expand((item) {
            final List<Widget> cards = [];

            // 1. Main Product Item Card
            cards.add(
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: AppCachedImage(
                        imageUrl: item.product.imageUrl,
                        width: 42,
                        height: 42,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product.title,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'Qty: ${item.quantity}  •  ₹${item.product.salePrice.toStringAsFixed(0)}',
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${(item.product.salePrice * item.quantity).toStringAsFixed(0)}',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );

            // 2. Add-on Items rendered as full main items cards
            for (final addOn in item.addOns) {
              cards.add(
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: AppCachedImage(
                          imageUrl: addOn.product.imageUrl,
                          width: 42,
                          height: 42,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              addOn.product.title,
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Qty: ${addOn.quantity}  •  ₹${addOn.product.salePrice.toStringAsFixed(0)}',
                              style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${(addOn.product.salePrice * addOn.quantity).toStringAsFixed(0)}',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }

            return cards;
          }),

          // If Greeting Card Added, show inside Order Details
          if (cart.selectedCardName != null) ...[
            const Divider(height: 16, color: Color(0xFFEEEEEE)),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFAF5FF),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFE9D8FD)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B52AB).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: (cart.selectedCardImage != null &&
                            cart.selectedCardImage != 'message_card' &&
                            cart.selectedCardImage!.startsWith('http'))
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: AppCachedImage(
                              imageUrl: cart.selectedCardImage!,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                            ),
                          )
                        : const Icon(Icons.card_giftcard, color: Color(0xFF7B52AB), size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Greeting Card: ${cart.selectedCardName}',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (cart.selectedCardMessage.isNotEmpty)
                          Text(
                            '"${cart.selectedCardMessage}"',
                            style: GoogleFonts.inter(
                              fontSize: 11,
                              fontStyle: FontStyle.italic,
                              color: Colors.grey.shade700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  Text(
                    cart.selectedCardPrice > 0
                        ? '₹${cart.selectedCardPrice.toStringAsFixed(0)}'
                        : 'FREE',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: cart.selectedCardPrice > 0
                          ? Colors.black87
                          : const Color(0xFF2E7D32),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDeliverySpeedAndTimeSlotCard(CartProvider cartProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _softBorderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined, color: _primaryPink, size: 20),
              const SizedBox(width: 8),
              Text(
                'Delivery Speed & Time Slot',
                style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.black87),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Date Selector Row (Today / Tomorrow / Select Date)
          Row(
            children: [
              Expanded(
                child: _buildCheckoutDateButton(
                  label: 'Today',
                  subLabel: _isAfter8PmIst ? 'Closed (8 PM)' : _formatShortDate(DateTime.now()),
                  isSelected: !_isAfter8PmIst && _isSameDay(_checkoutDeliveryDate, DateTime.now()),
                  isDisabled: _isAfter8PmIst,
                  onTap: _isAfter8PmIst
                      ? () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Same-day orders are closed after 8:00 PM IST. Earliest delivery is tomorrow.'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      : () {
                          setState(() {
                            _checkoutDeliveryDate = DateTime.now();
                            _applyDeliverySlotToCart(cartProvider);
                          });
                        },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCheckoutDateButton(
                  label: 'Tomorrow',
                  subLabel: _formatShortDate(DateTime.now().add(const Duration(days: 1))),
                  isSelected: _isSameDay(_checkoutDeliveryDate, DateTime.now().add(const Duration(days: 1))),
                  onTap: () {
                    setState(() {
                      _checkoutDeliveryDate = DateTime.now().add(const Duration(days: 1));
                      _applyDeliverySlotToCart(cartProvider);
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCheckoutDateButton(
                  label: 'Select Date',
                  subLabel: (!_isSameDay(_checkoutDeliveryDate, DateTime.now()) && !_isSameDay(_checkoutDeliveryDate, DateTime.now().add(const Duration(days: 1))))
                      ? _formatShortDate(_checkoutDeliveryDate)
                      : 'Calendar',
                  isSelected: (!_isSameDay(_checkoutDeliveryDate, DateTime.now()) && !_isSameDay(_checkoutDeliveryDate, DateTime.now().add(const Duration(days: 1)))),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _checkoutDeliveryDate,
                      firstDate: _isAfter8PmIst ? DateTime.now().add(const Duration(days: 1)) : DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 30)),
                    );
                    if (picked != null) {
                      setState(() {
                        _checkoutDeliveryDate = picked;
                        _applyDeliverySlotToCart(cartProvider);
                      });
                    }
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // 3 Delivery Speed Buttons — dynamically built from Firestore data
          _isLoadingCharges
              ? const Center(child: SizedBox(height: 48, child: Center(child: CircularProgressIndicator(strokeWidth: 2, color: _primaryPink))))
              : Row(
                  children: _deliveryCharges.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final charge = entry.value;
                    final slotTypeLabel = _getLabelForChargeId(charge.id);
                    final isSelected = _checkoutDeliverySlotType == slotTypeLabel;
                    return [
                      if (idx > 0) const SizedBox(width: 8),
                      Expanded(
                        child: _buildCheckoutDeliveryTypeButton(
                          title: charge.label,
                          price: charge.priceLabel,
                          isSelected: isSelected,
                          onTap: () {
                            setState(() {
                              _checkoutDeliverySlotType = slotTypeLabel;
                              _checkoutDeliveryCost = charge.charge;
                              if (charge.id == 'standard') {
                                _checkoutSelectedSlot = '${charge.label} Delivery (9:00 AM - 7:00 PM)';
                              } else if (charge.id == 'midnight') {
                                _checkoutSelectedSlot = 'Midnight Delivery (11:00 PM - 11:59 PM)';
                              } else {
                                _checkoutSelectedSlot = null; // Opens time slot dropdown
                              }
                              _applyDeliverySlotToCart(cartProvider);
                            });
                          },
                        ),
                      ),
                    ];
                  }).expand((e) => e).toList(),
                ),

          // Dynamic Dropdown for Fixed Time Delivery
          if (_checkoutDeliverySlotType == 'Fixed Time Delivery') ...[
            const SizedBox(height: 14),
            Builder(
              builder: (context) {
                final currentSlots = _getCheckoutSlotsForSelectedType();
                final validValue = currentSlots.contains(_checkoutSelectedSlot) ? _checkoutSelectedSlot : null;
                return Container(
                  width: double.infinity,
                  height: 46,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF0F2),
                    border: Border.all(color: _primaryPink, width: 1.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      hint: Text(
                        'Select 2-Hour Time Slot',
                        style: GoogleFonts.inter(color: _primaryPink, fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      value: validValue,
                      icon: const Icon(Icons.arrow_drop_down, color: _primaryPink),
                      onChanged: (String? newValue) {
                        setState(() {
                          _checkoutSelectedSlot = newValue;
                          _applyDeliverySlotToCart(cartProvider);
                        });
                      },
                      items: currentSlots.map<DropdownMenuItem<String>>((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(
                            value,
                            style: GoogleFonts.inter(fontSize: 13, color: Colors.black87, fontWeight: FontWeight.w500),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                );
              },
            ),
          ],

          // Beautiful Green Ribbon Message for Earliest Delivery (Only shown after 8 PM when Today option is disabled)
          if (_isAfter8PmIst) ...[
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFE8F5E9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFA5D6A7), width: 1),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(5),
                    decoration: const BoxDecoration(
                      color: Color(0xFF2E7D32),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bolt_rounded, color: Colors.white, size: 14),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Earliest delivery tomorrow by 8 AM',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1B5E20),
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'Handcrafted fresh & delivered on-time across Tricity',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFFC8E6C9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      'FASTEST',
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF1B5E20),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<String> _getCheckoutSlotsForSelectedType() {
    if (_checkoutDeliverySlotType == 'Fixed Time Delivery') {
      return [
        'Fixed Time (10:00 AM - 12:00 PM)',
        'Fixed Time (12:00 PM - 02:00 PM)',
        'Fixed Time (02:00 PM - 04:00 PM)',
        'Fixed Time (04:00 PM - 06:00 PM)',
        'Fixed Time (06:00 PM - 08:00 PM)',
        'Fixed Time (08:00 PM - 10:00 PM)',
      ];
    } else if (_checkoutDeliverySlotType == 'Midnight Delivery') {
      return [
        'Midnight Delivery (11:00 PM - 11:59 PM)',
      ];
    } else {
      return [
        'Standard Delivery (9:00 AM - 7:00 PM)',
      ];
    }
  }

  void _applyDeliverySlotToCart(CartProvider cartProvider) {
    final slotString = _checkoutSelectedSlot ??
        '$_checkoutDeliverySlotType (${_checkoutDeliverySlotType == 'Standard Delivery' ? "9:00 AM - 7:00 PM" : "11:00 PM - 11:59 PM"})';
    for (int i = 0; i < cartProvider.items.length; i++) {
      cartProvider.updateDeliverySlot(
        index: i,
        date: _checkoutDeliveryDate,
        slot: slotString,
        price: _checkoutDeliveryCost,
      );
    }
  }

  /// Maps a delivery charge ID from the database to the slot type label used in the UI.
  String _getLabelForChargeId(String id) {
    switch (id) {
      case 'standard':   return 'Standard Delivery';
      case 'fixed_time': return 'Fixed Time Delivery';
      case 'midnight':   return 'Midnight Delivery';
      default:           return '${id.replaceAll('_', ' ').toUpperCase()} Delivery';
    }
  }

  Widget _buildCheckoutDateButton({
    required String label,
    required String subLabel,
    required bool isSelected,
    bool isDisabled = false,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: isDisabled
              ? Colors.grey.shade100
              : (isSelected ? const Color(0xFFFFF0F2) : Colors.white),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDisabled
                ? Colors.grey.shade300
                : (isSelected ? _primaryPink : Colors.grey.shade300),
            width: isSelected && !isDisabled ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isDisabled
                    ? Colors.grey.shade400
                    : (isSelected ? _primaryPink : Colors.black87),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subLabel,
              style: GoogleFonts.inter(
                fontSize: 10,
                color: isDisabled
                    ? Colors.grey.shade400
                    : (isSelected ? _primaryPink : Colors.grey.shade600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckoutDeliveryTypeButton({
    required String title,
    required String price,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFFFF0F2) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? _primaryPink : Colors.grey.shade300,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected ? _primaryPink : Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: GoogleFonts.inter(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: isSelected ? _primaryPink : Colors.green.shade700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  String _formatShortDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }

  /// Beautiful Empty State UI when no addresses are saved
  Widget _buildBeautifulEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _softBorderColor, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: _pinkLightBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_off_outlined,
              size: 38,
              color: _primaryPink,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'No Delivery Address Saved Yet',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Please add your delivery address details or use your device GPS location to continue checkout.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.grey.shade600,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: () {
                setState(() {
                  _resetForm();
                  _showAddNewForm = true;
                  _formMode = AddressFormMode.initial;
                });
              },
              icon: const Icon(Icons.add_location_alt_outlined, color: Colors.white, size: 18),
              label: Text(
                'ADD NEW DELIVERY ADDRESS',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryPink,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Saved Addresses List UI with Edit, Delete & Select actions
  Widget _buildSavedAddressesList() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'SAVED ADDRESSES (${_savedAddresses.length})',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
                letterSpacing: 0.5,
              ),
            ),
            OutlinedButton.icon(
              onPressed: () {
                setState(() {
                  _resetForm();
                  _showAddNewForm = true;
                  _formMode = AddressFormMode.initial;
                });
              },
              icon: const Icon(Icons.add, size: 16, color: _primaryPink),
              label: Text(
                'ADD NEW',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: _primaryPink,
                ),
              ),
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: _primaryPink, width: 1.2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _savedAddresses.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final address = _savedAddresses[index];
            final bool isSelected = _selectedAddress?.id == address.id;

            return GestureDetector(
              onTap: () {
                setState(() {
                  _selectedAddress = address;
                  _populateFormFromAddress(address);
                });
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isSelected ? _primaryPink : _softBorderColor,
                    width: isSelected ? 1.5 : 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Radio<String>(
                          value: address.id,
                          groupValue: _selectedAddress?.id,
                          activeColor: _primaryPink,
                          onChanged: (val) {
                            setState(() {
                              _selectedAddress = address;
                              _populateFormFromAddress(address);
                            });
                          },
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: _pinkLightBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            address.type.toUpperCase(),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: _primaryPink,
                            ),
                          ),
                        ),
                        const Spacer(),
                        // Edit Icon Button
                        IconButton(
                          icon: const Icon(Icons.edit_outlined, color: _primaryPink, size: 20),
                          tooltip: 'Edit Address',
                          onPressed: () => _editAddress(address),
                        ),
                        // Delete Icon Button
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                          tooltip: 'Delete Address',
                          onPressed: () => _deleteAddress(address),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.only(left: 44.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            address.name,
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            address.fullAddress,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              color: Colors.grey.shade700,
                              height: 1.3,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Contact: ${address.phone}',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          Builder(
                            builder: (context) {
                              final bool isAddrServiceable = PincodeService.isDeliveryAvailableSync(address.pincode);
                              if (isAddrServiceable) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFFEBEE),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(color: const Color(0xFFFFCDD2)),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.warning_amber_rounded, color: Color(0xFFD32F2F), size: 14),
                                      const SizedBox(width: 4),
                                      Flexible(
                                        child: Text(
                                          'Delivery unavailable to ${address.pincode} (Tricity only)',
                                          style: GoogleFonts.inter(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            color: const Color(0xFFC62828),
                                          ),
                                        ),
                                      ),
                                    ],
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
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildPincodeAvailabilityIndicator() {
    if (_addressPincodeStatusMsg == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 6, bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            _isAddressPincodeValid ? Icons.check_circle : Icons.cancel,
            size: 14,
            color: _isAddressPincodeValid ? const Color(0xFF2E7D32) : Colors.red.shade700,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              _addressPincodeStatusMsg!,
              style: GoogleFonts.inter(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: _isAddressPincodeValid ? const Color(0xFF2E7D32) : Colors.red.shade700,
                height: 1.3,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnderlineTextField({
    required TextEditingController controller,
    required String label,
    String? hint,
    bool isRequired = true,
    bool showCheck = false,
    bool isDropdown = false,
    Widget? suffixIcon,
    TextInputType keyboardType = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    final List<TextInputFormatter> formatters = inputFormatters ??
        (keyboardType == TextInputType.phone || keyboardType == TextInputType.number
            ? [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)]
            : []);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label.isNotEmpty) ...[
          Text(
            '$label${isRequired ? " *" : ""}',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: showCheck ? _primaryPink : Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 2),
        ],
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          inputFormatters: formatters,
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade400),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 8),
            enabledBorder: UnderlineInputBorder(
              borderSide: BorderSide(
                color: showCheck ? _primaryPink : const Color(0xFFDCDCDC),
                width: showCheck ? 1.5 : 1.0,
              ),
            ),
            focusedBorder: const UnderlineInputBorder(
              borderSide: BorderSide(color: _primaryPink, width: 1.5),
            ),
            suffixIconConstraints: const BoxConstraints(maxHeight: 24, minWidth: 24),
            suffixIcon: showCheck
                ? const Icon(Icons.check, color: _primaryPink, size: 18)
                : (isDropdown
                    ? const Icon(Icons.keyboard_arrow_down, color: Colors.grey, size: 20)
                    : suffixIcon),
          ),
          validator: validator ??
              (value) {
                if (isRequired && (value == null || value.trim().isEmpty)) {
                  return label.isNotEmpty ? '$label is required' : 'This field is required';
                }
                return null;
              },
        ),
      ],
    );
  }
}
