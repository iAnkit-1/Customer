import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/models/product.dart';
import 'package:flower_studio/core/services/api_service.dart';

class FavoritesProvider extends ChangeNotifier {
  static const String _prefsKeyIds = 'fs_favorite_product_ids';
  static const String _prefsKeyProducts = 'fs_favorite_products_cache';

  final Set<String> _favoriteIds = {};
  final Map<String, Product> _favoriteProductsMap = {};
  final bool _isLoading = false;

  FavoritesProvider() {
    _init();
  }

  bool get isLoading => _isLoading;
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  List<Product> get favorites => _favoriteProductsMap.values.toList().reversed.toList();
  int get count => _favoriteIds.length;

  bool isFavorite(String productId) {
    return _favoriteIds.contains(productId.trim());
  }

  Future<void> _init() async {
    await _loadFromLocal();
    _listenAuthChanges();
    await syncWithBackend();
  }

  void _listenAuthChanges() {
    try {
      FirebaseAuth.instance.authStateChanges().listen((user) {
        if (user != null) {
          syncWithBackend();
        }
      });
    } catch (e) {
      debugPrint('[FavoritesProvider] Auth listener notice: $e');
    }
  }

  Future<void> _loadFromLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIds = prefs.getStringList(_prefsKeyIds) ?? [];
      _favoriteIds.clear();
      _favoriteIds.addAll(savedIds);

      final cachedJson = prefs.getString(_prefsKeyProducts);
      if (cachedJson != null && cachedJson.isNotEmpty) {
        final List<dynamic> decoded = json.decode(cachedJson);
        _favoriteProductsMap.clear();
        for (final item in decoded) {
          if (item is Map<String, dynamic>) {
            try {
              final prod = Product.fromMap(item);
              if (_favoriteIds.contains(prod.id)) {
                _favoriteProductsMap[prod.id] = prod;
              }
            } catch (_) {}
          }
        }
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[FavoritesProvider] Load local favorites notice: $e');
    }
  }

  Future<void> _saveToLocal() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_prefsKeyIds, _favoriteIds.toList());

      final productList = _favoriteProductsMap.values.map((p) => p.toMap()).toList();
      await prefs.setString(_prefsKeyProducts, json.encode(productList));
    } catch (e) {
      debugPrint('[FavoritesProvider] Save local favorites notice: $e');
    }
  }

  /// Syncs favorites with backend API
  Future<void> syncWithBackend() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
      final String userId = user?.uid ?? '';

      if (phone.isEmpty && userId.isEmpty && _favoriteIds.isEmpty) {
        return;
      }

      final res = await ApiService.fetchUserFavorites(phone: phone, userId: userId);
      if (res['success'] == true) {
        final Set<String> remoteIds = res['favoriteIds'] as Set<String>? ?? {};
        final List<Product> remoteProducts = res['products'] as List<Product>? ?? [];

        if (remoteIds.isNotEmpty || remoteProducts.isNotEmpty) {
          _favoriteIds.addAll(remoteIds);
          for (final prod in remoteProducts) {
            _favoriteProductsMap[prod.id] = prod;
            _favoriteIds.add(prod.id);
          }
          await _saveToLocal();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('[FavoritesProvider] syncWithBackend notice: $e');
    }
  }

  /// Toggles favorite status for a given product
  /// Returns `true` if now added, `false` if removed
  Future<bool> toggleFavorite(Product product) async {
    final pid = product.id.trim();
    final bool willBeFavorite = !_favoriteIds.contains(pid);

    if (willBeFavorite) {
      _favoriteIds.add(pid);
      _favoriteProductsMap[pid] = product;
    } else {
      _favoriteIds.remove(pid);
      _favoriteProductsMap.remove(pid);
    }

    notifyListeners();
    await _saveToLocal();

    // Async sync with Backend API & Firestore
    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
      final String userId = user?.uid ?? '';

      ApiService.toggleFavoriteApi(
        productId: pid,
        isFavorite: willBeFavorite,
        product: product,
        phone: phone,
        userId: userId,
      );
    } catch (e) {
      debugPrint('[FavoritesProvider] Background toggle api notice: $e');
    }

    return willBeFavorite;
  }

  /// Remove a favorite by ID
  Future<void> removeFavorite(String productId) async {
    final pid = productId.trim();
    if (_favoriteIds.contains(pid)) {
      _favoriteIds.remove(pid);
      _favoriteProductsMap.remove(pid);
      notifyListeners();
      await _saveToLocal();

      try {
        final user = FirebaseAuth.instance.currentUser;
        final prefs = await SharedPreferences.getInstance();
        final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
        final String userId = user?.uid ?? '';

        ApiService.toggleFavoriteApi(
          productId: pid,
          isFavorite: false,
          phone: phone,
          userId: userId,
        );
      } catch (_) {}
    }
  }

  /// Refreshes all products in favorites from the global product list
  void updateProductCache(List<Product> allProducts) {
    bool changed = false;
    for (final p in allProducts) {
      if (_favoriteIds.contains(p.id)) {
        _favoriteProductsMap[p.id] = p;
        changed = true;
      }
    }
    if (changed) {
      _saveToLocal();
      notifyListeners();
    }
  }
}
