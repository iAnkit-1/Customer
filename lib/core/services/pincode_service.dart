import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service managing delivery serviceable pincodes for Chandigarh, Mohali & Panchkula (Tricity)
class PincodeService {
  static final Set<String> _cachedPincodes = {};
  static bool _isInitialized = false;

  /// Global reactive notifier for the user's selected delivery pincode
  static final ValueNotifier<String?> savedPincodeNotifier = ValueNotifier<String?>(null);

  /// Synchronous getter for currently selected delivery pincode
  static String? get savedPincode => savedPincodeNotifier.value;

  /// Saves the user's selected pincode to local storage (SharedPreferences) and updates reactive notifier
  static Future<void> saveUserPincode(String? rawPincode) async {
    final pin = rawPincode?.trim().replaceAll(RegExp(r'\D'), '') ?? '';
    savedPincodeNotifier.value = pin.isNotEmpty ? pin : null;

    try {
      final prefs = await SharedPreferences.getInstance();
      if (pin.isNotEmpty) {
        await prefs.setString('user_delivery_pincode', pin);
      } else {
        await prefs.remove('user_delivery_pincode');
      }
    } catch (e) {
      debugPrint('[PincodeService] Error saving delivery pincode: $e');
    }
  }

  /// Loads saved pincode from local storage on app start
  static Future<String?> loadUserPincode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final pin = prefs.getString('user_delivery_pincode');
      if (pin != null && pin.trim().isNotEmpty) {
        savedPincodeNotifier.value = pin.trim();
        return pin.trim();
      }
    } catch (e) {
      debugPrint('[PincodeService] Error loading delivery pincode: $e');
    }
    return null;
  }

  /// Built-in fallback database of all serviceable pincodes across Chandigarh, Mohali, and Panchkula
  static final Map<String, String> _defaultTricityPincodes = {
    // ─── CHANDIGARH ─────────────────────────────────────────────────────────
    '160001': 'Chandigarh (Sector 1 - 6, Secretariat)',
    '160002': 'Chandigarh (Sector 7 - 9)',
    '160003': 'Chandigarh (Sector 10 - 11)',
    '160004': 'Chandigarh (Sector 12, PGI, PEC)',
    '160005': 'Chandigarh (Sector 14, Panjab University)',
    '160009': 'Chandigarh (Sector 13, Manimajra West)',
    '160010': 'Chandigarh (Sector 10)',
    '160011': 'Chandigarh (Sector 15 - 16, General Hospital)',
    '160012': 'Chandigarh (Sector 17, City Centre)',
    '160014': 'Chandigarh (Sector 18 - 19)',
    '160015': 'Chandigarh (Sector 20 - 21)',
    '160017': 'Chandigarh (Sector 22 - 23, ISBT 17)',
    '160018': 'Chandigarh (Sector 24 - 25)',
    '160019': 'Chandigarh (Sector 26, Grain Market)',
    '160020': 'Chandigarh (Sector 27 - 28)',
    '160021': 'Chandigarh (Sector 29)',
    '160022': 'Chandigarh (Sector 30 - 31)',
    '160023': 'Chandigarh (Sector 32, GMCH 32)',
    '160024': 'Chandigarh (Sector 33 - 34, Sub City Centre)',
    '160025': 'Chandigarh (Sector 35 - 36)',
    '160026': 'Chandigarh (Sector 26 Timber Market)',
    '160028': 'Chandigarh (Sector 28)',
    '160029': 'Chandigarh (Sector 29)',
    '160030': 'Chandigarh (Sector 37 - 38, 38 West)',
    '160031': 'Chandigarh (Sector 31, Air Force Station)',
    '160032': 'Chandigarh (Sector 32)',
    '160033': 'Chandigarh (Sector 33)',
    '160034': 'Chandigarh (Sector 34)',
    '160035': 'Chandigarh (Sector 35)',
    '160036': 'Chandigarh (Sector 39 - 40)',
    '160037': 'Chandigarh (Sector 37)',
    '160038': 'Chandigarh (Sector 38)',
    '160044': 'Chandigarh (Sector 44)',
    '160047': 'Chandigarh (Sector 41 - 42)',
    '160048': 'Chandigarh (Sector 48)',
    '160049': 'Chandigarh (Sector 49)',
    '160050': 'Chandigarh (Sector 50)',
    '160055': 'Chandigarh / Mohali Border (Sector 43 - 44, ISBT 43)',
    '160059': 'Chandigarh (Sector 45 - 46, Burail)',
    '160062': 'Chandigarh (Sector 47 - 48)',
    '160070': 'Mohali (Phase 7 - 11)',
    '160071': 'Mohali / Chandigarh (Sector 51 - 56, Phase 1 - 6)',
    '160101': 'Chandigarh (Mani Majra, IT Park)',
    '160102': 'Chandigarh (International Airport Area / Behlana)',
    '160103': 'Chandigarh (Burail / Dhanas)',

    // ─── MOHALI (SAS NAGAR / KHARAR / ZIRAKPUR) ─────────────────────────────
    '140055': 'Mohali (Phase 1 to 11, Industrial Area)',
    '140301': 'Kharar / Landran / Sunny Enclave (Mohali)',
    '140306': 'SAS Nagar (Sector 68 - 82, Aerocity, IT City)',
    '140307': 'New Chandigarh / Mullanpur (Mohali)',
    '140308': 'Chunni Kalan / Landran Extension (Mohali)',
    '140413': 'Banur / Tepla (Mohali)',
    '140501': 'Zirakpur (VIP Road, Dhakoli, Baltana)',
    '140507': 'Dera Bassi / Mubarikpur (Mohali)',
    '140603': 'Zirakpur / Peer Muchalla (Mohali)',
    '140604': 'Baltana / Zirakpur (Mohali)',
    '140706': 'Dera Bassi (Mohali)',

    // ─── PANCHKULA / PINJORE / KALKA ────────────────────────────────────────
    '134107': 'Panchkula (Sector 1 - 4, Mansa Devi Complex)',
    '134108': 'Panchkula (Sector 5 - 8)',
    '134109': 'Panchkula (Sector 9 - 16, Industrial Area)',
    '134112': 'Panchkula (Sector 17 - 21, MDC Sector 4-6)',
    '134113': 'Panchkula (Sector 23 - 28, Alchemist Hospital)',
    '134114': 'Panchkula (Barwala, Ramgarh)',
    '134115': 'Pinjore / Surajpur (Panchkula)',
    '134116': 'Panchkula (Sector 21, Sector 20 Ext.)',
    '134117': 'Panchkula (Mansa Devi Complex Sector 4-5)',
    '134118': 'Panchkula (Urban Estate)',
    '133301': 'Kalka (Panchkula Region)',
    '133302': 'Pinjore (Panchkula Region)',
  };

  /// Initialize service and fetch latest delivery pincodes from Firestore collection 'delivery_pincodes'
  static Future<void> initialize() async {
    if (_isInitialized && _cachedPincodes.isNotEmpty) return;

    _cachedPincodes.addAll(_defaultTricityPincodes.keys);

    try {
      final docSnap = await FirebaseFirestore.instance
          .collection('delivery_pincodes')
          .doc('tricity')
          .get()
          .timeout(const Duration(seconds: 4));

      if (docSnap.exists) {
        final data = docSnap.data();
        final rawList = data?['pincodes'] as List<dynamic>?;
        if (rawList != null && rawList.isNotEmpty) {
          _cachedPincodes.clear();
          for (var p in rawList) {
            final pinStr = p.toString().trim();
            if (pinStr.isNotEmpty) {
              _cachedPincodes.add(pinStr);
            }
          }
        }
      } else {
        // Document doesn't exist in Firestore yet: seed it in background
        _seedDefaultPincodesToFirestore();
      }
    } catch (e) {
      debugPrint('[PincodeService] Notice loading Firestore delivery_pincodes: $e (using built-in Tricity list)');
    }

    await loadUserPincode();
    _isInitialized = true;
  }

  /// Seeds default Tricity pincodes into Firestore collection 'delivery_pincodes/tricity'
  static Future<void> _seedDefaultPincodesToFirestore() async {
    try {
      await FirebaseFirestore.instance
          .collection('delivery_pincodes')
          .doc('tricity')
          .set({
        'region': 'Chandigarh, Panchkula & Mohali (Tricity)',
        'pincodes': _defaultTricityPincodes.keys.toList(),
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      debugPrint('[PincodeService] Successfully seeded delivery_pincodes/tricity in Firestore');
    } catch (e) {
      debugPrint('[PincodeService] Background seeding notice: $e');
    }
  }

  /// Synchronous check if a given 6-digit pincode is serviceable
  static bool isDeliveryAvailableSync(String? rawPincode) {
    if (rawPincode == null) return false;
    final pin = rawPincode.trim().replaceAll(RegExp(r'\D'), '');
    if (pin.length != 6) return false;

    if (_cachedPincodes.isNotEmpty) {
      return _cachedPincodes.contains(pin);
    }
    return _defaultTricityPincodes.containsKey(pin);
  }

  /// Asynchronous check if a given 6-digit pincode is serviceable
  static Future<bool> isDeliveryAvailable(String? rawPincode) async {
    if (!_isInitialized) {
      await initialize();
    }
    return isDeliveryAvailableSync(rawPincode);
  }

  /// Returns user-friendly region details for the given pincode (or null if not found)
  static String? getPincodeLocationInfoSync(String? rawPincode) {
    if (rawPincode == null) return null;
    final pin = rawPincode.trim().replaceAll(RegExp(r'\D'), '');
    if (pin.length != 6) return null;

    if (_defaultTricityPincodes.containsKey(pin)) {
      return _defaultTricityPincodes[pin];
    }
    if (_cachedPincodes.contains(pin)) {
      return 'Chandigarh / Mohali / Panchkula';
    }
    return null;
  }

  /// Asynchronous region lookup
  static Future<String?> getPincodeLocationInfo(String? rawPincode) async {
    if (!_isInitialized) {
      await initialize();
    }
    return getPincodeLocationInfoSync(rawPincode);
  }

  /// Returns all serviceable pincodes list
  static List<String> getAllServiceablePincodes() {
    if (_cachedPincodes.isNotEmpty) {
      return _cachedPincodes.toList();
    }
    return _defaultTricityPincodes.keys.toList();
  }
}
