import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/models/saved_address.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/services/location_service.dart';
import 'package:flower_studio/core/services/pincode_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class SavedAddressesScreen extends StatefulWidget {
  const SavedAddressesScreen({super.key});

  @override
  State<SavedAddressesScreen> createState() => _SavedAddressesScreenState();
}

class _SavedAddressesScreenState extends State<SavedAddressesScreen> {
  static const Color _primaryPink = Color(0xFFC2185B);
  static const Color _pinkLightBg = Color(0xFFFFF0F2);
  static const Color _softBorderColor = Color(0xFFEEEEEE);

  bool _isLoading = true;
  List<SavedAddress> _addresses = [];
  String _userPhone = '';
  String _userName = '';

  @override
  void initState() {
    super.initState();
    _fetchSavedAddresses();
  }

  Future<void> _fetchSavedAddresses() async {
    setState(() => _isLoading = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      _userPhone = prefs.getString('user_phone') ?? '';
      _userName = prefs.getString('user_name') ?? '';

      final List<SavedAddress> loaded = [];

      // 1. Read from SharedPreferences
      final rawLocalJson = prefs.getString('saved_user_addresses');
      if (rawLocalJson != null && rawLocalJson.isNotEmpty) {
        try {
          final List<dynamic> decoded = json.decode(rawLocalJson);
          for (var item in decoded) {
            if (item is Map<String, dynamic>) {
              loaded.add(SavedAddress.fromJson(item));
            }
          }
        } catch (e) {
          debugPrint('Error parsing local addresses: $e');
        }
      }

      // 2. Fetch live addresses from backend API
      final identifier = _userPhone.isNotEmpty ? _userPhone : (FirebaseAuth.instance.currentUser?.uid ?? '');
      if (identifier.isNotEmpty) {
        try {
          final profile = await ApiService.getUserProfile(identifier);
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
          debugPrint('[SavedAddressesScreen] Error fetching profile addresses: $apiErr');
        }
      }

      // If no address is marked as default and list is not empty, mark the first as default
      if (loaded.isNotEmpty && !loaded.any((a) => a.isDefault)) {
        loaded[0] = loaded[0].copyWith(isDefault: true);
      }

      if (mounted) {
        setState(() {
          _addresses = loaded;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('[SavedAddressesScreen] Exception loading addresses: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _syncAddressesToStorage(List<SavedAddress> addresses) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final jsonList = addresses.map((a) => a.toJson()).toList();
      await prefs.setString('saved_user_addresses', json.encode(jsonList));

      // Update primary user_address in SharedPreferences
      final defaultAddr = addresses.firstWhere(
        (a) => a.isDefault,
        orElse: () => addresses.isNotEmpty ? addresses.first : SavedAddress(
          id: '',
          name: '',
          phone: '',
          houseNo: '',
          city: '',
          state: '',
          pincode: '',
        ),
      );
      if (defaultAddr.id.isNotEmpty) {
        await prefs.setString('user_address', defaultAddr.fullAddress);
      }

      final user = FirebaseAuth.instance.currentUser;
      final phone = prefs.getString('user_phone') ?? _userPhone;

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

  Future<void> _setDefaultAddress(SavedAddress address) async {
    setState(() {
      _addresses = _addresses.map((a) => a.copyWith(isDefault: a.id == address.id)).toList();
    });
    await _syncAddressesToStorage(_addresses);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Set "${address.name}" as your default delivery address'),
        backgroundColor: const Color(0xFF2E7D32),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _deleteAddress(SavedAddress address) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Delete Address',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: Text(
          'Are you sure you want to remove this address from your profile?',
          style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade700),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: Colors.grey.shade600, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryPink,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Delete', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() {
        _addresses.removeWhere((a) => a.id == address.id);
        if (_addresses.isNotEmpty && !padDefaultExists(_addresses)) {
          _addresses[0] = _addresses[0].copyWith(isDefault: true);
        }
      });
      await _syncAddressesToStorage(_addresses);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Address deleted successfully'),
          backgroundColor: Colors.black87,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  bool padDefaultExists(List<SavedAddress> list) => list.any((a) => a.isDefault);

  void _openAddressForm([SavedAddress? editingAddress]) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddressFormSheet(
        editingAddress: editingAddress,
        defaultName: _userName,
        defaultPhone: _userPhone,
        onSave: (SavedAddress newAddr) async {
          setState(() {
            if (editingAddress != null) {
              final idx = _addresses.indexWhere((a) => a.id == editingAddress.id);
              if (idx != -1) {
                if (newAddr.isDefault) {
                  _addresses = _addresses.map((a) => a.copyWith(isDefault: false)).toList();
                }
                _addresses[idx] = newAddr;
              }
            } else {
              if (newAddr.isDefault || _addresses.isEmpty) {
                _addresses = _addresses.map((a) => a.copyWith(isDefault: false)).toList();
              }
              _addresses.insert(0, newAddr);
            }
          });
          await _syncAddressesToStorage(_addresses);
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(editingAddress != null ? 'Address updated successfully' : 'New address added successfully'),
              backgroundColor: const Color(0xFF2E7D32),
              duration: const Duration(seconds: 2),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
          'Saved Addresses',
          style: GoogleFonts.inter(
            fontWeight: FontWeight.bold,
            color: Colors.black87,
            fontSize: 16,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded, color: _primaryPink, size: 26),
            tooltip: 'Add New Address',
            onPressed: () => _openAddressForm(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _primaryPink))
          : RefreshIndicator(
              onRefresh: _fetchSavedAddresses,
              color: _primaryPink,
              child: _addresses.isEmpty ? _buildEmptyState() : _buildAddressesList(),
            ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(color: Colors.black12, blurRadius: 4, offset: Offset(0, -2)),
          ],
        ),
        child: SafeArea(
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: () => _openAddressForm(),
              icon: const Icon(Icons.add_location_alt_outlined, color: Colors.white, size: 20),
              label: Text(
                'ADD NEW ADDRESS',
                style: GoogleFonts.inter(
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  fontSize: 13.5,
                  letterSpacing: 0.5,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryPink,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 60),
        Center(
          child: Container(
            width: 88,
            height: 88,
            decoration: const BoxDecoration(
              color: _pinkLightBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.location_off_outlined,
              size: 44,
              color: _primaryPink,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'No Addresses Saved Yet',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Save your home, work, and gift delivery addresses for quick and effortless checkout whenever you send fresh flowers!',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.grey.shade600,
            height: 1.5,
          ),
        ),
      ],
    );
  }

  Widget _buildAddressesList() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: _addresses.length,
      itemBuilder: (context, index) {
        final address = _addresses[index];
        final bool isDefault = address.isDefault;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDefault ? _primaryPink : _softBorderColor,
              width: isDefault ? 1.5 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Badges Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: _pinkLightBg,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                address.type == 'Home'
                                    ? Icons.home_outlined
                                    : (address.type == 'Work' ? Icons.work_outline : Icons.location_on_outlined),
                                size: 13,
                                color: _primaryPink,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                address.type.toUpperCase(),
                                style: GoogleFonts.inter(
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryPink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (isDefault) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE8F5E9),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'DEFAULT',
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF2E7D32),
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      onSelected: (val) {
                        if (val == 'edit') {
                          _openAddressForm(address);
                        } else if (val == 'delete') {
                          _deleteAddress(address);
                        } else if (val == 'default') {
                          _setDefaultAddress(address);
                        }
                      },
                      itemBuilder: (ctx) => [
                        if (!isDefault)
                          const PopupMenuItem(
                            value: 'default',
                            child: Row(
                              children: [
                                Icon(Icons.check_circle_outline, size: 18, color: Color(0xFF2E7D32)),
                                SizedBox(width: 8),
                                Text('Set as Default'),
                              ],
                            ),
                          ),
                        const PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18, color: Colors.black87),
                              SizedBox(width: 8),
                              Text('Edit Address'),
                            ],
                          ),
                        ),
                        const PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(Icons.delete_outline, size: 18, color: AppTheme.errorColor),
                              SizedBox(width: 8),
                              Text('Delete', style: TextStyle(color: AppTheme.errorColor)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Name and Phone
                Text(
                  address.name,
                  style: GoogleFonts.inter(
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  address.phone,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey.shade700,
                  ),
                ),
                const SizedBox(height: 8),

                // Full Address
                Text(
                  address.fullAddress,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: Colors.grey.shade800,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 12),
                const Divider(height: 1, color: Color(0xFFF0F0F0)),
                const SizedBox(height: 8),

                // Actions Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!isDefault)
                      TextButton.icon(
                        onPressed: () => _setDefaultAddress(address),
                        icon: const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF2E7D32)),
                        label: Text(
                          'Make Default',
                          style: GoogleFonts.inter(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF2E7D32),
                          ),
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => _openAddressForm(address),
                      icon: const Icon(Icons.edit_outlined, size: 16, color: _primaryPink),
                      label: Text(
                        'Edit',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _primaryPink,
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
}

class _AddressFormSheet extends StatefulWidget {
  final SavedAddress? editingAddress;
  final String defaultName;
  final String defaultPhone;
  final Function(SavedAddress) onSave;

  const _AddressFormSheet({
    this.editingAddress,
    required this.defaultName,
    required this.defaultPhone,
    required this.onSave,
  });

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  static const Color _primaryPink = Color(0xFFC2185B);
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _houseNoCtrl;
  late TextEditingController _roadNameCtrl;
  late TextEditingController _pincodeCtrl;
  late TextEditingController _cityCtrl;
  late TextEditingController _stateCtrl;

  String _selectedType = 'Home';
  bool _isDefault = false;
  bool _isLoadingGps = false;
  double? _latitude;
  double? _longitude;

  @override
  void initState() {
    super.initState();
    final edit = widget.editingAddress;
    _nameCtrl = TextEditingController(text: edit?.name ?? (widget.defaultName.isNotEmpty && widget.defaultName != 'Flower Customer' ? widget.defaultName : ''));
    _phoneCtrl = TextEditingController(text: edit?.phone.replaceAll(RegExp(r'\D'), '').replaceFirst('91', '') ?? (widget.defaultPhone.replaceAll(RegExp(r'\D'), '').replaceFirst('91', '')));
    _houseNoCtrl = TextEditingController(text: edit?.houseNo ?? '');
    _roadNameCtrl = TextEditingController(text: edit?.roadName ?? '');
    _pincodeCtrl = TextEditingController(text: edit?.pincode ?? '');
    _cityCtrl = TextEditingController(text: edit?.city ?? '');
    _stateCtrl = TextEditingController(text: edit?.state ?? '');
    _selectedType = edit?.type ?? 'Home';
    _isDefault = edit?.isDefault ?? false;
    _latitude = edit?.latitude;
    _longitude = edit?.longitude;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _houseNoCtrl.dispose();
    _roadNameCtrl.dispose();
    _pincodeCtrl.dispose();
    _cityCtrl.dispose();
    _stateCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchGpsLocation() async {
    setState(() => _isLoadingGps = true);
    try {
      final loc = await LocationService.fetchCurrentLocationAndAddress();
      if (mounted) {
        setState(() {
          _latitude = loc.latitude;
          _longitude = loc.longitude;
          if (loc.houseNo.isNotEmpty) _houseNoCtrl.text = loc.houseNo;
          if (loc.roadName.isNotEmpty) _roadNameCtrl.text = loc.roadName;
          _pincodeCtrl.text = loc.pincode;
          _cityCtrl.text = loc.city;
          _stateCtrl.text = loc.state;
          _isLoadingGps = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingGps = false);
    }
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final String pin = _pincodeCtrl.text.trim();
    if (!PincodeService.isDeliveryAvailableSync(pin)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Delivery not available to pincode $pin. We currently serve Chandigarh, Mohali & Panchkula only.'),
          backgroundColor: _primaryPink,
        ),
      );
      return;
    }

    final newAddr = SavedAddress(
      id: widget.editingAddress?.id ?? 'ADDR_${DateTime.now().millisecondsSinceEpoch}',
      name: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim().startsWith('+91') ? _phoneCtrl.text.trim() : '+91 ${_phoneCtrl.text.trim()}',
      houseNo: _houseNoCtrl.text.trim(),
      roadName: _roadNameCtrl.text.trim(),
      city: _cityCtrl.text.trim(),
      district: _cityCtrl.text.trim(),
      state: _stateCtrl.text.trim(),
      pincode: pin,
      type: _selectedType,
      latitude: _latitude,
      longitude: _longitude,
      isDefault: _isDefault,
    );

    widget.onSave(newAddr);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(24),
          topRight: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag bar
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  widget.editingAddress != null ? 'Edit Delivery Address' : 'Add New Delivery Address',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                  splashRadius: 20,
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFEEEEEE)),

          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  // GPS Button
                  SizedBox(
                    width: double.infinity,
                    height: 44,
                    child: OutlinedButton.icon(
                      onPressed: _isLoadingGps ? null : _fetchGpsLocation,
                      icon: _isLoadingGps
                          ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: _primaryPink))
                          : const Icon(Icons.my_location, color: _primaryPink, size: 18),
                      label: Text(
                        _isLoadingGps ? 'Detecting Location...' : 'USE CURRENT GPS LOCATION',
                        style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold, color: _primaryPink),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: _primaryPink, width: 1.2),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Name Field
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Full Name *',
                      labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Please enter recipient name' : null,
                  ),
                  const SizedBox(height: 14),

