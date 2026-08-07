import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class MapSelectionResult {
  final String houseNo;
  final String city;
  final String district;
  final String state;
  final String pincode;
  final double latitude;
  final double longitude;

  MapSelectionResult({
    required this.houseNo,
    required this.city,
    required this.district,
    required this.state,
    required this.pincode,
    required this.latitude,
    required this.longitude,
  });
}

class MapPresetPlace {
  final String name;
  final double latitude;
  final double longitude;
  final String houseNo;
  final String city;
  final String district;
  final String state;
  final String pincode;

  MapPresetPlace({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.houseNo,
    required this.city,
    required this.district,
    required this.state,
    required this.pincode,
  });
}

class LocationMapPicker extends StatefulWidget {
  const LocationMapPicker({super.key});

  @override
  State<LocationMapPicker> createState() => _LocationMapPickerState();
}

class _LocationMapPickerState extends State<LocationMapPicker> {
  final TransformationController _transformationController = TransformationController();
  final double _canvasSize = 1200.0;
  
  // Reference places across India
  final List<MapPresetPlace> _presetPlaces = [
    MapPresetPlace(
      name: 'Connaught Place, New Delhi',
      latitude: 28.6304,
      longitude: 77.2177,
      houseNo: 'Flat 12-B, Block C, Connaught Place',
      city: 'New Delhi',
      district: 'New Delhi',
      state: 'Delhi',
      pincode: '110001',
    ),
    MapPresetPlace(
      name: 'Sector 17 Plaza, Chandigarh',
      latitude: 30.7415,
      longitude: 76.7825,
      houseNo: 'Showroom 45-46, Sector 17-D',
      city: 'Chandigarh',
      district: 'Chandigarh',
      state: 'Chandigarh',
      pincode: '160017',
    ),
    MapPresetPlace(
      name: 'Dadar West, Mumbai',
      latitude: 19.0178,
      longitude: 72.8478,
      houseNo: 'House No. 125, Gokhale Road, Dadar West',
      city: 'Mumbai',
      district: 'Mumbai',
      state: 'Maharashtra',
      pincode: '400028',
    ),
    MapPresetPlace(
      name: 'Indiranagar, Bengaluru',
      latitude: 12.9719,
      longitude: 77.6412,
      houseNo: 'Plot No. 512, 100 Feet Road, Indiranagar',
      city: 'Bengaluru',
      district: 'Bengaluru',
      state: 'Karnataka',
      pincode: '560038',
    ),
    MapPresetPlace(
      name: 'Salt Lake Sector V, Kolkata',
      latitude: 22.5804,
      longitude: 88.4177,
      houseNo: 'Block GP, Sector V, Salt Lake',
      city: 'Kolkata',
      district: 'North 24 Parganas',
      state: 'West Bengal',
      pincode: '700091',
    ),
  ];

  late MapPresetPlace _currentResolvedPlace;
  double _currentLat = 28.6304;
  double _currentLng = 77.2177;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _currentResolvedPlace = _presetPlaces[0];
    
