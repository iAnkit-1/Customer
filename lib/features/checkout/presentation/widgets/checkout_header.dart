import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class CheckoutHeader extends StatelessWidget {
  final int activeStep; // 1, 2, or 3

  const CheckoutHeader({super.key, required this.activeStep});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background line connecting all steps
          Positioned(
            left: 50,
            right: 50,
            top: 14, // Aligned with the center of the step circles
            child: Container(
              height: 1,
              color: const Color(0xFFE0E0E0),
            ),
          ),
          // Foreground progress line showing completion
          Positioned(
            left: 50,
            right: 50,
            top: 14,
            child: LayoutBuilder(
              builder: (context, constraints) {
                double widthFactor = 0.0;
                if (activeStep == 2) widthFactor = 0.5;
                if (activeStep >= 3) widthFactor = 1.0;
                return Align(
                  alignment: Alignment.centerLeft,
                  child: Container(
                    height: 1.5,
                    width: constraints.maxWidth * widthFactor,
                    color: AppTheme.primaryColor,
                  ),
                );
              },
            ),
          ),
          // Steps row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStep(1, 'Delivery Details'),
              _buildStep(2, 'Order Summary'),
              _buildStep(3, 'Payment'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStep(int step, String label) {
    final bool isActive = activeStep == step;
    final bool isCompleted = activeStep > step;
    final Color themeColor = AppTheme.primaryColor;
    const Color inactiveColor = Color(0xFFD2D2D2);

    return SizedBox(
      width: 100, // Fixed width helps distribute space evenly
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isCompleted ? themeColor : Colors.white,
              border: Border.all(
                color: (isActive || isCompleted) ? themeColor : inactiveColor,
                width: 1.5,
              ),
            ),
            child: Center(
              child: isCompleted
                  ? const Icon(Icons.check, color: Colors.white, size: 14)
                  : Text(
                      '$step',
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: isActive ? themeColor : const Color(0xFF757575),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: isActive ? FontWeight.bold : FontWeight.w500,
              color: isActive ? themeColor : const Color(0xFF757575),
            ),
          ),
        ],
      ),
    );
  }
}
