import '../services/api_service.dart';

class Product {
  final String id;
  final String hsnCode;
  final String barcode;
  final String sku;
  final String title;
  final String description;
  final double mrp;
  final double salePrice;
  final double discountPercentage;
  final double ratings;
  final int reviewsCount;
  final String category; // 'flower', 'hamper', 'cake', 'plants', 'pooja', 'jewellery', etc.
  final String subCategory; // 'bouquet', 'truffle cake', etc.
  final String availability; // 'available', 'out of stock', 'request order'
  final double stock;
  final List<String> tags; // bestseller, featured, same day delivery, Trending, New
  final Map<String, double> addons; // addon_name -> upsell_price
  final List<String> occasions; // Birthday, Anniversary, etc.
  final List<String> images; // image URLs/paths
  final List<Map<String, double>> availableCombos;
  final DateTime? createdAt;

  Product({
    required this.id,
    required this.hsnCode,
    required this.barcode,
    required this.sku,
    required this.title,
    required this.description,
    required this.mrp,
    required this.salePrice,
    required this.discountPercentage,
    required this.ratings,
    required this.reviewsCount,
    required this.category,
    required this.subCategory,
    required this.availability,
    required this.stock,
    required this.tags,
    required this.addons,
    required this.occasions,
    required this.images,
    this.availableCombos = const [],
    this.createdAt,
  });

