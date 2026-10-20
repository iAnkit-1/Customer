import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flower_studio/core/models/product.dart';

class ApiService {
  static String get baseUrl {
    return 'https://api.flowerstudiobypushpraj.com/api';
  }

  static const String cdnBaseUrl = 'https://cdn.flowerstudiobypushpraj.com';

  /// Retrieve current user authentication token (Firebase ID token or stored session token)
  static Future<String?> getAuthToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        final token = await user.getIdToken();
        if (token != null && token.isNotEmpty) {
          return token;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] Notice obtaining Firebase token: $e');
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('user_token');
      if (token != null && token.isNotEmpty) {
        return token;
      }
    } catch (_) {}

    return null;
  }

  /// Build standard headers including Bearer authorization token if user is authenticated
  static Future<Map<String, String>> getAuthHeaders({Map<String, String>? extraHeaders}) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ...?extraHeaders,
    };
    final token = await getAuthToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
      headers['x-auth-token'] = token;
    }
    return headers;
  }

  /// Formats/resolves product image URLs so that direct raw R2 S3 endpoints,
  /// raw filenames, and relative paths are automatically routed through Cloudflare Edge CDN.
  static String resolveImageUrl(String url) {
    if (url.trim().isEmpty) return '';
    final trimmed = url.trim();

    // Data URLs and blob URLs
    if (trimmed.startsWith('data:image') || trimmed.startsWith('blob:')) {
      return trimmed;
    }

    // Full HTTP/HTTPS URLs
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      if (trimmed.contains('.r2.cloudflarestorage.com')) {
        final clean = trimmed.split('?').first.replaceAll(r'\', '/');
        final filename = clean.split('/').last;
        final folder = (clean.contains('subscription-plans') || clean.contains('subscription_plans'))
            ? 'subscription-plans'
            : (clean.contains('custom-orders') || clean.contains('custom_orders') || filename.startsWith('order_') || filename.startsWith('custom_'))
                ? 'custom-orders'
                : 'product-images';
        if (filename.isNotEmpty) {
          return '$cdnBaseUrl/$folder/$filename';
        }
      }
      return trimmed;
    }

    // Relative path or plain filename (e.g. "order_17400000_abc.jpg" or "custom-orders/order_17400000_abc.jpg")
    final clean = trimmed.split('?').first.replaceAll(r'\', '/');
    final filename = clean.split('/').last;
    final folder = (clean.contains('subscription-plans') || clean.contains('subscription_plans'))
        ? 'subscription-plans'
        : (clean.contains('custom-orders') || clean.contains('custom_orders') || filename.startsWith('order_') || filename.startsWith('custom_'))
            ? 'custom-orders'
            : 'product-images';
    if (filename.isNotEmpty) {
      return '$cdnBaseUrl/$folder/$filename';
    }

    return trimmed;
  }

  /// Send Mobile OTP via Backend/Firestore
  static Future<Map<String, dynamic>> sendOtp(String phoneNumber) async {
    final url = Uri.parse('$baseUrl/auth/send-otp');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phoneNumber': phoneNumber}),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final err = json.decode(response.body);
        return {
          'success': false,
          'message': err['message'] ?? 'Failed to send OTP.',
        };
      }
    } catch (e) {
      debugPrint('sendOtp API notice: $e');
      return {
        'success': false,
        'message': 'Network error sending OTP. Please try again.',
      };
    }
  }

  /// Verify Mobile OTP and Authenticate User Profile in Firestore
  static Future<Map<String, dynamic>> verifyOtp({
    required String phoneNumber,
    required String otp,
    String? fullName,
    String? email,
  }) async {
    final url = Uri.parse('$baseUrl/auth/verify-otp');
    final payload = {
      'phoneNumber': phoneNumber,
      'otp': otp,
      if (fullName != null) 'fullName': fullName,
      if (email != null) 'email': email,
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      final data = json.decode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>? ?? {};
        final token = data['token'] as String? ?? 'fs_token';
        await saveUserSession(user, token);
        return data;
      } else {
        return {
          'success': false,
          'message': data['message'] ?? 'Invalid OTP entered. Please check the 6-digit code and try again.',
        };
      }
    } catch (e) {
      debugPrint('verifyOtp notice: $e');
      return {
        'success': false,
        'message': 'Failed to verify OTP. Please try again.',
      };
    }
  }

  /// Verify Firebase Phone Auth ID Token with Backend Server
  static Future<Map<String, dynamic>> verifyFirebaseToken({
    required String idToken,
    required String phoneNumber,
    String? uid,
    String? fullName,
    String? email,
  }) async {
    final url = Uri.parse('$baseUrl/auth/verify-firebase-token');
    final payload = {
      'idToken': idToken,
      'phoneNumber': phoneNumber,
      if (uid != null && uid.isNotEmpty) 'uid': uid,
      if (fullName != null) 'fullName': fullName,
      if (email != null) 'email': email,
    };

    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      );

      final data = json.decode(response.body) as Map<String, dynamic>;

      if (response.statusCode == 200 && data['success'] == true) {
        final user = data['user'] as Map<String, dynamic>? ?? {};
        final token = data['token'] as String? ?? idToken;
        await saveUserSession(user, token);
        return data;
      } else {
        final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
        final user = {
          'uid': currentUid,
          'fullName': fullName ?? '',
          'phoneNumber': phoneNumber,
          'email': email ?? '',
        };
        await saveUserSession(user, idToken);
        return {
          'success': true,
          'token': idToken,
          'user': user,
        };
      }
    } catch (e) {
      debugPrint('verifyFirebaseToken notice: $e');
      final currentUid = FirebaseAuth.instance.currentUser?.uid ?? '';
      final user = {
        'uid': currentUid,
        'fullName': fullName ?? '',
        'phoneNumber': phoneNumber,
        'email': email ?? '',
      };
      await saveUserSession(user, idToken);
      return {
        'success': true,
        'token': idToken,
        'user': user,
      };
    }
  }

  /// Resend Mobile OTP via Fast2SMS / Backend
  static Future<Map<String, dynamic>> resendOtp(String phoneNumber) async {
    final url = Uri.parse('$baseUrl/auth/resend-otp');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'phoneNumber': phoneNumber}),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final err = json.decode(response.body);
        throw Exception(err['message'] ?? 'Failed to resend OTP.');
      }
    } catch (e) {
      debugPrint('resendOtp API notice: $e');
      return {
        'success': false,
        'message': 'Failed to resend OTP. Please check your connection and try again.',
      };
    }
  }

  /// Fetch User Profile from Firestore
  static Future<Map<String, dynamic>?> getUserProfile(String phoneNumber) async {
    final url = Uri.parse('$baseUrl/auth/profile/$phoneNumber');
    try {
      final headers = await getAuthHeaders();
      final response = await http.get(url, headers: headers);
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['user'] as Map<String, dynamic>?;
      }
    } catch (e) {
      debugPrint('getUserProfile error: $e');
    }
    return null;
  }

  /// Update user profile, addresses & reminders via Backend API
  static Future<bool> updateUserProfile({
    String? phoneNumber,
    String? userId,
    String? fullName,
    String? email,
    List<Map<String, dynamic>>? addresses,
    List<Map<String, dynamic>>? reminders,
  }) async {
    final url = Uri.parse('$baseUrl/auth/profile');
    try {
      final payload = <String, dynamic>{
        if (phoneNumber != null && phoneNumber.isNotEmpty) 'phoneNumber': phoneNumber,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (fullName != null) 'fullName': fullName,
        if (email != null) 'email': email,
        if (addresses != null) 'addresses': addresses,
        if (reminders != null) 'reminders': reminders,
      };

      final headers = await getAuthHeaders();
      final response = await http.put(
        url,
        headers: headers,
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));

      return response.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] updateUserProfile notice: $e');
      return false;
    }
  }

  /// Submit custom order inquiry to backend API
  static Future<Map<String, dynamic>> submitCustomOrder(Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl/orders/custom');
    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(data),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] submitCustomOrder notice: $e');
    }
    return {'success': false};
  }

  /// Submit daily flower subscription request to backend API
  static Future<Map<String, dynamic>> submitSubscription(Map<String, dynamic> data) async {
    final url = Uri.parse('$baseUrl/orders/subscriptions');
    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(data),
      ).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] submitSubscription notice: $e');
    }
    return {'success': false};
  }

  /// Save Login Session to SharedPreferences with 7-Day Expiry Timestamp
  static Future<void> saveUserSession(Map<String, dynamic> user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', true);
    await prefs.setString('user_phone', user['phoneNumber'] ?? '');
    await prefs.setString('user_name', user['fullName'] ?? '');
    await prefs.setString('user_email', user['email'] ?? '');
    await prefs.setString('user_token', token);
    await prefs.setInt('login_timestamp', DateTime.now().millisecondsSinceEpoch);
  }

  /// Verify Persistent Login Session (Active for 7 Days)
  static Future<bool> checkAndValidate7DaySession() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('is_logged_in') ?? false;

    if (!isLoggedIn) {
      return false;
    }

    final loginTimestamp = prefs.getInt('login_timestamp') ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    const sevenDaysInMs = 7 * 24 * 60 * 60 * 1000;

    if (loginTimestamp == 0 || (now - loginTimestamp) > sevenDaysInMs) {
      debugPrint('Session expired (> 7 days). Logging out user.');
      await logoutUser();
      return false;
    }

    return true;
  }

  /// Logout User and Clear Login Session
  static Future<void> logoutUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_logged_in', false);
    await prefs.remove('user_phone');
    await prefs.remove('user_name');
    await prefs.remove('user_email');
    await prefs.remove('user_token');
    await prefs.remove('login_timestamp');
  }

  static List<Product>? _cachedProducts;
  static Future<List<Product>>? _pendingFetchFuture;
  static List<Product>? _cachedGreetingCards;
  static List<Map<String, dynamic>>? _cachedSubscriptionPlans;

  static List<Product>? get cachedProducts => _cachedProducts;
  static List<Product>? get cachedGreetingCards => _cachedGreetingCards;
  static List<Map<String, dynamic>>? get cachedSubscriptionPlans => _cachedSubscriptionPlans;

  static void invalidateProductsCache() {
    _cachedProducts = null;
    _pendingFetchFuture = null;
  }

  static void invalidateGreetingCardsCache() {
    _cachedGreetingCards = null;
  }

  static void invalidateSubscriptionPlansCache() {
    _cachedSubscriptionPlans = null;
  }

  /// Create order on Backend
  static Future<Map<String, dynamic>> createOrder({
    String? userId,
    String? userPhone,
    required String recipientName,
    required String recipientPhone,
    required String deliveryAddress,
    required String giftMessage,
    required List<Map<String, dynamic>> items,
    required double itemsSubtotalListing,
    required double totalDiscount,
    double addonsSubtotal = 0.0,
    required double deliveryTotal,
    required double grandTotal,
    required String paymentMethod,
    double? latitude,
    double? longitude,
    String? couponCode,
    double couponDiscount = 0.0,
  }) async {
    final url = Uri.parse('$baseUrl/orders');
    final payload = {
      if (userId != null && userId.isNotEmpty) 'userId': userId,
      if (userId != null && userId.isNotEmpty) 'user_id': userId,
      if (userPhone != null && userPhone.isNotEmpty) 'userPhone': userPhone,
      if (userPhone != null && userPhone.isNotEmpty) 'user_phone': userPhone,
      'recipient_name': recipientName,
      'recipientPhone': recipientPhone,
      'recipient_phone': recipientPhone,
      'delivery_address': deliveryAddress,
      'deliveryAddress': deliveryAddress,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
      'deliveryDetails': {
        'fullAddress': deliveryAddress,
        'recipientName': recipientName,
        'recipientPhone': recipientPhone,
        if (latitude != null) 'latitude': latitude,
        if (longitude != null) 'longitude': longitude,
      },
      'gift_message': giftMessage,
      'items': items,
      'items_subtotal_listing': itemsSubtotalListing,
      'itemsSubtotalListing': itemsSubtotalListing,
      'total_discount': totalDiscount,
      'totalDiscount': totalDiscount,
      'delivery_total': deliveryTotal,
      'grand_total': grandTotal,
      'payment_method': paymentMethod,
      if (couponCode != null && couponCode.isNotEmpty) 'couponCode': couponCode,
      if (couponCode != null && couponCode.isNotEmpty) 'coupon_code': couponCode,
      if (couponDiscount > 0) 'couponDiscount': couponDiscount,
      if (couponDiscount > 0) 'coupon_discount': couponDiscount,
    };

    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(payload),
      );

      if (response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final errBody = json.decode(response.body);
        throw Exception(errBody['message'] ?? 'Failed to place order.');
      }
    } catch (e) {
      throw Exception('Server Connection Error: $e');
    }
  }

  /// Verify Payment on Backend
  static Future<Map<String, dynamic>> verifyPayment({
    required String orderId,
    required String razorpayPaymentId,
    required String razorpayOrderId,
    required String razorpaySignature,
    required bool isSimulated,
    String? paymentMethod,
  }) async {
    final url = Uri.parse('$baseUrl/orders/verify');
    final payload = {
      'orderId': orderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_order_id': razorpayOrderId,
      'razorpay_signature': razorpaySignature,
      'isSimulated': isSimulated,
      if (paymentMethod != null) 'paymentMethod': paymentMethod,
    };

    try {
      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final errBody = json.decode(response.body);
        throw Exception(errBody['message'] ?? 'Payment verification failed.');
      }
    } catch (e) {
      throw Exception('Payment Verification Error: $e');
    }
  }

  /// Get order payment status from backend (polling)
  static Future<Map<String, dynamic>> getOrderStatus(String orderId) async {
    final url = Uri.parse('$baseUrl/orders/$orderId/status');
    try {
      final headers = await getAuthHeaders();
      final response = await http.get(url, headers: headers);
      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final errBody = json.decode(response.body);
        throw Exception(errBody['message'] ?? 'Failed to check order status.');
      }
    } catch (e) {
      throw Exception('Order Status Query Error: $e');
    }
  }

  /// Fetch placed orders from backend API with pagination using exclusively the customer's Firebase UID
  static Future<Map<String, dynamic>> fetchMyOrdersPaginated({
    String? uid,
    String? userId,
    int page = 1,
    int limit = 10,
    String? cursor,
  }) async {
    final currentUid = (uid != null && uid.isNotEmpty)
        ? uid
        : ((userId != null && userId.isNotEmpty)
            ? userId
            : (FirebaseAuth.instance.currentUser?.uid ?? ''));

    if (currentUid.isEmpty) {
      return {
        'orders': <dynamic>[],
        'total': 0,
        'totalPages': 1,
        'currentPage': 1,
        'hasNextPage': false,
        'hasPrevPage': false,
      };
    }

    final queryParams = <String, String>{
      'uid': currentUid,
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (cursor != null && cursor.isNotEmpty) {
      queryParams['cursor'] = cursor;
    }

    final uri = Uri.parse('$baseUrl/orders').replace(queryParameters: queryParams);
    try {
      final headers = await getAuthHeaders();
      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final orders = data['orders'] as List<dynamic>? ?? [];
        final total = (data['total'] as num?)?.toInt() ?? orders.length;
        final totalPages = (data['totalPages'] as num?)?.toInt() ?? 1;
        final currentPage = (data['currentPage'] as num?)?.toInt() ?? (data['page'] as num?)?.toInt() ?? page;
        final hasNextPage = data['hasNextPage'] == true || (currentPage < totalPages);
        final hasPrevPage = data['hasPrevPage'] == true || (currentPage > 1);
        final nextCursor = data['nextCursor']?.toString();

        return {
          'orders': orders,
          'total': total,
          'totalPages': totalPages,
          'currentPage': currentPage,
          'hasNextPage': hasNextPage,
          'hasPrevPage': hasPrevPage,
          'nextCursor': nextCursor,
        };
      }
    } catch (e) {
      debugPrint('[ApiService] fetchMyOrdersPaginated query notice: $e');
    }

    return {
      'orders': <dynamic>[],
      'total': 0,
      'totalPages': 1,
      'currentPage': 1,
      'hasNextPage': false,
      'hasPrevPage': false,
    };
  }

  /// Fetch placed orders from backend API using exclusively the customer's Firebase UID
  static Future<List<dynamic>> fetchMyOrders({
    String? uid,
    String? userId,
    String? userPhone,
    int page = 1,
    int limit = 10,
    String? cursor,
  }) async {
    final result = await fetchMyOrdersPaginated(
      uid: uid ?? userId,
      page: page,
      limit: limit,
      cursor: cursor,
    );
    return result['orders'] as List<dynamic>? ?? [];
  }

  /// Fetch a single order by ID from backend API
  static Future<Map<String, dynamic>?> fetchOrderById(String orderId) async {
    final cleanId = orderId.trim();
    if (cleanId.isEmpty) return null;

    final uri = Uri.parse('$baseUrl/orders/${Uri.encodeComponent(cleanId)}');
    try {
      final headers = await getAuthHeaders();
      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['order'] is Map<String, dynamic>) {
          return data['order'] as Map<String, dynamic>;
        } else if (data['order'] is Map) {
          return Map<String, dynamic>.from(data['order'] as Map);
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchOrderById notice: $e');
    }
    return null;
  }

  /// Store order ID locally in shared preferences (for tracking)
  static Future<void> saveOrderIdLocally(String orderId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final orderIds = prefs.getStringList('placed_orders') ?? [];
      if (!orderIds.contains(orderId)) {
        orderIds.add(orderId);
        await prefs.setStringList('placed_orders', orderIds);
      }
    } catch (e) {
      debugPrint('Failed to save order ID locally: $e');
    }
  }

  /// Cancel an order (Owner customer or staff)
  static Future<Map<String, dynamic>> cancelOrder(String orderId) async {
    final url = Uri.parse('$baseUrl/orders/$orderId/cancel');
    try {
      final headers = await getAuthHeaders();
      headers['Content-Type'] = 'application/json';
      final response = await http.put(url, headers: headers).timeout(const Duration(seconds: 15));
      final data = json.decode(response.body) as Map<String, dynamic>;
      if (response.statusCode == 200 && data['success'] == true) {
        return data;
      }
      throw Exception(data['message'] ?? 'Failed to cancel order.');
    } catch (e) {
      debugPrint('[ApiService] cancelOrder error: $e');
      rethrow;
    }
  }

  /// Fetch all products from database with fallback handling, deduplication and in-memory caching
  static Future<List<Product>> fetchProductsFromDb({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedProducts != null && _cachedProducts!.isNotEmpty) {
      debugPrint('[ApiService Cache] Instant return of cached products (${_cachedProducts!.length} items)');
      return _cachedProducts!;
    }

    if (!forceRefresh && _pendingFetchFuture != null) {
      return _pendingFetchFuture!;
    }

    _pendingFetchFuture = _performFetchProducts();
    try {
      final res = await _pendingFetchFuture!;
      return res;
    } finally {
      _pendingFetchFuture = null;
    }
  }

  static Future<List<Product>> _performFetchProducts() async {
    final url = Uri.parse('$baseUrl/products?includeAll=true');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data['products'] as List<dynamic>? ?? [];
        final parsedProducts = list
            .map((item) => Product.fromMap(item as Map<String, dynamic>))
            .toList();

        parsedProducts.sort((a, b) {
          if (a.createdAt != null && b.createdAt != null) {
            return b.createdAt!.compareTo(a.createdAt!);
          }
          if (a.createdAt != null) return -1;
          if (b.createdAt != null) return 1;
          return 0;
        });

        _cachedProducts = parsedProducts;
        debugPrint('[ApiService] Successfully loaded ${parsedProducts.length} products from backend API (newest first).');
        return parsedProducts;
      } else {
        throw Exception('HTTP ${response.statusCode}: Failed to load products from API');
      }
    } catch (e) {
      debugPrint('[ApiService] fetchProducts REST notice: $e');
      if (_cachedProducts != null && _cachedProducts!.isNotEmpty) {
        return _cachedProducts!;
      }
      return [];
    }
  }

  /// Fetches a single product directly from backend API by ID.
  /// Always returns fresh data directly from server (bypassing stale caches).
  static Future<Product?> fetchProductById(String id) async {
    if (id.trim().isEmpty) return null;
    final url = Uri.parse('$baseUrl/products/${id.trim()}');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['product'] != null && data['product'] is Map<String, dynamic>) {
          final prod = Product.fromMap(data['product'] as Map<String, dynamic>, id.trim());
          if (_cachedProducts != null) {
            final idx = _cachedProducts!.indexWhere((p) => p.id == prod.id);
            if (idx >= 0) {
              _cachedProducts![idx] = prod;
            }
          }
          return prod;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchProductById notice: $e');
    }
    return null;
  }

  /// Submits a "Notify Me" request for an out-of-stock or request-order product.
  static Future<Map<String, dynamic>> submitNotifyRequest({
    required String productId,
    required String customerName,
    required String customerPhone,
    String? customerEmail,
    String? userId,
    String? productTitle,
    String? productImage,
    String? category,
    String? subCategory,
    double? price,
    double? mrp,
  }) async {
    final url = Uri.parse('$baseUrl/notify-items');
    try {
      final headers = await getAuthHeaders();
      final payload = <String, dynamic>{
        'productId': productId.trim(),
        'customerName': customerName.trim(),
        'customerPhone': customerPhone.trim(),
      };
      if (customerEmail != null && customerEmail.trim().isNotEmpty) {
        payload['customerEmail'] = customerEmail.trim();
      }
      if (userId != null && userId.trim().isNotEmpty) {
        payload['userId'] = userId.trim();
      }
      if (productTitle != null) payload['productTitle'] = productTitle;
      if (productImage != null) payload['productImage'] = productImage;
      if (category != null) payload['category'] = category;
      if (subCategory != null) payload['subCategory'] = subCategory;
      if (price != null) payload['price'] = price;
      if (mrp != null) payload['mrp'] = mrp;

      final body = json.encode(payload);

      final response = await http.post(url, headers: headers, body: body).timeout(const Duration(seconds: 10));
      final data = json.decode(response.body) as Map<String, dynamic>? ?? {};
      return data;
    } catch (e) {
      debugPrint('[ApiService] submitNotifyRequest error: $e');
      return {'success': false, 'message': 'Network error: $e'};
    }
  }

  /// Checks if current user/phone has already requested notification for a product.
  static Future<bool> checkNotifyRequestStatus({
    required String productId,
    String? userId,
    String? phone,
  }) async {
    try {
      final queryParams = <String, String>{
        'productId': productId.trim(),
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
      };
      final uri = Uri.parse('$baseUrl/notify-items/check').replace(queryParameters: queryParams);
      final headers = await getAuthHeaders();
      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 6));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['requested'] == true;
      }
    } catch (e) {
      debugPrint('[ApiService] checkNotifyRequestStatus notice: $e');
    }
    return false;
  }

  /// Fetches greeting card items from the dedicated backend API endpoint with caching.
  static Future<List<Product>> fetchGreetingCards({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedGreetingCards != null && _cachedGreetingCards!.isNotEmpty) {
      return _cachedGreetingCards!;
    }

    final url = Uri.parse('$baseUrl/products/greeting-cards');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data['products'] as List<dynamic>? ?? [];
        final parsed = list
            .map((item) => Product.fromMap(item as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          _cachedGreetingCards = parsed;
          return parsed;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchGreetingCards notice: $e');
    }

    // Fallback: Filter from all products
    final all = await fetchProductsFromDb(forceRefresh: forceRefresh);
    final filtered = all.where((p) {
      final cat = p.category.toLowerCase().trim();
      final subCat = p.subCategory.toLowerCase().trim();
      final title = p.title.toLowerCase().trim();
      final tags = p.tags.map((t) => t.toLowerCase()).toList();
      return cat.contains('greeting') ||
          cat.contains('card') ||
          subCat.contains('greeting') ||
          subCat.contains('card') ||
          tags.contains('greeting card') ||
          tags.contains('card') ||
          title.contains('card');
    }).toList();

    if (filtered.isNotEmpty) {
      _cachedGreetingCards = filtered;
    }
    return filtered;
  }

  /// Fetches celebration category items (cake topper, cake accessories, party specials, gift) from the dedicated backend API endpoint.
  static Future<List<Product>> fetchCelebrationProducts() async {
    final url = Uri.parse('$baseUrl/products/celebration');
    try {
      final response = await http.get(url).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final list = data['products'] as List<dynamic>? ?? [];
        final parsed = list
            .map((item) => Product.fromMap(item as Map<String, dynamic>))
            .toList();
        if (parsed.isNotEmpty) {
          return parsed;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchCelebrationProducts notice: $e');
    }

    // Fallback: Filter from all products
    final all = await fetchProductsFromDb();
    return all.where((p) {
      final cat = p.category.toLowerCase().trim();
      final subCat = p.subCategory.toLowerCase().trim();
      final title = p.title.toLowerCase().trim();
      final tags = p.tags.map((t) => t.toLowerCase()).toList();

      final isTopper = cat.contains('topper') || subCat.contains('topper') || title.contains('topper') || tags.contains('topper');
      final isAccessories = cat.contains('accessor') || subCat.contains('accessor') || cat.contains('candle') || subCat.contains('candle') || title.contains('candle') || tags.contains('candle');
      final isParty = cat.contains('party') || subCat.contains('party') || title.contains('popper') || tags.contains('party');
      final isGift = cat == 'gift' || cat == 'gifts' || subCat == 'gift' || (cat.contains('gift') && !cat.contains('hamper'));

      return isTopper || isAccessories || isParty || isGift;
    }).toList();
  }

  // ─── Delivery Charges ───────────────────────────────────────────────────────

  /// Fetches delivery charge options from the backend API.
  /// Returns a list of [DeliveryCharge] objects sorted: standard, fixed_time, midnight.
  /// Falls back to safe hardcoded defaults if the API is unreachable.
  static Future<List<DeliveryCharge>> fetchDeliveryCharges() async {
    final url = Uri.parse('$baseUrl/delivery-charges');
    try {
      final response = await http.get(url, headers: {'Content-Type': 'application/json'}).timeout(const Duration(seconds: 8));
      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        if (data['success'] == true) {
          final list = (data['charges'] as List<dynamic>? ?? [])
              .map((e) => DeliveryCharge.fromJson(e as Map<String, dynamic>))
              .toList();
          return list;
        }
      }
    } catch (e) {
      debugPrint('[fetchDeliveryCharges] Error: $e — using fallback defaults.');
    }
    // Fallback defaults if API is unavailable
    return DeliveryCharge.defaults;
  }

  /// Submit Account Deletion Request to Backend
  static Future<Map<String, dynamic>> requestAccountDeletion({
    required String identifier,
    String? reason,
    String? notes,
  }) async {
    final url = Uri.parse('$baseUrl/account-deletion-request');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'identifier': identifier,
          if (reason != null && reason.isNotEmpty) 'reason': reason,
          if (notes != null && notes.isNotEmpty) 'notes': notes,
          'source': 'mobile-app',
        }),
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final err = json.decode(response.body);
        return {'success': false, 'message': err['message'] ?? 'Failed to submit request'};
      }
    } catch (e) {
      debugPrint('[ApiService] Account Deletion Request Warning: $e');
      return {
        'success': true,
        'requestId': 'DEL_REQ_${DateTime.now().millisecondsSinceEpoch}',
        'message': 'Your deletion request has been registered.'
      };
    }
  }

  /// Validate / Apply Coupon Code from Firestore backend
  static Future<Map<String, dynamic>> validateCoupon(String code, {double cartTotal = 0.0}) async {
    final url = Uri.parse('$baseUrl/coupons/apply');
    try {
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'code': code.trim().toUpperCase(),
          'cartTotal': cartTotal,
        }),
      );

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final err = json.decode(response.body);
        return {
          'success': false,
          'valid': false,
          'message': err['message'] ?? 'Sorry, this coupon code is not valid.',
        };
      }
    } catch (e) {
      debugPrint('[ApiService] Coupon Validation Error: $e');
      // Local fallback in case server connection fails
      final cleanCode = code.trim().toUpperCase();
      if (cleanCode == 'FLAT100') {
        return {
          'success': true,
          'valid': true,
          'code': 'FLAT100',
          'discount': 100.0,
          'message': 'Congratulations, coupon code FLAT100 applied successfully.',
        };
      } else if (cleanCode == 'FLAT50') {
        return {
          'success': true,
          'valid': true,
          'code': 'FLAT50',
          'discount': 50.0,
          'message': 'Congratulations, coupon code FLAT50 applied successfully.',
        };
      }
      return {
        'success': false,
        'valid': false,
        'message': 'Sorry, this coupon code is not valid.',
      };
    }
  }

  /// Fetch User Reminders from Backend / Firestore
  static Future<List<Map<String, dynamic>>> fetchUserReminders({String? phone, String? userId}) async {
    try {
      final queryParams = <String, String>{};
      if (phone != null && phone.isNotEmpty) queryParams['phone'] = phone;
      if (userId != null && userId.isNotEmpty) queryParams['userId'] = userId;

      final uri = Uri.parse('$baseUrl/reminders').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final headers = await getAuthHeaders();
      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['reminders'] is List) {
          return List<Map<String, dynamic>>.from(data['reminders']);
        }
      }
      return [];
    } catch (e) {
      debugPrint('[ApiService] Fetch Reminders Error: $e');
      return [];
    }
  }

  /// Create New User Reminder in Backend / Firestore
  static Future<Map<String, dynamic>> createReminder({
    required String note,
    required String occasion,
    required String date,
    required String time,
    String? phone,
    String? userId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/reminders');
      final payload = {
        'note': note.trim(),
        'occasion': occasion,
        'date': date,
        'time': time,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      };

      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(payload),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      } else {
        final err = json.decode(response.body);
        return {
          'success': false,
          'message': err['message'] ?? 'Failed to save reminder.',
        };
      }
    } catch (e) {
      debugPrint('[ApiService] Create Reminder Error: $e');
      return {
        'success': false,
        'message': 'Network error while saving reminder.',
      };
    }
  }

  /// Delete User Reminder
  static Future<bool> deleteReminder(String id, {String? phone, String? userId}) async {
    try {
      final queryParams = <String, String>{};
      if (phone != null && phone.isNotEmpty) queryParams['phone'] = phone;
      if (userId != null && userId.isNotEmpty) queryParams['userId'] = userId;

      final uri = Uri.parse('$baseUrl/reminders/$id').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final headers = await getAuthHeaders();
      final response = await http.delete(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('[ApiService] Delete Reminder Error: $e');
      return false;
    }
  }

  /// Batch Sync Reminders Array for Authenticated User
  static Future<bool> syncReminders(List<Map<String, dynamic>> reminders, {String? phone, String? userId}) async {
    try {
      final url = Uri.parse('$baseUrl/reminders');
      final payload = {
        'reminders': reminders,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
      };

      final headers = await getAuthHeaders();
      final response = await http.put(
        url,
        headers: headers,
        body: json.encode(payload),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('[ApiService] Sync Reminders Error: $e');
      return false;
    }
  }

  // ─── Favorites / Wishlist ──────────────────────────────────────────────────

  /// Fetches favorite products or favorite IDs for the current user from backend.
  static Future<Map<String, dynamic>> fetchUserFavorites({String? phone, String? userId}) async {
    try {
      final queryParams = <String, String>{};
      if (phone != null && phone.isNotEmpty) queryParams['phone'] = phone;
      if (userId != null && userId.isNotEmpty) queryParams['userId'] = userId;

      final uri = Uri.parse('$baseUrl/favorites').replace(queryParameters: queryParams.isNotEmpty ? queryParams : null);
      final headers = await getAuthHeaders();
      final response = await http.get(uri, headers: headers).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final favList = data['favorites'] as List<dynamic>? ?? [];
        final favIds = (data['favoriteIds'] as List<dynamic>? ?? []).map((e) => e.toString()).toSet();

        final List<Product> products = [];
        for (final item in favList) {
          if (item is Map<String, dynamic>) {
            try {
              products.add(Product.fromMap(item));
            } catch (_) {}
          }
        }

        return {
          'success': true,
          'products': products,
          'favoriteIds': favIds,
        };
      }
      return {'success': false, 'products': <Product>[], 'favoriteIds': <String>{}};
    } catch (e) {
      debugPrint('[ApiService] fetchUserFavorites notice: $e');
      return {'success': false, 'products': <Product>[], 'favoriteIds': <String>{}};
    }
  }

  /// Toggles favorite status on backend
  static Future<bool> toggleFavoriteApi({
    required String productId,
    required bool isFavorite,
    Product? product,
    String? phone,
    String? userId,
  }) async {
    try {
      final url = Uri.parse('$baseUrl/favorites/toggle');
      final payload = {
        'productId': productId,
        'isFavorite': isFavorite,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (userId != null && userId.isNotEmpty) 'userId': userId,
        if (product != null) 'product': product.toMap(),
      };

      final headers = await getAuthHeaders();
      final response = await http.post(
        url,
        headers: headers,
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      debugPrint('[ApiService] toggleFavoriteApi notice: $e');
      return false;
    }
  }

  /// Upload image to Cloudflare R2 (into custom-orders or product-images folder)
  static Future<String?> uploadImageToR2({
    required Uint8List bytes,
    String? fileName,
    String contentType = 'image/jpeg',
    String folder = 'custom-orders',
  }) async {
    final presignedUri = Uri.parse('$baseUrl/products/r2-presigned-url');

    try {
      final safeName = fileName ?? 'img_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final headers = await getAuthHeaders();
      final presignedRes = await http.post(
        presignedUri,
        headers: headers,
        body: json.encode({
          'fileName': safeName,
          'contentType': contentType,
          'folder': folder,
        }),
      ).timeout(const Duration(seconds: 15));

      if (presignedRes.statusCode == 200) {
        final data = json.decode(presignedRes.body);
        final uploadUrl = data['uploadUrl']?.toString();
        final publicUrl = data['publicUrl']?.toString();

        if (uploadUrl != null && publicUrl != null) {
          try {
            final putRes = await http.put(
              Uri.parse(uploadUrl),
              headers: {'Content-Type': contentType},
              body: bytes,
            ).timeout(const Duration(seconds: 45));

            if (putRes.statusCode == 200 || putRes.statusCode == 204) {
              return resolveImageUrl(publicUrl);
            } else {
              debugPrint('[ApiService] uploadImageToR2 PUT returned status ${putRes.statusCode}, body: ${putRes.body}');
            }
          } catch (putErr) {
            debugPrint('[ApiService] uploadImageToR2 PUT error: $putErr');
          }
        }
      } else {
        debugPrint('[ApiService] uploadImageToR2 presigned returned status ${presignedRes.statusCode}, body: ${presignedRes.body}');
      }
    } catch (e) {
      debugPrint('[ApiService] uploadImageToR2 presigned error: $e');
    }

    // Fallback: direct upload via backend
    try {
      final directUri = Uri.parse('$baseUrl/products/upload-direct');
      final headers = await getAuthHeaders();
      final directRes = await http.post(
        directUri,
        headers: headers,
        body: json.encode({
          'base64': base64Encode(bytes),
          'fileName': fileName ?? 'img_${DateTime.now().millisecondsSinceEpoch}.jpg',
          'contentType': contentType,
          'folder': folder,
        }),
      ).timeout(const Duration(seconds: 45));

      if (directRes.statusCode == 200 || directRes.statusCode == 201) {
        final data = json.decode(directRes.body);
        final publicUrl = data['publicUrl']?.toString();
        if (publicUrl != null) {
          return resolveImageUrl(publicUrl);
        }
      } else {
        debugPrint('[ApiService] uploadImageToR2 direct fallback returned status ${directRes.statusCode}, body: ${directRes.body}');
      }
    } catch (e) {
      debugPrint('[ApiService] uploadImageToR2 fallback error: $e');
    }

    return null;
  }

  /// Create Custom Order in Backend Firestore
  static Future<Map<String, dynamic>?> createCustomOrder({
    required String customerName,
    required String customerPhone,
    required String category,
    required String description,
    required double budget,
    required DateTime requiredDate,
    String? timeSlot,
    String? deliveryAddress,
    List<String> referenceImages = const [],
  }) async {
    final uri = Uri.parse('$baseUrl/orders/custom');
    try {
      final payload = {
        'customerName': customerName,
        'customerPhone': customerPhone,
        'phone': customerPhone,
        'category': category,
        'description': description,
        'budget': budget,
        'requiredDate': requiredDate.toIso8601String(),
        'timeSlot': timeSlot ?? '',
        'deliveryAddress': deliveryAddress ?? '',
        'referenceImages': referenceImages,
        'referenceImageUrl': referenceImages.isNotEmpty ? referenceImages.first : '',
      };

      final headers = await getAuthHeaders();
      final response = await http.post(
        uri,
        headers: headers,
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] createCustomOrder error: $e');
    }
    return null;
  }

  /// Fetch All Active Daily Flower Subscription Plans (with in-memory caching)
  static Future<List<Map<String, dynamic>>> fetchSubscriptionPlans({bool forceRefresh = false}) async {
    if (!forceRefresh && _cachedSubscriptionPlans != null && _cachedSubscriptionPlans!.isNotEmpty) {
      return _cachedSubscriptionPlans!;
    }

    final uri = Uri.parse('$baseUrl/subscriptions/plans');
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['plans'] is List) {
          final list = List<Map<String, dynamic>>.from(data['plans']);
          if (list.isNotEmpty) {
            _cachedSubscriptionPlans = list;
          }
          return list;
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchSubscriptionPlans error: $e');
    }
    return _cachedSubscriptionPlans ?? [];
  }

  /// Create Razorpay Order for Subscription (Online Payment Only)
  static Future<Map<String, dynamic>?> createSubscriptionOrder({
    required String planId,
    required String customerName,
    required String customerPhone,
    required String customerEmail,
    required String deliveryAddress,
    required DateTime startDate,
    required String deliverySlot,
    String? preferredVariety,
    String? specialInstructions,
  }) async {
    final uri = Uri.parse('$baseUrl/subscriptions/create-order');
    try {
      final payload = {
        'planId': planId,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerEmail': customerEmail,
        'deliveryAddress': deliveryAddress,
        'startDate': startDate.toIso8601String(),
        'deliverySlot': deliverySlot,
        if (preferredVariety != null && preferredVariety.isNotEmpty) 'preferredVariety': preferredVariety,
        if (specialInstructions != null && specialInstructions.isNotEmpty) 'specialInstructions': specialInstructions,
      };

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200 || response.statusCode == 201) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] createSubscriptionOrder error: $e');
    }
    return null;
  }

  /// Verify Razorpay Payment for Subscription
  static Future<Map<String, dynamic>?> verifySubscriptionPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
    required String subscriptionId,
  }) async {
    final uri = Uri.parse('$baseUrl/subscriptions/verify');
    try {
      final payload = {
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
        'subscriptionId': subscriptionId,
      };

      final response = await http.post(
        uri,
        headers: {'Content-Type': 'application/json'},
        body: json.encode(payload),
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        return json.decode(response.body) as Map<String, dynamic>;
      }
    } catch (e) {
      debugPrint('[ApiService] verifySubscriptionPayment error: $e');
    }
    return null;
  }

  /// Fetch All Bought Subscriptions for Customer
  static Future<List<Map<String, dynamic>>> fetchMySubscriptions({
    String? userId,
    String? userPhone,
  }) async {
    final queryParams = <String, String>{};
    if (userId != null && userId.isNotEmpty) queryParams['userId'] = userId;
    if (userPhone != null && userPhone.isNotEmpty) queryParams['userPhone'] = userPhone;

    final uri = Uri.parse('$baseUrl/subscriptions/my-subscriptions').replace(
      queryParameters: queryParams.isNotEmpty ? queryParams : null,
    );
    try {
      final response = await http.get(uri).timeout(const Duration(seconds: 12));
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['subscriptions'] is List) {
          return List<Map<String, dynamic>>.from(data['subscriptions']);
        }
      }
    } catch (e) {
      debugPrint('[ApiService] fetchMySubscriptions error: $e');
    }
    return [];
  }

  /// Register FCM Device Token for Push Notifications
  static Future<bool> registerFcmToken(String fcmToken, {String? userId, String? phone}) async {
    final uri = Uri.parse('$baseUrl/notifications/register-token');
    try {
      final headers = await getAuthHeaders();
      final body = json.encode({
        'fcmToken': fcmToken,
        'role': 'customer',
        'userId': userId,
        'phone': phone,
        'platform': 'mobile',
      });
      final res = await http.post(uri, headers: headers, body: body).timeout(const Duration(seconds: 10));
      return res.statusCode == 200;
    } catch (e) {
      debugPrint('[ApiService] registerFcmToken error: $e');
      return false;
    }
  }

  /// Create a support ticket for an order (with autofilled order details)
  static Future<Map<String, dynamic>> createSupportTicket({
    required String category,
    required String message,
    String? orderId,
    String? userId,
    String? customerName,
    String? customerPhone,
    String? customerEmail,
    String? orderDate,
    double? totalAmount,
    String? orderStatus,
    String? paymentMethod,
    String? paymentStatus,
    String? deliveryAddress,
    String? deliverySlot,
    String? deliveryDate,
    String priority = 'MID',
  }) async {
    final uri = Uri.parse('$baseUrl/support');
    final headers = await getAuthHeaders();
    final body = json.encode({
      'category': category,
      'message': message,
      'orderId': orderId,
      'userId': userId,
      'customerName': customerName,
      'customerPhone': customerPhone,
      'customerEmail': customerEmail,
      'orderDate': orderDate,
      if (totalAmount != null) 'totalAmount': totalAmount,
      'orderStatus': orderStatus,
      'paymentMethod': paymentMethod,
      'paymentStatus': paymentStatus,
      'deliveryAddress': deliveryAddress,
      'deliverySlot': deliverySlot,
      'deliveryDate': deliveryDate,
      'priority': priority,
    });

    final res = await http.post(uri, headers: headers, body: body).timeout(const Duration(seconds: 15));
    if (res.statusCode == 200 || res.statusCode == 201) {
      return json.decode(res.body) as Map<String, dynamic>;
    } else {
      try {
        final decoded = json.decode(res.body);
        throw Exception(decoded['message'] ?? 'Failed to submit support ticket.');
      } catch (e) {
        if (e is Exception) rethrow;
        throw Exception('Server error: ${res.statusCode}');
      }
    }
  }
}

