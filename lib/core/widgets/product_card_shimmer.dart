import 'package:flutter/material.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

/// Standalone Animated Shimmer Box (replaces CircularProgressIndicator for images and placeholders)
class ShimmerBox extends StatefulWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxShape shape;

  const ShimmerBox({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
  });

  @override
  State<ShimmerBox> createState() => _ShimmerBoxState();
}

class _ShimmerBoxState extends State<ShimmerBox> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..repeat(min: -1.0, max: 2.0, period: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final gradient = LinearGradient(
          begin: Alignment(_controller.value - 1.0, -0.3),
          end: Alignment(_controller.value + 1.0, 0.3),
          colors: const [
            Color(0xFFEEEEEE),
            Color(0xFFF9F9F9),
            Color(0xFFEEEEEE),
          ],
          stops: const [0.1, 0.5, 0.9],
        );

        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            gradient: gradient,
            shape: widget.shape,
            borderRadius: widget.shape == BoxShape.circle ? null : (widget.borderRadius ?? BorderRadius.circular(8)),
          ),
        );
      },
    );
  }
}

/// Single Animated Shimmer Product Card
class ProductCardShimmer extends StatefulWidget {
  final double? width;
  final double? height;
  final EdgeInsets? margin;
  final bool isGrid;

  const ProductCardShimmer({
    super.key,
    this.width,
    this.height,
    this.margin,
    this.isGrid = false,
  });

  /// Factory helper for horizontal list of shimmer cards (e.g. on HomeScreen)
  static Widget horizontalList({
    int count = 3,
    double height = 265,
    EdgeInsets padding = const EdgeInsets.symmetric(horizontal: 12),
  }) {
    return ProductCardShimmerList(count: count, height: height, padding: padding);
  }

  /// Factory helper for grid of shimmer cards (e.g. on All Gifts / ProductListScreen)
  static Widget grid({
    int count = 6,
    EdgeInsets padding = const EdgeInsets.fromLTRB(10, 12, 10, 20),
    int crossAxisCount = 2,
    double childAspectRatio = 0.65,
    ScrollPhysics physics = const AlwaysScrollableScrollPhysics(),
    bool shrinkWrap = false,
  }) {
    return ProductCardShimmerGrid(
      count: count,
      padding: padding,
      crossAxisCount: crossAxisCount,
      childAspectRatio: childAspectRatio,
      physics: physics,
      shrinkWrap: shrinkWrap,
    );
  }

  @override
  State<ProductCardShimmer> createState() => _ProductCardShimmerState();
}

