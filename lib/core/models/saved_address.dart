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

  SavedAddress copyWith({
    String? id,
    String? name,
    String? phone,
    String? alternatePhone,
    String? email,
    String? houseNo,
    String? roadName,
    String? city,
    String? district,
    String? state,
    String? pincode,
    String? type,
    double? latitude,
    double? longitude,
    bool? isDefault,
  }) {
    return SavedAddress(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      alternatePhone: alternatePhone ?? this.alternatePhone,
      email: email ?? this.email,
      houseNo: houseNo ?? this.houseNo,
      roadName: roadName ?? this.roadName,
      city: city ?? this.city,
      district: district ?? this.district,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      type: type ?? this.type,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      isDefault: isDefault ?? this.isDefault,
    );
  }
}