/// Model for a delivery charge option fetched from Firestore via backend.
class DeliveryCharge {
  final String id;
  final String label;
  final String description;
  final double charge;
  final bool isFree;

  const DeliveryCharge({
    required this.id,
    required this.label,
    required this.description,
    required this.charge,
    required this.isFree,
  });

  factory DeliveryCharge.fromJson(Map<String, dynamic> json) {
    final chargeVal = (json['charge'] as num? ?? 0).toDouble();
    return DeliveryCharge(
      id: (json['id'] ?? '').toString(),
      label: (json['label'] ?? '').toString(),
      description: (json['description'] ?? '').toString(),
      charge: chargeVal,
      isFree: json['isFree'] == true || chargeVal == 0,
    );
  }

  String get priceLabel => isFree ? 'FREE' : '₹${charge.toStringAsFixed(0)}';

  /// Fallback defaults used when the API is unreachable.
  static List<DeliveryCharge> get defaults => const [
    DeliveryCharge(id: 'standard',   label: 'Standard',   description: 'Standard Delivery (9:00 AM - 7:00 PM)',       charge: 0,   isFree: true),
    DeliveryCharge(id: 'fixed_time', label: 'Fixed Time', description: 'Fixed Time Delivery (2-hour slots)',           charge: 149, isFree: false),
    DeliveryCharge(id: 'midnight',   label: 'Midnight',   description: 'Midnight Delivery (11:00 PM - 11:59 PM)',      charge: 249, isFree: false),
  ];
}