    // Initial centering of the map
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _centerOnPlace(_presetPlaces[0]);
    });

    _transformationController.addListener(_onMapTransform);
  }

  @override
  void dispose() {
    _transformationController.removeListener(_onMapTransform);
    _transformationController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // Convert transformation matrix offset back to Lat/Lng
  void _onMapTransform() {
    final matrix = _transformationController.value;
    final scale = matrix.row0.x;
    final translationX = matrix.row0.w;
    final translationY = matrix.row1.w;

    // Viewport center
    final size = MediaQuery.of(context).size;
    final viewportHeight = size.height * 0.6; // Map viewport height
    final viewportWidth = size.width;

    // Canvas center under the pin
    final canvasCenterX = (viewportWidth / 2 - translationX) / scale;
    final canvasCenterY = (viewportHeight / 2 - translationY) / scale;

    // Convert canvas coordinates to Lat/Lng
    // Center of canvas (600, 600) represents geographic center of reference (21.0, 78.0)
    final double lat = 21.0 - (canvasCenterY - (_canvasSize / 2)) / 30.0;
    final double lng = 78.0 + (canvasCenterX - (_canvasSize / 2)) / 30.0;

    // Find the closest preset place to mock address resolution
    MapPresetPlace closest = _presetPlaces[0];
    double minDistance = double.infinity;

    for (var place in _presetPlaces) {
      double dist = sqrt(pow(place.latitude - lat, 2) + pow(place.longitude - lng, 2));
      if (dist < minDistance) {
        minDistance = dist;
        closest = place;
      }
    }

    setState(() {
      _currentLat = lat;
      _currentLng = lng;
      _currentResolvedPlace = closest;
    });
  }

  // Animate map translation to focus on a particular place
  void _centerOnPlace(MapPresetPlace place) {
    final size = MediaQuery.of(context).size;
    final viewportHeight = size.height * 0.6;
    final viewportWidth = size.width;

    // Convert Lat/Lng to canvas coordinates
    final canvasCenterX = (_canvasSize / 2) + (place.longitude - 78.0) * 30.0;
    final canvasCenterY = (_canvasSize / 2) - (place.latitude - 21.0) * 30.0;

    final double x = viewportWidth / 2 - canvasCenterX;
    final double y = viewportHeight / 2 - canvasCenterY;

    setState(() {
      _transformationController.value = Matrix4.identity()
        ..translate(x, y);
    });
  }

  void _onSearchSubmitted(String query) {
    final cleanQuery = query.trim().toLowerCase();
    if (cleanQuery.isEmpty) return;

    // Find closest match in presets
    MapPresetPlace? match;
    for (var place in _presetPlaces) {
      if (place.name.toLowerCase().contains(cleanQuery) ||
          place.city.toLowerCase().contains(cleanQuery) ||
          place.state.toLowerCase().contains(cleanQuery)) {
        match = place;
        break;
      }
    }

    if (match != null) {
      _centerOnPlace(match);
      _searchController.text = match.name;
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Location not found in presets. Try "Mumbai", "Delhi", "Bengaluru", "Kolkata", or "Chandigarh"'),
          duration: Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final viewportHeight = size.height * 0.55;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        title: Text(
          'Choose Location on Map',
          style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 15),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Search Bar at Top
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Row(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12.0),
                    child: Icon(Icons.search, color: Colors.grey),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      style: GoogleFonts.inter(fontSize: 13),
                      onSubmitted: _onSearchSubmitted,
                      decoration: const InputDecoration(
                        hintText: 'Search: "Chandigarh", "Mumbai", "Delhi", "Bengaluru"...',
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Panning/Zooming Area with Floating PIN
          Expanded(
            child: Stack(
              children: [
                // Interactive Vector Canvas
                InteractiveViewer(
                  transformationController: _transformationController,
                  minScale: 0.5,
                  maxScale: 3.0,
                  boundaryMargin: const EdgeInsets.all(100),
                  child: Container(
                    width: _canvasSize,
                    height: _canvasSize,
                    color: const Color(0xFFFAF6F0), // Theme warm cream background
                    child: CustomPaint(
                      painter: _MapPainter(presetPlaces: _presetPlaces, canvasSize: _canvasSize),
                    ),
                  ),
                ),

                // Floating Pin in direct center of viewport
                Align(
                  alignment: Alignment.center,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: 35.0), // Pin tip alignment offset
                    child: Icon(
                      Icons.location_on,
                      size: 44,
                      color: AppTheme.errorColor,
                    ),
                  ),
                ),

                // Small center point helper to align map exactly
                Align(
                  alignment: Alignment.center,
                  child: Container(
                    width: 4,
                    height: 4,
                    decoration: const BoxDecoration(
                      color: Colors.black,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Address & Confirmation Bottom Sheet
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(color: Colors.black.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, -2)),
              ],
              borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.location_city, color: AppTheme.primaryColor, size: 22),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _currentResolvedPlace.name,
                            style: GoogleFonts.inter(fontWeight: FontWeight.bold, fontSize: 13.5, color: Colors.black87),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Coords: ${_currentLat.toStringAsFixed(4)}° N, ${_currentLng.toStringAsFixed(4)}° E',
                            style: GoogleFonts.inter(fontSize: 11, color: Colors.grey.shade500),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            _currentResolvedPlace.city + ', ' + _currentResolvedPlace.state + ' - ' + _currentResolvedPlace.pincode,
                            style: GoogleFonts.inter(fontSize: 12.5, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () {
                      final result = MapSelectionResult(
                        houseNo: _currentResolvedPlace.houseNo,
                        city: _currentResolvedPlace.city,
                        district: _currentResolvedPlace.district,
                        state: _currentResolvedPlace.state,
                        pincode: _currentResolvedPlace.pincode,
                        latitude: _currentLat,
                        longitude: _currentLng,
                      );
                      Navigator.pop(context, result);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.errorColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      'CONFIRM LOCATION',
                      style: GoogleFonts.inter(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 13),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Custom Painter to draw a clean vector street grid, parks, river, and labels
class _MapPainter extends CustomPainter {
  final List<MapPresetPlace> presetPlaces;
  final double canvasSize;

  _MapPainter({required this.presetPlaces, required this.canvasSize});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = true;

    // Draw stylized green spaces / parks
    paint.color = const Color(0xFFE8F5E9); // Light green
    canvas.drawRect(Rect.fromLTWH(100, 150, 200, 150), paint);
    canvas.drawRect(Rect.fromLTWH(800, 200, 150, 200), paint);
    canvas.drawRect(Rect.fromLTWH(400, 850, 300, 180), paint);

    // Draw a curved blue river
    paint.color = const Color(0xFFBBDEFB); // Light blue
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 35.0;
    
    final path = Path();
    path.moveTo(0, canvasSize * 0.7);
    path.cubicTo(
      canvasSize * 0.3, canvasSize * 0.6,
      canvasSize * 0.5, canvasSize * 0.9,
      canvasSize, canvasSize * 0.4,
    );
    canvas.drawPath(path, paint);

    // Draw main arterial roads
    paint.color = Colors.white;
    paint.strokeWidth = 14.0;
    paint.style = PaintingStyle.stroke;

    // Grid streets lines
    for (double i = 100; i < canvasSize; i += 200) {
      canvas.drawLine(Offset(i, 0), Offset(i, canvasSize), paint);
      canvas.drawLine(Offset(0, i), Offset(canvasSize, i), paint);
    }

    // Draw diagonal highway
    paint.strokeWidth = 18.0;
    canvas.drawLine(Offset(0, 0), Offset(canvasSize, canvasSize), paint);

    // Draw building blocks / outlines
    paint.color = const Color(0xFFEEEEEE);
    paint.style = PaintingStyle.fill;
    
    // Draw some random building rectangles inside grid compartments
    for (double x = 130; x < canvasSize; x += 200) {
      for (double y = 30; y < canvasSize; y += 200) {
        if ((x - 130) % 400 == 0 && (y - 30) % 400 == 0) {
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, 60, 45), const Radius.circular(4)), paint);
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 70, y + 10, 50, 45), const Radius.circular(4)), paint);
        }
      }
    }

    // Draw place dots & labels
    paint.color = AppTheme.primaryColor.withOpacity(0.6);
    paint.style = PaintingStyle.fill;

    for (var place in presetPlaces) {
      // Map place lat/lng back to canvas x/y
      final double x = (canvasSize / 2) + (place.longitude - 78.0) * 30.0;
      final double y = (canvasSize / 2) - (place.latitude - 21.0) * 30.0;

      canvas.drawCircle(Offset(x, y), 8, paint);
      
      // Draw place text label
      final textSpan = TextSpan(
        text: place.name.split(',')[0],
        style: GoogleFonts.inter(
          color: Colors.black87,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          backgroundColor: Colors.white.withOpacity(0.85),
        ),
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(x - textPainter.width / 2, y + 12));
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
