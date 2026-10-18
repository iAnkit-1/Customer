import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/utils/auth_guard.dart';
import 'package:flower_studio/features/navigation/presentation/screens/main_navigation_screen.dart';

class ReminderScreen extends StatefulWidget {
  final VoidCallback? onShopRequested;
  final VoidCallback? onHomeRequested;

  const ReminderScreen({super.key, this.onShopRequested, this.onHomeRequested});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _reminders = [];
  StreamSubscription<User?>? _authSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((User? user) {
      if (user == null) {
        if (mounted) {
          setState(() {
            _reminders = [];
            _isLoading = false;
          });
        }
      } else {
        _loadUserReminders();
      }
    });
    _loadUserReminders();
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  Future<void> _loadUserReminders() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
      final String userId = user?.uid ?? '';

      // User must be authenticated to view reminders; clear reminders for unauthenticated sessions
      if ((user == null && !isLoggedIn) || (phone.isEmpty && userId.isEmpty)) {
        if (!mounted) return;
        setState(() {
          _reminders = [];
          _isLoading = false;
        });
        return;
      }

      // Fetch user's reminders array from backend
      List<Map<String, dynamic>> list = await ApiService.fetchUserReminders(phone: phone, userId: userId);

      // Fallback check against user profile's reminders array
      if (list.isEmpty && phone.isNotEmpty) {
        try {
          final profile = await ApiService.getUserProfile(phone);
          if (profile != null && profile['reminders'] is List) {
            final rawReminders = profile['reminders'] as List<dynamic>;
            list = rawReminders
                .whereType<Map<String, dynamic>>()
                .map((r) => Map<String, dynamic>.from(r))
                .toList();
          }
        } catch (_) {}
      }

      if (!mounted) return;

