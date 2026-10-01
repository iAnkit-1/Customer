import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:http/http.dart' as http;

class UserLocationData {
  final double latitude;
  final double longitude;
  final String houseNo;
  final String roadName;
  final String pincode;
  final String city;
  final String state;

  UserLocationData({
    required this.latitude,
    required this.longitude,
    required this.houseNo,
    required this.roadName,
    required this.pincode,
    required this.city,
    required this.state,
  });

  String get fullFormattedAddress {
    final parts = <String>[];
    if (houseNo.isNotEmpty) parts.add(houseNo);
    if (roadName.isNotEmpty) parts.add(roadName);
    if (city.isNotEmpty) parts.add(city);
    if (state.isNotEmpty) parts.add(state);
    if (pincode.isNotEmpty) parts.add(pincode);
    return parts.join(', ');
  }
}

class LocationService {
  /// Fetches the user's current GPS position after checking and requesting location permissions.
  static Future<Position> getCurrentLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    // 1. Check whether location services (GPS) are enabled.
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      // Prompt user to open location settings if on mobile
      if (!kIsWeb) {
        await Geolocator.openLocationSettings();
      }
      throw Exception(
        'Location services (GPS) are disabled. Please enable location/GPS on your device.',
      );
    }

    // 2. Check location permission status.
    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception(
          'Location permission was denied. Please allow location access to auto-fill address.',
        );
      }
    }

    // 3. Handle permanently denied permission.
    if (permission == LocationPermission.deniedForever) {
      if (!kIsWeb) {
        await Geolocator.openAppSettings();
      }
      throw Exception(
        'Location permission is permanently denied. Please enable location in your device settings.',
      );
    }

    // 4. Retrieve current high-accuracy position.
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 15),
      ),
    );
  }

  /// Backup/Web Reverse Geocoding API via OpenStreetMap Nominatim
  static Future<UserLocationData?> _fetchReverseGeocodingFallback(
    double latitude,
    double longitude,
  ) async {
    try {
      final url = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$latitude&lon=$longitude',
      );
      final response = await http.get(
        url,
        headers: {'User-Agent': 'Flower StudioApp/1.0'},
      ).timeout(const Duration(seconds: 6));

      if (response.statusCode == 200) {
        final data = json.decode(response.body) as Map<String, dynamic>;
        final address = data['address'] as Map<String, dynamic>? ?? {};

        String houseNo = address['building'] ??
            address['house_number'] ??
            address['amenity'] ??
            address['shop'] ??
            address['suburb'] ??
            '';

        List<String> roadParts = [];
        if (address['road'] != null && address['road'].toString().isNotEmpty) {
          roadParts.add(address['road'].toString());
        }
        if (address['neighbourhood'] != null &&
            address['neighbourhood'].toString().isNotEmpty &&
            !roadParts.contains(address['neighbourhood'])) {
          roadParts.add(address['neighbourhood'].toString());
        }
        if (address['suburb'] != null &&
            address['suburb'].toString().isNotEmpty &&
            !roadParts.contains(address['suburb'])) {
          roadParts.add(address['suburb'].toString());
        }
        if (address['residential'] != null &&
            address['residential'].toString().isNotEmpty &&
            !roadParts.contains(address['residential'])) {
          roadParts.add(address['residential'].toString());
        }

        String roadName = roadParts.join(', ');

        String city = address['city'] ??
            address['town'] ??
            address['village'] ??
            address['county'] ??
            address['state_district'] ??
            '';

        String state = address['state'] ?? '';
        String pincode = address['postcode'] ?? '';

        return UserLocationData(
          latitude: latitude,
          longitude: longitude,
          houseNo: houseNo,
          roadName: roadName,
          pincode: pincode,
          city: city,
          state: state,
        );
      }
    } catch (e) {
      debugPrint('Nominatim geocoding fallback error: $e');
    }
    return null;
  }

  /// Converts Latitude & Longitude into structured Placemark address components.
  static Future<UserLocationData> getStructuredAddressFromCoordinates(
    double latitude,
    double longitude,
  ) async {
    String houseNo = '';
    String roadName = '';
    String pincode = '';
    String city = '';
    String state = '';

    // 1. Try native geocoding package
    try {
      final placemarks = await placemarkFromCoordinates(latitude, longitude);

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;

        houseNo = placemark.name ?? '';

        List<String> areaParts = [];
        if (placemark.street != null &&
            placemark.street!.isNotEmpty &&
            placemark.street != houseNo) {
          areaParts.add(placemark.street!);
        }
        if (placemark.subLocality != null && placemark.subLocality!.isNotEmpty) {
          areaParts.add(placemark.subLocality!);
        }
        if (placemark.thoroughfare != null &&
            placemark.thoroughfare!.isNotEmpty &&
            !areaParts.contains(placemark.thoroughfare)) {
          areaParts.add(placemark.thoroughfare!);
        }

        roadName = areaParts.isNotEmpty ? areaParts.join(', ') : houseNo;

        city = placemark.locality ??
            placemark.subAdministrativeArea ??
            placemark.administrativeArea ??
            '';

        state = placemark.administrativeArea ?? '';
        pincode = placemark.postalCode ?? '';
      }
    } catch (e) {
      debugPrint('Native geocoding notice: $e');
    }

    // 2. If native geocoding returned empty fields or failed (e.g. on Web/emulator), use Nominatim fallback
    if (roadName.isEmpty || city.isEmpty || pincode.isEmpty) {
      final fallbackData = await _fetchReverseGeocodingFallback(latitude, longitude);
      if (fallbackData != null) {
        if (houseNo.isEmpty) houseNo = fallbackData.houseNo;
        if (roadName.isEmpty) roadName = fallbackData.roadName;
        if (city.isEmpty) city = fallbackData.city;
        if (state.isEmpty) state = fallbackData.state;
        if (pincode.isEmpty) pincode = fallbackData.pincode;
      }
    }

    return UserLocationData(
      latitude: latitude,
      longitude: longitude,
      houseNo: houseNo,
      roadName: roadName,
      pincode: pincode,
      city: city,
      state: state,
    );
  }

  /// Combined method: Get GPS position & reverse geocode into structured address.
  static Future<UserLocationData> fetchCurrentLocationAndAddress() async {
    final position = await getCurrentLocation();
    return await getStructuredAddressFromCoordinates(
      position.latitude,
      position.longitude,
    );
  }
}