  factory Product.fromMap(Map<String, dynamic> data, [String documentId = '']) {
    final rawAddons = data['addons'] as Map<String, dynamic>? ?? {};
    final parsedAddons = rawAddons.map((k, v) => MapEntry(k, (v as num? ?? 0).toDouble()));

    final num mrpVal = (data['mrp'] is num) ? (data['mrp'] as num) : (num.tryParse(data['mrp']?.toString() ?? '') ?? (data['originalPrice'] is num ? data['originalPrice'] as num : (num.tryParse(data['originalPrice']?.toString() ?? '') ?? 0)));
    final num saleVal = (data['salePrice'] is num) ? (data['salePrice'] as num) : (num.tryParse(data['salePrice']?.toString() ?? '') ?? (data['price'] is num ? data['price'] as num : (num.tryParse(data['price']?.toString() ?? '') ?? 0)));
    final num discVal = (data['discountPercentage'] is num) ? (data['discountPercentage'] as num) : (num.tryParse(data['discountPercentage']?.toString() ?? '') ?? 0);
    final num ratVal = (data['ratings'] is num) ? (data['ratings'] as num) : (num.tryParse(data['ratings']?.toString() ?? '') ?? (data['rating'] is num ? data['rating'] as num : (num.tryParse(data['rating']?.toString() ?? '') ?? 4.5)));
    final num stockVal = (data['stock'] is num) ? (data['stock'] as num) : (num.tryParse(data['stock']?.toString() ?? '') ?? 0);

    final resolvedId = (data['id'] as String?)?.isNotEmpty == true
        ? data['id'] as String
        : documentId;

    final rawImages = data['images'] as List<dynamic>? ?? (data['imageUrl'] != null ? [data['imageUrl']] : []);
    final List<String> parsedImages = rawImages
        .map((img) => ApiService.resolveImageUrl(img.toString()))
        .where((img) => img.isNotEmpty)
        .toList();

    List<String> parsedTags = [];
    if (data['tags'] is List) {
      parsedTags = (data['tags'] as List).map((t) => t.toString()).toList();
    } else if (data['tags'] is String && (data['tags'] as String).isNotEmpty) {
      parsedTags = (data['tags'] as String).split(',').map((s) => s.trim()).toList();
    }

    final rawCombos = data['availableCombos'] ?? data['available_combos'];
    final List<Map<String, double>> parsedCombos = [];
    if (rawCombos is List) {
      for (final item in rawCombos) {
        if (item is Map) {
          final Map<String, double> entryMap = {};
          item.forEach((k, v) {
            if (k == 'weight' && item.containsKey('price')) {
              entryMap[item['weight'].toString()] = (item['price'] as num? ?? 0).toDouble();
            } else if (k != 'price') {
              entryMap[k.toString()] = (v as num? ?? 0).toDouble();
            }
          });
          if (entryMap.isNotEmpty) {
            parsedCombos.add(entryMap);
          }
        }
      }
    } else if (rawCombos is Map) {
      rawCombos.forEach((k, v) {
        parsedCombos.add({k.toString(): (v as num? ?? 0).toDouble()});
      });
    }

    DateTime? parsedCreatedAt;
    final rawCreatedAt = data['createdAt'];
    if (rawCreatedAt is String && rawCreatedAt.isNotEmpty) {
      parsedCreatedAt = DateTime.tryParse(rawCreatedAt);
    } else if (rawCreatedAt is int) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt);
    } else if (rawCreatedAt is num) {
      parsedCreatedAt = DateTime.fromMillisecondsSinceEpoch(rawCreatedAt.toInt());
    } else if (rawCreatedAt != null) {
      try {
        final dynamic dyn = rawCreatedAt;
        parsedCreatedAt = dyn.toDate?.call() ?? DateTime.tryParse(rawCreatedAt.toString());
      } catch (_) {}
    }

    return Product(
      id: resolvedId,
      hsnCode: (data['hsnCode'] ?? '').toString(),
      barcode: (data['barcode'] ?? '').toString(),
      sku: (data['sku'] ?? '').toString(),
      title: (data['title'] ?? data['name'] ?? '').toString(),
      description: (data['description'] ?? '').toString(),
      mrp: mrpVal.toDouble(),
      salePrice: saleVal > 0 ? saleVal.toDouble() : mrpVal.toDouble(),
      discountPercentage: discVal.toDouble(),
      ratings: ratVal.toDouble(),
      reviewsCount: (data['reviewsCount'] as num? ?? 0).toInt(),
      category: (data['category'] ?? '').toString(),
      subCategory: (data['subCategory'] ?? '').toString(),
      availability: (data['availability'] ?? 'available').toString(),
      stock: stockVal.toDouble(),
      tags: parsedTags,
      addons: parsedAddons,
      occasions: List<String>.from(data['occasions'] ?? []),
      images: parsedImages,
      availableCombos: parsedCombos,
      createdAt: parsedCreatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'hsnCode': hsnCode,
      'barcode': barcode,
      'sku': sku,
      'title': title,
      'description': description,
      'mrp': mrp,
      'salePrice': salePrice,
      'discountPercentage': discountPercentage,
      'ratings': ratings,
      'reviewsCount': reviewsCount,
      'category': category,
      'subCategory': subCategory,
      'availability': availability,
      'stock': stock,
      'tags': tags,
      'addons': addons,
      'occasions': occasions,
      'images': images,
      'availableCombos': availableCombos,
    };
  }

  // Getters for backwards compatibility
  double get price => salePrice;
  double get originalPrice => mrp > 0 ? mrp : salePrice;
  double get rating => ratings;
  String get imageUrl {
    if (images.isNotEmpty) {
      final resolved = ApiService.resolveImageUrl(images[0]);
      if (resolved.isNotEmpty) return resolved;
    }
    return '';
  }
  bool get isSameDayDelivery => tags.any((t) => t.trim().toLowerCase().replaceAll(' ', '') == 'samedaydelivery');
  bool get isFeatured => tags.any((t) {
    final clean = t.trim().toLowerCase().replaceAll(' ', '').replaceAll('_', '').replaceAll('-', '');
    return clean == 'featured' || clean.contains('featured');
  });
  bool get isBestSeller => tags.any((t) {
    final clean = t.trim().toLowerCase().replaceAll(' ', '').replaceAll('_', '').replaceAll('-', '');
    return clean == 'bestseller' || clean == 'bestsellers' || clean.contains('bestseller');
  });
  bool get isPremium => tags.any((t) {
    final clean = t.trim().toLowerCase().replaceAll(' ', '').replaceAll('_', '').replaceAll('-', '');
    return clean == 'premium' || clean == 'luxury' || clean.contains('premium');
  });
  String get deliverySpeedText => isSameDayDelivery ? '60 Min Delivery' : 'Standard Delivery';
  int get discountPercent => discountPercentage.round();
  int get stockCount => stock.toInt();
  bool get isLowStock => stock > 0 && stock < 4 && isAvailableForPurchase;
  bool get isOutOfStock => stock <= 0;

  /// Priority rule: First priority given to 'availability' field ('available', 'out of stock', 'request order').
  /// - If availability is 'out of stock' or 'request order', the product is ALWAYS notify-only (even if stock > 0).
  /// - If availability is 'available' but stock <= 0, the product is notify-only.
  /// - If availability is 'available' and stock > 0, the product is available for direct purchase.
  bool get isNotifyOnly {
    final avail = availability.trim().toLowerCase();
    if (avail == 'out of stock' || avail == 'request order') {
      return true;
    }
    return stock <= 0;
  }

  bool get isAvailableForPurchase {
    final avail = availability.trim().toLowerCase();
    if (avail == 'out of stock' || avail == 'request order') {
      return false;
    }
    return stock > 0;
  }

  List<String> get displayImages {
    if (images.isNotEmpty) {
      final list = images
          .map(ApiService.resolveImageUrl)
          .where((s) => s.isNotEmpty)
          .toList();
      if (list.isNotEmpty) return list;
    }
    return [];
  }
}

/// Kept as empty list for backward compatibility without hardcoded mock entries
const List<Product> mockProducts = [];