      // Re-check auth state hasn't changed before updating UI
      final currentAuthUser = FirebaseAuth.instance.currentUser;
      if (currentAuthUser == null && !isLoggedIn) {
        setState(() {
          _reminders = [];
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _reminders = list;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onAddReminderPressed() {
    AuthGuard.requireAuth(
      context,
      onAuthenticated: () {
        _showAddReminderBottomSheet();
      },
    );
  }

  void _showAddReminderBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _AddReminderBottomSheet(
        onSaved: () {
          _loadUserReminders();
        },
      ),
    );
  }

  Future<void> _deleteReminder(String reminderId, String note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.delete_outline_rounded, color: Colors.pink, size: 44),
              const SizedBox(height: 12),
              Text(
                'Delete Reminder',
                style: GoogleFonts.inter(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to delete the reminder "$note"?',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: Colors.grey.shade300),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Cancel', style: GoogleFonts.inter(color: Colors.grey.shade700)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.errorColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: Text('Delete', style: GoogleFonts.inter(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      final user = FirebaseAuth.instance.currentUser;
      final prefs = await SharedPreferences.getInstance();
      final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;
      final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
      final String userId = user?.uid ?? '';

      if ((user == null && !isLoggedIn) || (phone.isEmpty && userId.isEmpty)) return;

      final success = await ApiService.deleteReminder(reminderId, phone: phone, userId: userId);
      if (success) {
        setState(() {
          _reminders.removeWhere((r) => r['id'] == reminderId);
        });
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Reminder deleted successfully.', style: GoogleFonts.inter()),
            backgroundColor: Colors.black87,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  IconData _getOccasionIcon(String occasion) {
    switch (occasion.toLowerCase()) {
      case 'birthday':
        return Icons.cake_outlined;
      case 'anniversary':
        return Icons.wine_bar_outlined;
      case 'wedding':
        return Icons.favorite_border_rounded;
      case 'festivals':
      case 'festival':
        return Icons.auto_awesome_outlined;
      default:
        return Icons.star_outline_rounded;
    }
  }

  Color _getOccasionColor(String occasion) {
    switch (occasion.toLowerCase()) {
      case 'birthday':
        return const Color(0xFFE91E63);
      case 'anniversary':
        return const Color(0xFF9C27B0);
      case 'wedding':
        return const Color(0xFFF44336);
      case 'festivals':
      case 'festival':
        return const Color(0xFFFF9800);
      default:
        return const Color(0xFF3F51B5);
    }
  }

  void _handleBack() {
    if (widget.onHomeRequested != null) {
      widget.onHomeRequested!();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.pop(context);
    } else {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const MainNavigationScreen(initialIndex: 0)),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FB),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0.5,
          centerTitle: true,
          automaticallyImplyLeading: true,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.textPrimary),
            onPressed: _handleBack,
          ),
        title: Text(
          'Reminders',
          style: GoogleFonts.inter(
            color: AppTheme.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : RefreshIndicator(
              color: AppTheme.primaryColor,
              onRefresh: _loadUserReminders,
              child: _reminders.isEmpty
                  ? _buildEmptyState()
                  : _buildRemindersList(),
            ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 78.0),
        child: FloatingActionButton(
          onPressed: _onAddReminderPressed,
          backgroundColor: AppTheme.primaryColor,
          elevation: 4,
          shape: const CircleBorder(),
          tooltip: 'Add Reminder',
          child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
        ),
      ),
    ),
  );
}

  Widget _buildEmptyState() {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      children: [
        const SizedBox(height: 20),
        // Empty State Illustration
        Center(
          child: Container(
            constraints: const BoxConstraints(maxHeight: 220, maxWidth: 220),
            child: Image.asset(
              'assets/images/no_reminders.png',
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) => const Icon(
                Icons.notifications_none_rounded,
                size: 100,
                color: Color(0xFF6C63FF),
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),

        // Text Header
        Text(
          'Reminders',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: const Color(0xFF2C2456),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Never miss loved ones\' special days with our reminders, tailor-made offers & personalised gifts',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: Colors.grey.shade600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 36),

        // Add Reminder Button Below Image
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton(
            onPressed: _onAddReminderPressed,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              elevation: 2,
            ),
            child: Text(
              'ADD REMINDER',
              style: GoogleFonts.inter(
                fontWeight: FontWeight.bold,
                fontSize: 14,
                color: Colors.white,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRemindersList() {
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 165),
      itemCount: _reminders.length,
      itemBuilder: (context, index) {
        final reminder = _reminders[index];
        final String id = reminder['id'] ?? '';
        final String note = reminder['note'] ?? 'Special Day';
        final String occasion = reminder['occasion'] ?? 'Special Day';
        final String date = reminder['date'] ?? '';
        final String time = reminder['time'] ?? '';

        final IconData icon = _getOccasionIcon(occasion);
        final Color color = _getOccasionColor(occasion);

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.grey.shade200),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Occasion Icon Badge
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: color, size: 22),
                ),
                const SizedBox(width: 14),

                // Reminder Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        note,
                        style: GoogleFonts.inter(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Occasion Tag
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          occasion,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: color,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Date & Time
                      Row(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 13, color: Colors.grey.shade600),
                          const SizedBox(width: 4),
                          Text(
                            date,
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              color: Colors.grey.shade700,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (time.isNotEmpty) ...[
                            const SizedBox(width: 10),
                            Icon(Icons.access_time_rounded, size: 13, color: Colors.grey.shade600),
                            const SizedBox(width: 4),
                            Text(
                              time,
                              style: GoogleFonts.inter(
                                fontSize: 12,
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Delete Action Button
                IconButton(
                  icon: Icon(Icons.delete_outline_rounded, color: Colors.grey.shade400, size: 20),
                  splashRadius: 20,
                  onPressed: () => _deleteReminder(id, note),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AddReminderBottomSheet extends StatefulWidget {
  final VoidCallback onSaved;

  const _AddReminderBottomSheet({required this.onSaved});

  @override
  State<_AddReminderBottomSheet> createState() => _AddReminderBottomSheetState();
}

class _AddReminderBottomSheetState extends State<_AddReminderBottomSheet> {
  final TextEditingController _noteController = TextEditingController();
  String _selectedOccasion = 'Birthday';
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime = const TimeOfDay(hour: 9, minute: 0);
  bool _isSaving = false;

  final List<Map<String, dynamic>> _occasions = const [
    {'name': 'Birthday', 'icon': Icons.cake_outlined},
    {'name': 'Anniversary', 'icon': Icons.wine_bar_outlined},
    {'name': 'Wedding', 'icon': Icons.favorite_border_rounded},
    {'name': 'Festivals', 'icon': Icons.auto_awesome_outlined},
    {'name': 'Special Day', 'icon': Icons.star_outline_rounded},
  ];

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? now.add(const Duration(days: 1)),
      firstDate: now,
      lastDate: DateTime(now.year + 5),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.errorColor,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? const TimeOfDay(hour: 9, minute: 0),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.errorColor,
              onPrimary: Colors.white,
              onSurface: Colors.black87,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedTime = picked;
      });
    }
  }

  Future<void> _saveReminder() async {
    final note = _noteController.text.trim();
    if (note.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please enter a reminder note or name.', style: GoogleFonts.inter()),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please select a date for your reminder.', style: GoogleFonts.inter()),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    final formattedDate = DateFormat('dd MMM yyyy').format(_selectedDate!);
    final formattedTime = _selectedTime != null
        ? _selectedTime!.format(context)
        : '09:00 AM';

    final user = FirebaseAuth.instance.currentUser;
    final prefs = await SharedPreferences.getInstance();
    final bool isLoggedIn = prefs.getBool('is_logged_in') ?? false;
    final String phone = prefs.getString('user_phone') ?? user?.phoneNumber ?? '';
    final String userId = user?.uid ?? '';

    if ((user == null && !isLoggedIn) || (phone.isEmpty && userId.isEmpty)) {
      setState(() {
        _isSaving = false;
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Please log in to save your reminders.', style: GoogleFonts.inter()),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final res = await ApiService.createReminder(
      note: note,
      occasion: _selectedOccasion,
      date: formattedDate,
      time: formattedTime,
      phone: phone,
      userId: userId,
    );

    if (!mounted) return;

    setState(() {
      _isSaving = false;
    });

    if (res['success'] == true) {
      Navigator.pop(context);
      widget.onSaved();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Reminder saved successfully! ❤️', style: GoogleFonts.inter()),
          backgroundColor: const Color(0xFF2E7D32),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res['message'] ?? 'Failed to save reminder.', style: GoogleFonts.inter()),
          backgroundColor: AppTheme.errorColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final formattedDateText = _selectedDate != null
        ? DateFormat('dd MMM yyyy').format(_selectedDate!)
        : '';
    final formattedTimeText = _selectedTime != null
        ? _selectedTime!.format(context)
        : '09:00 AM';

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Close and Header
              Center(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12.0, bottom: 4),
                  child: GestureDetector(
                    onTap: () => Navigator.pop(context),
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.close_rounded, color: Colors.black87, size: 20),
                    ),
                  ),
                ),
              ),

              // Title Row
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Add New Reminder',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    const Icon(
                      Icons.calendar_month_outlined,
                      color: Color(0xFF7B52AB),
                      size: 24,
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: Color(0xFFEEEEEE)),
              const SizedBox(height: 16),

              // 1. Enter their name(s) / Reminder note
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter their name(s) / Reminder note',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _noteController,
                      style: GoogleFonts.inter(fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'Eg: Mom, Priya\'s Birthday',
                        hintStyle: GoogleFonts.inter(fontSize: 13, color: Colors.grey.shade400),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: Color(0xFF7B52AB), width: 1.5),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 2. Choose Occasion (Horizontally Scrollable)
              Padding(
                padding: const EdgeInsets.only(left: 20),
                child: Text(
                  'Choose Occasion',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _occasions.length,
                  separatorBuilder: (context, index) => const SizedBox(width: 10),
                  itemBuilder: (context, idx) {
                    final item = _occasions[idx];
                    final String name = item['name'];
                    final IconData icon = item['icon'];
                    final isSelected = _selectedOccasion == name;

                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selectedOccasion = name;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFF3E8FF) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected ? const Color(0xFF7B52AB) : Colors.grey.shade300,
                            width: isSelected ? 1.5 : 1.0,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              icon,
                              size: 18,
                              color: isSelected ? const Color(0xFF7B52AB) : Colors.grey.shade700,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              name,
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                color: isSelected ? const Color(0xFF7B52AB) : Colors.black87,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              // 3. Choose Date & Time
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Row(
                  children: [
                    // Date Field
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Choose Date *',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _pickDate,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formattedDateText.isNotEmpty ? formattedDateText : 'Eg: 22 Oct',
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: formattedDateText.isNotEmpty ? Colors.black87 : Colors.grey.shade400,
                                      fontWeight: formattedDateText.isNotEmpty ? FontWeight.w600 : FontWeight.normal,
                                    ),
                                  ),
                                  Icon(Icons.calendar_month_outlined, size: 18, color: Colors.grey.shade600),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Time Field
                    Expanded(
                      flex: 2,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Choose Time *',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _pickTime,
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    formattedTimeText,
                                    style: GoogleFonts.inter(
                                      fontSize: 13,
                                      color: Colors.black87,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Icon(Icons.access_time_rounded, size: 18, color: Colors.grey.shade600),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // SAVE Button
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveReminder,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.errorColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      elevation: 0,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            'SAVE',
                            style: GoogleFonts.inter(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 14,
                              letterSpacing: 0.5,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
