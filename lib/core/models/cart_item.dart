import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flower_studio/core/models/product.dart';

class CartAddOn {
  final Product product;
  int quantity;

  CartAddOn({
    required this.product,
    this.quantity = 1,
  });

  double get total => product.price * quantity;
  double get mrpTotal => (product.mrp > 0 ? product.mrp : product.salePrice) * quantity;
}

class CartItem {
  final Product product;
  int quantity;
  final List<CartAddOn> addOns;
  DateTime? deliveryDate;
  String? deliverySlot;
  double deliveryPrice;
  String? cakeMessage;

  CartItem({
    required this.product,
    this.quantity = 1,
    List<CartAddOn>? addOns,
    this.deliveryDate,
    this.deliverySlot,
    this.deliveryPrice = 0.0,
    this.cakeMessage,
  }) : addOns = addOns ?? [];

  double get subtotal => product.price * quantity;
  double get mrpSubtotal => (product.mrp > 0 ? product.mrp : product.salePrice) * quantity;

  double get addOnsTotal {
    double total = 0.0;
    for (var addOn in addOns) {
      total += addOn.total;
    }
    return total;
  }

  double get addOnsMrpTotal {
    double total = 0.0;
    for (var addOn in addOns) {
      total += addOn.mrpTotal;
    }
    return total;
  }

  double get total => subtotal + addOnsTotal + deliveryPrice;
  double get totalMrp => mrpSubtotal + addOnsMrpTotal;
}

class CartProvider extends ChangeNotifier {
  bool _isLoggedIn = false;
  String _userPhone = '';
  String _userName = '';
  String _userEmail = '';

  bool get isLoggedIn => _isLoggedIn;
  String get userPhone => _userPhone;
  String get userName => _userName;
  String get userEmail => _userEmail;

