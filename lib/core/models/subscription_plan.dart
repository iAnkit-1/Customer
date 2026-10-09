import '../services/api_service.dart';

class FlowerVariety {
  final String id;
  final String name;
  final String description;
  final List<String> images;

  FlowerVariety({
    required this.id,
    required this.name,
    this.description = '',
    this.images = const [],
  });

  factory FlowerVariety.fromJson(Map<String, dynamic> json) {
    List<String> parsedImages = [];
    if (json['images'] is List) {
      parsedImages = (json['images'] as List)
          .map((e) => ApiService.resolveImageUrl(e.toString()))
          .where((e) => e.isNotEmpty)
          .toList();
    }

    return FlowerVariety(
      id: json['id']?.toString() ?? UniqueKeyGen.nextId(),
      name: json['name']?.toString() ?? 'Seasonal Fresh Variety',
      description: json['description']?.toString() ?? '',
      images: parsedImages,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'images': images,
    };
  }
}

class SubscriptionPlan {
  final String id;
  final String title;
  final String description;
  final String duration;
  final int daysCount;
  final double mrp;
  final double salePrice;
  final String thumbnailUrl;
  final List<String> images;
  final List<FlowerVariety> flowerVarieties;
  final List<String> deliveryTimeSlots;
  final bool isActive;
  final String? badge;
  final String? badgeColor;
  final String? createdAt;
  final String? updatedAt;

  SubscriptionPlan({
    required this.id,
    required this.title,
    required this.description,
    required this.duration,
    required this.daysCount,
    required this.mrp,
    required this.salePrice,
    required this.thumbnailUrl,
    this.images = const [],
    this.flowerVarieties = const [],
    this.deliveryTimeSlots = const [
      'Morning (6:00 AM – 8:00 AM Puja)',
      'Evening (5:00 PM – 7:00 PM)',
    ],
    this.isActive = true,
    this.badge,
    this.badgeColor,
    this.createdAt,
    this.updatedAt,
  });

  double get sellingPrice => salePrice;
  String get thumbnail => thumbnailUrl;

  factory SubscriptionPlan.fromJson(Map<String, dynamic> json) {
    final rawImages = json['images'] is List ? (json['images'] as List) : [];
    final parsedImages = rawImages
        .map((e) => ApiService.resolveImageUrl(e.toString()))
        .where((e) => e.isNotEmpty)
        .toList();

    final rawVarieties = json['flowerVarieties'] is List
        ? (json['flowerVarieties'] as List)
        : [];
    final parsedVarieties = rawVarieties
        .map((e) => FlowerVariety.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();

    final rawSlots = json['deliveryTimeSlots'] is List
        ? (json['deliveryTimeSlots'] as List).map((s) => s.toString()).toList()
        : [
            'Morning (6:00 AM – 8:00 AM Puja)',
            'Evening (5:00 PM – 7:00 PM)',
          ];

    final rawThumb = json['thumbnailUrl']?.toString() ?? json['thumbnail']?.toString() ?? '';
    final thumb = ApiService.resolveImageUrl(rawThumb);

    final rawPrice = json['salePrice'] ?? json['sellingPrice'] ?? json['price'] ?? 0;
    final rawMrp = json['mrp'] ?? rawPrice;

    return SubscriptionPlan(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString() ?? '',
      duration: json['duration']?.toString() ?? '${json['daysCount'] ?? 30} Days',
      daysCount: int.tryParse(json['daysCount']?.toString() ?? '30') ?? 30,
      mrp: double.tryParse(rawMrp.toString()) ?? 0.0,
      salePrice: double.tryParse(rawPrice.toString()) ?? 0.0,
      thumbnailUrl: thumb.isNotEmpty ? thumb : (parsedImages.isNotEmpty ? parsedImages.first : ''),
      images: parsedImages,
      flowerVarieties: parsedVarieties,
      deliveryTimeSlots: rawSlots,
      isActive: json['isActive'] != false,
      badge: json['badge']?.toString(),
      badgeColor: json['badgeColor']?.toString(),
      createdAt: json['createdAt']?.toString(),
      updatedAt: json['updatedAt']?.toString(),
    );
  }

  int get discountPercent {
    if (mrp > salePrice && mrp > 0) {
      return (((mrp - salePrice) / mrp) * 100).round();
    }
    return 0;
  }

  List<String> get allGalleryImages {
    final list = <String>[];
    if (thumbnailUrl.isNotEmpty) list.add(thumbnailUrl);
    for (final img in images) {
      if (img.isNotEmpty && !list.contains(img)) {
        list.add(img);
      }
    }
    return list;
  }
}

class UniqueKeyGen {
  static int _c = 0;
  static String nextId() => '${DateTime.now().millisecondsSinceEpoch}_${_c++}';
}