class _ProductCardShimmerState extends State<ProductCardShimmer> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..repeat(min: -1.0, max: 2.0, period: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shimmerGradient = LinearGradient(
          begin: Alignment(_controller.value - 1.0, -0.3),
          end: Alignment(_controller.value + 1.0, 0.3),
          colors: const [
            Color(0xFFEEEEEE),
            Color(0xFFF9F9F9),
            Color(0xFFEEEEEE),
          ],
          stops: const [0.1, 0.5, 0.9],
        );

        return Container(
          width: widget.width ?? (widget.isGrid ? double.infinity : 175),
          margin: widget.margin ?? (widget.isGrid ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 6, vertical: 4)),
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppTheme.borderColor, width: 1.0),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. Image placeholder matching 1.05 Aspect Ratio
              AspectRatio(
                aspectRatio: 1.05,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: shimmerGradient,
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // 2. Title placeholder bar
              Container(
                height: 13,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: shimmerGradient,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),

              const SizedBox(height: 6),

              // 3. Subtitle / Rating placeholder bar
              Container(
                height: 10,
                width: 90,
                decoration: BoxDecoration(
                  gradient: shimmerGradient,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),

              const SizedBox(height: 10),

              // 4. Price & Action row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    height: 16,
                    width: 60,
                    decoration: BoxDecoration(
                      gradient: shimmerGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Container(
                    height: 24,
                    width: 44,
                    decoration: BoxDecoration(
                      gradient: shimmerGradient,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 6),

              // 5. Bottom badge / delivery tagline
              Container(
                height: 9,
                width: 105,
                decoration: BoxDecoration(
                  gradient: shimmerGradient,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Horizontal List of Shimmer Cards (for Category Rows on Home Screen)
class ProductCardShimmerList extends StatefulWidget {
  final int count;
  final double height;
  final EdgeInsets padding;

  const ProductCardShimmerList({
    super.key,
    this.count = 3,
    this.height = 265,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  @override
  State<ProductCardShimmerList> createState() => _ProductCardShimmerListState();
}

class _ProductCardShimmerListState extends State<ProductCardShimmerList> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..repeat(min: -1.0, max: 2.0, period: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shimmerGradient = LinearGradient(
          begin: Alignment(_controller.value - 1.0, -0.3),
          end: Alignment(_controller.value + 1.0, 0.3),
          colors: const [
            Color(0xFFEEEEEE),
            Color(0xFFF9F9F9),
            Color(0xFFEEEEEE),
          ],
          stops: const [0.1, 0.5, 0.9],
        );

        return SizedBox(
          height: widget.height,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: widget.padding,
            itemCount: widget.count,
            itemBuilder: (context, index) {
              return Container(
                width: 175,
                margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppTheme.borderColor, width: 1.0),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AspectRatio(
                      aspectRatio: 1.05,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: shimmerGradient,
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 13,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: shimmerGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 10,
                      width: 90,
                      decoration: BoxDecoration(
                        gradient: shimmerGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          height: 16,
                          width: 60,
                          decoration: BoxDecoration(
                            gradient: shimmerGradient,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        Container(
                          height: 24,
                          width: 44,
                          decoration: BoxDecoration(
                            gradient: shimmerGradient,
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Container(
                      height: 9,
                      width: 105,
                      decoration: BoxDecoration(
                        gradient: shimmerGradient,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// 2-Column Grid of Shimmer Cards (for All Gifts Screen / Category Grids)
class ProductCardShimmerGrid extends StatefulWidget {
  final int count;
  final EdgeInsets padding;
  final int crossAxisCount;
  final double childAspectRatio;
  final ScrollPhysics physics;
  final bool shrinkWrap;

  const ProductCardShimmerGrid({
    super.key,
    this.count = 6,
    this.padding = const EdgeInsets.fromLTRB(10, 12, 10, 20),
    this.crossAxisCount = 2,
    this.childAspectRatio = 0.65,
    this.physics = const AlwaysScrollableScrollPhysics(),
    this.shrinkWrap = false,
  });

  @override
  State<ProductCardShimmerGrid> createState() => _ProductCardShimmerGridState();
}

class _ProductCardShimmerGridState extends State<ProductCardShimmerGrid> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this)
      ..repeat(min: -1.0, max: 2.0, period: const Duration(milliseconds: 1300));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final shimmerGradient = LinearGradient(
          begin: Alignment(_controller.value - 1.0, -0.3),
          end: Alignment(_controller.value + 1.0, 0.3),
          colors: const [
            Color(0xFFEEEEEE),
            Color(0xFFF9F9F9),
            Color(0xFFEEEEEE),
          ],
          stops: const [0.1, 0.5, 0.9],
        );

        return GridView.builder(
          physics: widget.physics,
          shrinkWrap: widget.shrinkWrap,
          padding: widget.padding,
          itemCount: widget.count,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: widget.crossAxisCount,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: widget.childAspectRatio,
          ),
          itemBuilder: (context, index) {
            return Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderColor, width: 1.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(
                    aspectRatio: 1.05,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: shimmerGradient,
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    height: 13,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: shimmerGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 10,
                    width: 85,
                    decoration: BoxDecoration(
                      gradient: shimmerGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        height: 16,
                        width: 55,
                        decoration: BoxDecoration(
                          gradient: shimmerGradient,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Container(
                        height: 24,
                        width: 44,
                        decoration: BoxDecoration(
                          gradient: shimmerGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    height: 9,
                    width: 100,
                    decoration: BoxDecoration(
                      gradient: shimmerGradient,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
