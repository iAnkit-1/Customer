import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/widgets/login_bottom_sheet.dart';

/// Single source of truth helper for authentication verification across UI screens.
class AuthGuard {
  /// Returns `true` if the user is currently authenticated according to [CartProvider].
  static bool isAuthenticated(BuildContext context, {bool listen = false}) {
    return Provider.of<CartProvider>(context, listen: listen).isLoggedIn;
  }

  /// Verifies if the user is logged in before executing [onAuthenticated].
  ///
  /// If the user is authenticated, [onAuthenticated] is called immediately.
  /// If not authenticated, opens the login bottom sheet and invokes [onAuthenticated]
  /// upon successful login.
  static void requireAuth(
    BuildContext context, {
    required VoidCallback onAuthenticated,
  }) {
    final cartProvider = Provider.of<CartProvider>(context, listen: false);
    if (cartProvider.isLoggedIn) {
      onAuthenticated();
    } else {
      showLoginBottomSheet(
        context,
        onLoginSuccess: onAuthenticated,
      );
    }
  }
}
