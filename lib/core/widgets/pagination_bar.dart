import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

class PaginationBar extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final int totalItems;
  final int pageSize;
  final ValueChanged<int> onPageChanged;
  final bool isLoading;

  const PaginationBar({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.totalItems,
    this.pageSize = 10,
    required this.onPageChanged,
    this.isLoading = false,
  });

  List<dynamic> _generatePageNumbers() {
    final List<dynamic> pages = [];
    const maxVisible = 5;

    if (totalPages <= maxVisible) {
      for (int i = 1; i <= totalPages; i++) {
        pages.add(i);
      }
    } else {
      if (currentPage <= 3) {
        pages.addAll([1, 2, 3, 4, '...', totalPages]);
      } else if (currentPage >= totalPages - 2) {
        pages.addAll([1, '...', totalPages - 3, totalPages - 2, totalPages - 1, totalPages]);
      } else {
        pages.addAll([1, '...', currentPage - 1, currentPage, currentPage + 1, '...', totalPages]);
      }
    }
    return pages;
  }

  @override
  Widget build(BuildContext context) {
    if (totalItems <= 0 && totalPages <= 1) {
      return const SizedBox.shrink();
    }

    final startItem = totalItems == 0 ? 0 : ((currentPage - 1) * pageSize + 1);
    final endItem = (currentPage * pageSize).clamp(0, totalItems);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEEEEEE)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Summary text: "Showing 1 to 10 of 28 orders"
          if (totalItems > 0)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                'Showing $startItem–$endItem of $totalItems orders  •  Page $currentPage of $totalPages',
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey.shade600,
                ),
              ),
            ),

          // Pagination buttons row: <<  <  [1] [2] [3]  >  >>
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // << First Page
                _buildNavButton(
                  icon: Icons.keyboard_double_arrow_left_rounded,
                  tooltip: 'First Page',
                  enabled: currentPage > 1 && !isLoading,
                  onTap: () => onPageChanged(1),
                ),
                const SizedBox(width: 4),

                // < Previous Page
                _buildNavButton(
                  icon: Icons.chevron_left_rounded,
                  tooltip: 'Previous Page',
                  enabled: currentPage > 1 && !isLoading,
                  onTap: () => onPageChanged(currentPage - 1),
                ),
                const SizedBox(width: 4),

                // Page Number Buttons
                ..._generatePageNumbers().map((pageItem) {
                  if (pageItem == '...') {
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        '...',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }

                  final int pageNum = pageItem as int;
                  final bool isSelected = pageNum == currentPage;

                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2.5),
                    child: InkWell(
                      onTap: (isSelected || isLoading) ? null : () => onPageChanged(pageNum),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 34),
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? AppTheme.errorColor : const Color(0xFFF9FAFB),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? AppTheme.errorColor : const Color(0xFFE5E7EB),
                          ),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: AppTheme.errorColor.withValues(alpha: 0.25),
                                    blurRadius: 4,
                                    offset: const Offset(0, 2),
                                  )
                                ]
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$pageNum',
                          style: GoogleFonts.inter(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : Colors.grey.shade800,
                          ),
                        ),
                      ),
                    ),
                  );
                }),

                const SizedBox(width: 4),

                // > Next Page
                _buildNavButton(
                  icon: Icons.chevron_right_rounded,
                  tooltip: 'Next Page',
                  enabled: currentPage < totalPages && !isLoading,
                  onTap: () => onPageChanged(currentPage + 1),
                ),
                const SizedBox(width: 4),

                // >> Last Page
                _buildNavButton(
                  icon: Icons.keyboard_double_arrow_right_rounded,
                  tooltip: 'Last Page',
                  enabled: currentPage < totalPages && !isLoading,
                  onTap: () => onPageChanged(totalPages),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavButton({
    required IconData icon,
    required String tooltip,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: enabled ? Colors.white : const Color(0xFFF3F4F6),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: enabled ? const Color(0xFFD1D5DB) : const Color(0xFFE5E7EB),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: enabled ? Colors.grey.shade800 : Colors.grey.shade400,
          ),
        ),
      ),
    );
  }
}