                  // Phone Field
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(10),
                    ],
                    decoration: InputDecoration(
                      labelText: '10-Digit Mobile Number *',
                      prefixText: '+91  ',
                      labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().length != 10 ? 'Enter valid 10-digit mobile number' : null,
                  ),
                  const SizedBox(height: 14),

                  // House No
                  TextFormField(
                    controller: _houseNoCtrl,
                    decoration: InputDecoration(
                      labelText: 'House / Flat / Building Name *',
                      labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Please enter building / house number' : null,
                  ),
                  const SizedBox(height: 14),

                  // Road Name
                  TextFormField(
                    controller: _roadNameCtrl,
                    decoration: InputDecoration(
                      labelText: 'Road / Street / Sector / Area *',
                      labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().isEmpty ? 'Please enter area or road name' : null,
                  ),
                  const SizedBox(height: 14),

                  // Pincode
                  TextFormField(
                    controller: _pincodeCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: InputDecoration(
                      labelText: 'Pincode *',
                      helperText: 'Tricity: Chandigarh, Mohali, Panchkula',
                      labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    ),
                    validator: (v) => v == null || v.trim().length != 6 ? 'Enter 6-digit pincode' : null,
                  ),
                  const SizedBox(height: 14),

                  // City & State Row
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _cityCtrl,
                          decoration: InputDecoration(
                            labelText: 'City *',
                            labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextFormField(
                          controller: _stateCtrl,
                          decoration: InputDecoration(
                            labelText: 'State *',
                            labelStyle: GoogleFonts.inter(color: Colors.grey.shade600, fontSize: 13),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          ),
                          validator: (v) => v == null || v.trim().isEmpty ? 'Required' : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Address Type Selector
                  Text(
                    'SAVE ADDRESS AS',
                    style: GoogleFonts.inter(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade600,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: ['Home', 'Work', 'Other'].map((type) {
                      final isSelected = _selectedType == type;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedType = type),
                        child: Container(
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
                          child: Text(
                            type,
                            style: GoogleFonts.inter(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),

                  // Make default checkbox
                  CheckboxListTile(
                    value: _isDefault,
                    onChanged: (val) => setState(() => _isDefault = val ?? false),
                    title: Text(
                      'Make this my default delivery address',
                      style: GoogleFonts.inter(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.black87),
                    ),
                    activeColor: _primaryPink,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                  const SizedBox(height: 14),

                  // Submit Button
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _primaryPink,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        elevation: 0.5,
                      ),
                      child: Text(
                        widget.editingAddress != null ? 'SAVE CHANGES' : 'SAVE ADDRESS',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                          fontSize: 14,
                          letterSpacing: 0.5,
                        ),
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