  CartProvider() {
    _loadLoginStatus();
    try {
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          final phone = user.phoneNumber ?? _userPhone;
          if (!_isLoggedIn || (phone.isNotEmpty && _userPhone.isEmpty)) {
            setLoggedIn(
              true,
              phone: phone,
              name: user.displayName ?? _userName,
              email: user.email ?? _userEmail,
            );
          }
        }
      });
    } catch (e) {
      debugPrint('FirebaseAuth authStateChanges listener warning: $e');
    }
  }

  Future<void> _loadLoginStatus() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final firebaseUser = FirebaseAuth.instance.currentUser;
      final savedLoggedIn = prefs.getBool('is_logged_in') ?? false;
      _userPhone = prefs.getString('user_phone') ?? (firebaseUser?.phoneNumber ?? '');
      _userName = prefs.getString('user_name') ?? (firebaseUser?.displayName ?? '');
      _userEmail = prefs.getString('user_email') ?? (firebaseUser?.email ?? '');

      _isLoggedIn = savedLoggedIn || firebaseUser != null || _userPhone.isNotEmpty;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading login status in CartProvider: $e');
    }
  }

  void setLoggedIn(bool value, {String? phone, String? name, String? email}) async {
    _isLoggedIn = value;
    if (phone != null && phone.isNotEmpty) _userPhone = phone;
    if (name != null && name.isNotEmpty) _userName = name;
    if (email != null && email.isNotEmpty) _userEmail = email;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('is_logged_in', value);
      if (phone != null && phone.isNotEmpty) await prefs.setString('user_phone', phone);
      if (name != null && name.isNotEmpty) await prefs.setString('user_name', name);
      if (email != null && email.isNotEmpty) await prefs.setString('user_email', email);
      if (!value) {
        _userPhone = '';
        _userName = '';
        _userEmail = '';
      }
    } catch (e) {
      debugPrint('Error saving login status in CartProvider: $e');
    }
  }

  Future<void> logout() async {
    _isLoggedIn = false;
    _userPhone = '';
    _userName = '';
    _userEmail = '';
    notifyListeners();
    try {
      await FirebaseAuth.instance.signOut();
    } catch (e) {
      debugPrint('Error signing out of FirebaseAuth: $e');
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('is_logged_in');
      await prefs.remove('user_phone');
      await prefs.remove('user_name');
      await prefs.remove('user_email');
      await prefs.remove('auth_token');
    } catch (e) {
      debugPrint('Error clearing SharedPreferences in logout: $e');
    }
  }

  final List<CartItem> _items = [];
  String _giftMessage = '';
  String _recipientName = '';
  String _recipientPhone = '';
  String _deliveryAddress = '';
  double? _deliveryLatitude;
  double? _deliveryLongitude;
  String _selectedPincode = '';
  String _selectedCity = '';

  double? get deliveryLatitude => _deliveryLatitude;
  double? get deliveryLongitude => _deliveryLongitude;

  // Greeting Card properties
  String? _selectedCardName;
  double _selectedCardPrice = 0.0;
  String? _selectedCardImage;
  String _selectedCardMessage = '';
  bool _sendAnonymously = false;
  bool _sendBlankCard = false;

  // Coupon Code properties
  String? _appliedCouponCode;
  double _couponDiscount = 0.0;

  List<CartItem> get items => _items;

  int get itemCount {
    int total = 0;
    for (var item in _items) {
      total += item.quantity;
      for (var addOn in item.addOns) {
        total += addOn.quantity;
      }
    }
    return total;
  }
  String get giftMessage => _giftMessage;
  String get recipientName => _recipientName;
  String get recipientPhone => _recipientPhone;
  String get deliveryAddress => _deliveryAddress;
  String get selectedPincode => _selectedPincode;
  String get selectedCity => _selectedCity;

  String? get selectedCardName => _selectedCardName;
  double get selectedCardPrice => _selectedCardPrice;
  String? get selectedCardImage => _selectedCardImage;
  String get selectedCardMessage => _selectedCardMessage;
  bool get sendAnonymously => _sendAnonymously;
  bool get sendBlankCard => _sendBlankCard;

  String? get appliedCouponCode => _appliedCouponCode;
  double get couponDiscount => _couponDiscount;

  void applyCoupon(String code, double discount) {
    _appliedCouponCode = code.trim().toUpperCase();
    _couponDiscount = discount;
    notifyListeners();
  }

  void removeCoupon() {
    _appliedCouponCode = null;
    _couponDiscount = 0.0;
    notifyListeners();
  }

  void setPincode(String pin) {
    _selectedPincode = pin;
    notifyListeners();
  }

  void setSelectedCity(String city) {
    _selectedCity = city;
    notifyListeners();
  }

  void updateGiftMessage(String message) {
    _giftMessage = message;
    _selectedCardMessage = message;
    notifyListeners();
  }

  void selectGreetingCard({
    required String name,
    required double price,
    String? imageUrl,
    String message = '',
    bool anonymous = false,
    bool blank = false,
  }) {
    _selectedCardName = name;
    _selectedCardPrice = price;
    _selectedCardImage = imageUrl;
    _selectedCardMessage = message;
    _sendAnonymously = anonymous;
    _sendBlankCard = blank;
    _giftMessage = message;
    notifyListeners();
  }

  void removeGreetingCard() {
    _selectedCardName = null;
    _selectedCardPrice = 0.0;
    _selectedCardImage = null;
    _selectedCardMessage = '';
    _sendAnonymously = false;
    _sendBlankCard = false;
    _giftMessage = '';
    notifyListeners();
  }

  void updateDeliveryDetails({
    required String name,
    required String phone,
    required String address,
    double? latitude,
    double? longitude,
  }) {
    _recipientName = name;
    _recipientPhone = phone;
    _deliveryAddress = address;
    _deliveryLatitude = latitude;
    _deliveryLongitude = longitude;
    notifyListeners();
  }

  int getQuantityInCart(String productId) {
    int total = 0;
    for (var item in _items) {
      if (item.product.id == productId) {
        total += item.quantity;
      }
      for (var addOn in item.addOns) {
        if (addOn.product.id == productId) {
          total += addOn.quantity;
        }
      }
    }
    return total;
  }

  int getRemainingStock(Product product) {
    if (product.stock <= 0) return 0;
    final int inCart = getQuantityInCart(product.id);
    return (product.stock.toInt() - inCart).clamp(0, product.stock.toInt());
  }

  bool canAddMore(Product product) {
    if (product.stock <= 0) return false;
    return getQuantityInCart(product.id) < product.stock.toInt();
  }

  void addItem({
    required Product product,
    int quantity = 1,
    List<CartAddOn>? addOns,
    DateTime? deliveryDate,
    String? deliverySlot,
    double deliveryPrice = 0.0,
  }) {
    final int maxStock = product.stock > 0 ? product.stock.toInt() : 999999;
    final int inCart = getQuantityInCart(product.id);
    final int maxAllowedToAdd = (maxStock - inCart).clamp(0, maxStock);

    if (maxAllowedToAdd <= 0 && product.stock > 0) {
      return; // Reached maximum stock limit
    }

    final int actualQtyToAdd = product.stock > 0 ? quantity.clamp(1, maxAllowedToAdd) : quantity;

    // Check if the exact product with same date/slot already exists in cart.
    // If so, increment quantity.
    int index = _items.indexWhere((item) =>
        item.product.id == product.id &&
        item.deliverySlot == deliverySlot &&
        item.deliveryDate?.day == deliveryDate?.day &&
        item.deliveryDate?.month == deliveryDate?.month);

    if (index >= 0) {
      _items[index].quantity += actualQtyToAdd;
      // Add any new add-ons that aren't already added or update count
      if (addOns != null) {
        for (var addOn in addOns) {
          final int addOnMaxStock = addOn.product.stock > 0 ? addOn.product.stock.toInt() : 999999;
          int addOnIndex = _items[index].addOns.indexWhere((existing) => existing.product.id == addOn.product.id);
          if (addOnIndex >= 0) {
            final int curQty = _items[index].addOns[addOnIndex].quantity;
            final int addQty = (addOnMaxStock - curQty).clamp(0, addOn.quantity);
            _items[index].addOns[addOnIndex].quantity += addQty;
          } else {
            final int initQty = addOn.quantity.clamp(1, addOnMaxStock);
            _items[index].addOns.add(CartAddOn(product: addOn.product, quantity: initQty));
          }
        }
      }
    } else {
      _items.add(CartItem(
        product: product,
        quantity: actualQtyToAdd,
        addOns: addOns,
        deliveryDate: deliveryDate,
        deliverySlot: deliverySlot,
        deliveryPrice: deliveryPrice,
      ));
    }
    notifyListeners();
  }

  void removeItem(int index) {
    if (index >= 0 && index < _items.length) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void removeProductById(String productId) {
    int index = _items.indexWhere((item) => item.product.id == productId);
    if (index >= 0) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void updateQuantity(int index, int newQuantity) {
    if (index >= 0 && index < _items.length && newQuantity > 0) {
      final maxStock = _items[index].product.stock > 0 ? _items[index].product.stock.toInt() : 999999;
      _items[index].quantity = newQuantity.clamp(1, maxStock);
      notifyListeners();
    }
  }

  void updateQuantityByProductId(String productId, int newQuantity) {
    int index = _items.indexWhere((item) => item.product.id == productId);
    if (index >= 0 && newQuantity > 0) {
      final maxStock = _items[index].product.stock > 0 ? _items[index].product.stock.toInt() : 999999;
      _items[index].quantity = newQuantity.clamp(1, maxStock);
      notifyListeners();
    } else if (index >= 0 && newQuantity <= 0) {
      _items.removeAt(index);
      notifyListeners();
    }
  }

  void updateCakeMessage(int index, String message) {
    if (index >= 0 && index < _items.length) {
      _items[index].cakeMessage = message;
      notifyListeners();
    }
  }

  void updateDeliverySlot({
    required int index,
    required DateTime date,
    required String slot,
    required double price,
  }) {
    if (index >= 0 && index < _items.length) {
      _items[index].deliveryDate = date;
      _items[index].deliverySlot = slot;
      _items[index].deliveryPrice = price;
      notifyListeners();
    }
  }

  void addAddOnToItem(int itemIndex, Product addOn) {
    if (itemIndex >= 0 && itemIndex < _items.length) {
      int addOnIndex = _items[itemIndex].addOns.indexWhere((existing) => existing.product.id == addOn.id);
      final int addOnMaxStock = addOn.stock > 0 ? addOn.stock.toInt() : 999999;
      if (addOnIndex >= 0) {
        if (_items[itemIndex].addOns[addOnIndex].quantity < addOnMaxStock) {
          _items[itemIndex].addOns[addOnIndex].quantity++;
          notifyListeners();
        }
      } else {
        if (addOnMaxStock > 0) {
          _items[itemIndex].addOns.add(CartAddOn(product: addOn, quantity: 1));
          notifyListeners();
        }
      }
    }
  }

  void removeAddOnFromItem(int itemIndex, String addOnId) {
    if (itemIndex >= 0 && itemIndex < _items.length) {
      _items[itemIndex].addOns.removeWhere((addOn) => addOn.product.id == addOnId);
      notifyListeners();
    }
  }

  void updateAddOnQuantity(int itemIndex, String addOnId, int newQty) {
    if (itemIndex >= 0 && itemIndex < _items.length) {
      int addOnIndex = _items[itemIndex].addOns.indexWhere((existing) => existing.product.id == addOnId);
      if (addOnIndex >= 0) {
        if (newQty <= 0) {
          _items[itemIndex].addOns.removeAt(addOnIndex);
        } else {
          final addOnProd = _items[itemIndex].addOns[addOnIndex].product;
          final maxStock = addOnProd.stock > 0 ? addOnProd.stock.toInt() : 999999;
          _items[itemIndex].addOns[addOnIndex].quantity = newQty.clamp(1, maxStock);
        }
        notifyListeners();
      }
    }
  }

  double get itemsSubtotal {
    double total = 0.0;
    for (var item in _items) {
      total += item.subtotal;
    }
    return total;
  }

  double get itemsMrpSubtotal {
    double total = 0.0;
    for (var item in _items) {
      total += item.mrpSubtotal;
    }
    return total;
  }

  double get addOnsSubtotal {
    double total = 0.0;
    for (var item in _items) {
      total += item.addOnsTotal;
    }
    return total;
  }

  double get addOnsMrpSubtotal {
    double total = 0.0;
    for (var item in _items) {
      total += item.addOnsMrpTotal;
    }
    return total;
  }

  double get totalMrp => itemsMrpSubtotal + addOnsMrpSubtotal + _selectedCardPrice;

  double get deliveryTotal {
    if (_items.isEmpty) return 0.0;
    double maxDelivery = 0.0;
    for (var item in _items) {
      if (item.deliveryPrice > maxDelivery) {
        maxDelivery = item.deliveryPrice;
      }
    }
    return maxDelivery;
  }

  double get grandTotal {
    final rawTotal = itemsSubtotal + addOnsSubtotal + deliveryTotal + _selectedCardPrice - _couponDiscount;
    return rawTotal < 0 ? 0.0 : rawTotal;
  }

  void clearCart() {
    _items.clear();
    _giftMessage = '';
    _recipientName = '';
    _recipientPhone = '';
    _deliveryAddress = '';
    _selectedPincode = '';
    _selectedCity = '';
    _selectedCardName = null;
    _selectedCardPrice = 0.0;
    _selectedCardImage = null;
    _selectedCardMessage = '';
    _sendAnonymously = false;
    _sendBlankCard = false;
    _appliedCouponCode = null;
    _couponDiscount = 0.0;
    notifyListeners();
  }
}
