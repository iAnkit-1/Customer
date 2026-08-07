import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/services/api_service.dart';
import 'package:flower_studio/core/theme/app_theme.dart';

void showLoginBottomSheet(
  BuildContext context, {
  required VoidCallback onLoginSuccess,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) {
      return _LoginBottomSheet(
        onLoginSuccess: onLoginSuccess,
      );
    },
  );
}

class _LoginBottomSheet extends StatefulWidget {
  final VoidCallback onLoginSuccess;

  const _LoginBottomSheet({
    required this.onLoginSuccess,
  });

  @override
  State<_LoginBottomSheet> createState() => _LoginBottomSheetState();
}

class _LoginBottomSheetState extends State<_LoginBottomSheet> {
  bool _showOtp = false;
  bool _isLoading = false;
  String? _otpError;

  // Android / iOS
  String? _verificationId;
  int? _resendToken;

  // Flutter Web
  ConfirmationResult? _webConfirmationResult;

  int _resendCountdown = 30;
  Timer? _timer;

  final TextEditingController _phoneController =
      TextEditingController();

  final List<TextEditingController> _otpControllers =
      List.generate(6, (_) => TextEditingController());

  final List<FocusNode> _otpFocusNodes =
      List.generate(6, (_) => FocusNode());

  final GlobalKey<FormState> _phoneFormKey =
      GlobalKey<FormState>();

  final List<String> _gridImages = [
    'https://images.unsplash.com/photo-1526047932273-341f2a7631f9?w=150&q=80',
    'https://images.unsplash.com/photo-1525310072745-f49212b5ac6d?w=150&q=80',
    'https://images.unsplash.com/photo-1463936575829-25148e1db1b8?w=150&q=80',
    'https://images.unsplash.com/photo-1578985545062-69928b1d9587?w=150&q=80',
    'https://images.unsplash.com/photo-1549465220-1a8b9238cd48?w=150&q=80',
    'https://images.unsplash.com/photo-1518709268805-4e9042af9f23?w=150&q=80',
    'https://images.unsplash.com/photo-1520763185298-1b434c919102?w=150&q=80',
    'https://images.unsplash.com/photo-1511381939415-e44015466834?w=150&q=80',
  ];

  @override
  void dispose() {
    _timer?.cancel();

    _phoneController.dispose();

    for (final controller in _otpControllers) {
      controller.dispose();
    }

    for (final node in _otpFocusNodes) {
      node.dispose();
    }

    super.dispose();
  }

  // ============================================================
  // HELPERS
  // ============================================================

  String _getFormattedPhoneNumber() {
    final phone = _phoneController.text.trim();

    if (phone.startsWith('+')) {
      return phone;
    }

    return '+91$phone';
  }

  void _startResendTimer() {
    _timer?.cancel();

    if (!mounted) return;

    setState(() {
      _resendCountdown = 30;
    });

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_resendCountdown <= 0) {
          timer.cancel();
          return;
        }

        setState(() {
          _resendCountdown--;
        });
      },
    );
  }

  void _clearOtpFields() {
    for (final controller in _otpControllers) {
      controller.clear();
    }

    if (mounted) {
      setState(() {
        _otpError = null;
      });
      FocusScope.of(context).requestFocus(_otpFocusNodes[0]);
    }
  }

  void _resetWebVerificationSession() {
    _webConfirmationResult = null;
  }

  void _resetVerificationState() {
    _verificationId = null;
    _webConfirmationResult = null;
  }

  String _getFirebaseErrorMessage(
    FirebaseAuthException error, {
    required bool isWeb,
  }) {
    switch (error.code) {
      case 'operation-not-allowed':
        return 'Phone authentication is not enabled, or SMS region policy is blocking this request. Check Firebase Console > Authentication > Sign-in method and SMS region policy.';

      case 'invalid-phone-number':
        return 'The provided phone number is invalid. Please enter a valid 10-digit Indian mobile number.';

      case 'too-many-requests':
        return 'Too many authentication requests were made. Please wait and try again later.';

      case 'quota-exceeded':
        return 'Firebase SMS quota has been exceeded. Please try again later.';

      case 'captcha-check-failed':
      case 'invalid-app-credential':
        if (isWeb) {
          return 'Web reCAPTCHA verification failed or expired. Make sure the current website domain is added under Firebase Authentication > Settings > Authorized domains, then refresh the page and try again.';
        }

        return 'Android app verification failed. Make sure your Firebase Android app has the correct package name and SHA-1/SHA-256 fingerprints.';

      case 'app-not-authorized':
        return 'This Android application is not authorized for Firebase Phone Authentication. Verify the package name and SHA-1/SHA-256 fingerprints in Firebase Project Settings.';

      case 'invalid-verification-code':
        return 'The OTP you entered is incorrect. Please enter the correct 6-digit OTP.';

      case 'session-expired':
        return 'This OTP session has expired. Please request a new OTP.';

      case 'network-request-failed':
        return 'Network connection failed. Please check your internet connection and try again.';

      default:
        return error.message ??
            'Authentication failed. Please try again.';
    }
  }

  // ============================================================
  // SEND OTP
  // ============================================================

  Future<void> _sendPhoneOtp() async {
    if (_phoneFormKey.currentState != null &&
        !_phoneFormKey.currentState!.validate()) {
      return;
    }

    if (_isLoading) {
      return;
    }

    final formattedPhone = _getFormattedPhoneNumber();
    final messenger = ScaffoldMessenger.of(context);

    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    // ==========================================================
    // WEB AUTHENTICATION
    // ==========================================================

    if (kIsWeb) {
      try {
        debugPrint(
          'Starting Firebase Web Phone Authentication...',
        );

        debugPrint(
          'Phone number: $formattedPhone',
        );

        /*
         * Firebase Web Phone Authentication.
         *
         * Firebase automatically handles the Web application
         * verifier / reCAPTCHA for signInWithPhoneNumber().
         *
         * IMPORTANT:
         * The current domain must be added to:
         *
         * Firebase Console
         * > Authentication
         * > Settings
         * > Authorized Domains
         *
         * For local development, make sure localhost is allowed.
         */

        final confirmationResult =
            await FirebaseAuth.instance.signInWithPhoneNumber(
          formattedPhone,
        );

        if (!mounted) return;

        setState(() {
          _webConfirmationResult = confirmationResult;
          _showOtp = true;
          _isLoading = false;
        });

        _clearOtpFields();
        _startResendTimer();

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'SMS code sent to $formattedPhone.',
            ),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 4),
          ),
        );
      } on FirebaseAuthException catch (e) {
        debugPrint(
          'Web FirebaseAuthException: ${e.code} - ${e.message}',
        );

        _resetWebVerificationSession();

        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              _getFirebaseErrorMessage(
                e,
                isWeb: true,
              ),
            ),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 7),
          ),
        );
      } catch (e) {
        debugPrint(
          'Web Phone Authentication error: $e',
        );

        _resetWebVerificationSession();

        if (!mounted) return;

        setState(() {
          _isLoading = false;
        });

        messenger.showSnackBar(
          SnackBar(
            content: Text(
              'Unable to send OTP. ${e.toString().replaceAll('Exception: ', '')}',
            ),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 6),
          ),
        );
      }

      return;
    }

    // ==========================================================
    // ANDROID / IOS AUTHENTICATION
    // ==========================================================

    try {
      debugPrint(
        'Starting Firebase Native Phone Authentication...',
      );

      debugPrint(
        'Phone number: $formattedPhone',
      );

      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: formattedPhone,

        // Firebase can use this token when resending.
        forceResendingToken: _resendToken,

        timeout: const Duration(seconds: 60),

        // ------------------------------------------------------
        // AUTOMATIC VERIFICATION
        // ------------------------------------------------------

        verificationCompleted:
            (PhoneAuthCredential credential) async {
          debugPrint(
            'Firebase SMS Auto-Retrieval Completed.',
          );

          try {
            final userCredential =
                await FirebaseAuth.instance.signInWithCredential(
              credential,
            );

            await _completeBackendAuthentication(
              userCredential: userCredential,
              fallbackPhoneNumber: formattedPhone,
            );
          } on FirebaseAuthException catch (e) {
            debugPrint(
              'Auto sign-in Firebase error: ${e.code} - ${e.message}',
            );
          } catch (e) {
            debugPrint(
              'Auto sign-in error: $e',
            );
          }
        },

        // ------------------------------------------------------
        // VERIFICATION FAILED
        // ------------------------------------------------------

        verificationFailed:
            (FirebaseAuthException e) {
          debugPrint(
            'Firebase verification failed: '
            '${e.code} - ${e.message}',
          );

          if (!mounted) return;

          setState(() {
            _isLoading = false;
          });

          messenger.showSnackBar(
            SnackBar(
              content: Text(
                _getFirebaseErrorMessage(
                  e,
                  isWeb: false,
                ),
              ),
              backgroundColor: AppTheme.errorColor,
              duration: const Duration(seconds: 7),
            ),
          );
        },

        // ------------------------------------------------------
        // OTP SENT
        // ------------------------------------------------------

        codeSent: (
          String verificationId,
          int? resendToken,
        ) {
          debugPrint(
            'Firebase OTP Code Sent Successfully.',
          );

          if (!mounted) return;

          setState(() {
            _verificationId = verificationId;
            _resendToken = resendToken;
            _showOtp = true;
            _isLoading = false;
          });

          _clearOtpFields();
          _startResendTimer();

          messenger.showSnackBar(
            SnackBar(
              content: Text(
                'SMS code sent to $formattedPhone.',
              ),
              backgroundColor: AppTheme.successColor,
              duration: const Duration(seconds: 4),
            ),
          );
        },

        // ------------------------------------------------------
        // AUTO RETRIEVAL TIMEOUT
        // ------------------------------------------------------

        codeAutoRetrievalTimeout:
            (String verificationId) {
          debugPrint(
            'Firebase SMS auto-retrieval timeout.',
          );

          _verificationId = verificationId;
        },
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'Native FirebaseAuthException: '
        '${e.code} - ${e.message}',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            _getFirebaseErrorMessage(
              e,
              isWeb: false,
            ),
          ),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 7),
        ),
      );
    } catch (e) {
      debugPrint(
        'Native Phone Authentication error: $e',
      );

      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(
            'Phone verification error: '
            '${e.toString().replaceAll('Exception: ', '')}',
          ),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 6),
        ),
      );
    }
  }

  // ============================================================
  // VERIFY OTP
  // ============================================================

  Future<void> _onSubmitPressed() async {
    final code = _otpControllers
        .map((controller) => controller.text)
        .join();

    if (code.length != 6) {
      if (mounted) {
        setState(() {
          _otpError = 'Please enter all 6 digits of the OTP.';
        });
      }
      return;
    }

    if (_isLoading) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);
    final formattedPhone = _getFormattedPhoneNumber();

    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _otpError = null;
    });

    try {
      UserCredential userCredential;

      // ========================================================
      // WEB OTP VERIFICATION
      // ========================================================

      if (kIsWeb) {
        final confirmationResult =
            _webConfirmationResult;

        if (confirmationResult == null) {
          throw Exception(
            'No active Web verification session found. '
            'Please request a new OTP.',
          );
        }

        debugPrint(
          'Confirming Web OTP...',
        );

        userCredential =
            await confirmationResult.confirm(code);
      }

      // ========================================================
      // ANDROID / IOS OTP VERIFICATION
      // ========================================================

      else {
        final verificationId = _verificationId;

        if (verificationId == null ||
            verificationId.isEmpty) {
          throw Exception(
            'No active verification session found. '
            'Please request a new OTP.',
          );
        }

        debugPrint(
          'Confirming Native OTP...',
        );

        final credential =
            PhoneAuthProvider.credential(
          verificationId: verificationId,
          smsCode: code,
        );

        userCredential =
            await FirebaseAuth.instance.signInWithCredential(
          credential,
        );
      }

      debugPrint(
        'Firebase Authentication successful.',
      );

      // ========================================================
      // SEND FIREBASE ID TOKEN TO BACKEND
      // ========================================================

      await _completeBackendAuthentication(
        userCredential: userCredential,
        fallbackPhoneNumber: formattedPhone,
      );
    } on FirebaseAuthException catch (e) {
      debugPrint(
        'FirebaseAuthException during OTP submission: '
        '${e.code} - ${e.message}',
      );

      if (!mounted) return;

      final errorMsg = _getFirebaseErrorMessage(
        e,
        isWeb: kIsWeb,
      );

      setState(() {
        _isLoading = false;
        _otpError = errorMsg;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
    } catch (e) {
      debugPrint(
        'OTP submission error: $e',
      );

      if (!mounted) return;

      final errorMsg = e.toString().replaceAll(
        'Exception: ',
        '',
      );

      setState(() {
        _isLoading = false;
        _otpError = errorMsg;
      });

      messenger.showSnackBar(
        SnackBar(
          content: Text(errorMsg),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
    }
  }

  // ============================================================
  // FIREBASE → BACKEND AUTHENTICATION
  // ============================================================

  Future<void> _completeBackendAuthentication({
    required UserCredential userCredential,
    required String fallbackPhoneNumber,
  }) async {
    final user = userCredential.user;

    if (user == null) {
      throw Exception(
        'Firebase authentication succeeded, but no Firebase user was returned.',
      );
    }

    // IMPORTANT:
    // Never use a fake fallback token.
    final idToken = await user.getIdToken();

    if (idToken == null || idToken.isEmpty) {
      throw Exception(
        'Failed to obtain Firebase ID token.',
      );
    }

    final userPhone =
        user.phoneNumber ?? fallbackPhoneNumber;

    // Save/Sync new entry to Firestore database under 'users' collection
    try {
      final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      final docSnap = await userDocRef.get();
      final nowIso = DateTime.now().toIso8601String();

      if (!docSnap.exists) {
        await userDocRef.set({
          'uid': user.uid,
          'phoneNumber': userPhone,
          'provider': 'phone',
          'createdAt': nowIso,
          'lastSignedIn': nowIso,
          'fullName': user.displayName ?? '',
          'email': user.email ?? '',
        }, SetOptions(merge: true));
        debugPrint('[Firestore Sync] Created user entry in Firestore for UID: ${user.uid}');
      } else {
        await userDocRef.update({
          'lastSignedIn': nowIso,
        });
        debugPrint('[Firestore Sync] Updated lastSignedIn for UID: ${user.uid}');
      }

      // Maintain document by phone number as well
      final phoneDocRef = FirebaseFirestore.instance.collection('users').doc(userPhone);
      await phoneDocRef.set({
        'uid': user.uid,
        'phoneNumber': userPhone,
        'provider': 'phone',
        'createdAt': nowIso,
        'lastSignedIn': nowIso,
      }, SetOptions(merge: true));
    } catch (fsErr) {
      debugPrint('[Firestore Sync Warning]: $fsErr');
    }

    debugPrint(
      'Firebase user authenticated: $userPhone',
    );

    debugPrint(
      'Sending Firebase ID token to backend...',
    );

    final authRes =
        await ApiService.verifyFirebaseToken(
      idToken: idToken,
      phoneNumber: userPhone,
    );

    if (!mounted) return;

    final userMap =
        authRes['user'] as Map<String, dynamic>?;

    final String userName =
        userMap?['fullName'] ?? '';

    final String userEmail =
        userMap?['email'] ??
            '';

    Provider.of<CartProvider>(
      context,
      listen: false,
    ).setLoggedIn(
      true,
      phone: userPhone,
      name: userName,
      email: userEmail,
    );

    setState(() {
      _isLoading = false;
    });

    Navigator.pop(context);

    widget.onLoginSuccess();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Authenticated successfully!',
        ),
        backgroundColor: AppTheme.successColor,
        duration: Duration(seconds: 4),
      ),
    );
  }

  // ============================================================
  // GOOGLE SIGN-IN AUTHENTICATION
  // ============================================================

  Future<void> _handleGoogleSignIn() async {
    setState(() {
      _isLoading = true;
    });

    final messenger = ScaffoldMessenger.of(context);

    try {
      final GoogleSignIn googleSignIn = GoogleSignIn(
        clientId: kIsWeb
            ? '985738277825-v5g3unjk0rinoi7uosandg68c9qf5mnd.apps.googleusercontent.com'
            : null,
        scopes: const <String>['email'],
      );
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();

      if (googleUser == null) {
        // User canceled Google Sign In
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
        return;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        final userPhone = user.phoneNumber ?? '';
        final userEmail = user.email ?? googleUser.email;
        final userName = user.displayName ?? googleUser.displayName ?? '';

        // Store/Sync Google user profile entry in Firestore
        try {
          final userDocRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
          final nowIso = DateTime.now().toIso8601String();
          final docSnap = await userDocRef.get();

          if (!docSnap.exists) {
            await userDocRef.set({
              'uid': user.uid,
              'phoneNumber': userPhone,
              'provider': 'google',
              'createdAt': nowIso,
              'lastSignedIn': nowIso,
              'fullName': userName,
              'email': userEmail,
              'photoUrl': user.photoURL ?? googleUser.photoUrl ?? '',
            }, SetOptions(merge: true));
            debugPrint('[Firestore Sync] Created Google User entry in Firestore for UID: ${user.uid}');
          } else {
            await userDocRef.update({
              'lastSignedIn': nowIso,
              if (userName.isNotEmpty) 'fullName': userName,
              if (userEmail.isNotEmpty) 'email': userEmail,
            });
            debugPrint('[Firestore Sync] Updated lastSignedIn for Google UID: ${user.uid}');
          }
        } catch (fsErr) {
          debugPrint('[Google Auth Firestore Sync Warning]: $fsErr');
        }

        // Save session in SharedPreferences
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('is_logged_in', true);
        await prefs.setString('user_phone', userPhone);
        await prefs.setString('user_name', userName);
        await prefs.setString('user_email', userEmail);
        await prefs.setString('user_token', googleAuth.idToken ?? user.uid);
        await prefs.setInt('login_timestamp', DateTime.now().millisecondsSinceEpoch);

        if (!mounted) return;

        Provider.of<CartProvider>(
          context,
          listen: false,
        ).setLoggedIn(
          true,
          phone: userPhone,
          name: userName,
          email: userEmail,
        );

        setState(() {
          _isLoading = false;
        });

        Navigator.pop(context);
        widget.onLoginSuccess();

        messenger.showSnackBar(
          SnackBar(
            content: Text(userName.isNotEmpty ? 'Welcome, $userName!' : 'Signed in with Google successfully!'),
            backgroundColor: AppTheme.successColor,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      debugPrint('Google Sign-In error: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
        });

        String errorMsg = e.toString().replaceAll('Exception: ', '');
        if (e is MissingPluginException || errorMsg.contains('MissingPluginException')) {
          errorMsg = 'Please perform a full restart (Stop and re-run) of the app to register the Google Sign-In native plugin.';
        } else if (errorMsg.contains('appClientId != null') || errorMsg.contains('ClientID not set')) {
          errorMsg = 'Google Web Client ID is required for Chrome/Web. Add your Google Client ID tag in web/index.html.';
        } else if (errorMsg.contains('people.googleapis.com') || errorMsg.contains('People API')) {
          errorMsg = 'People API is disabled in Google Cloud Console. Enable it at console.developers.google.com.';
        }

        messenger.showSnackBar(
          SnackBar(
            content: Text(errorMsg),
            backgroundColor: AppTheme.errorColor,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    }
  }



  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildLauncherHeader() {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppTheme.errorColor,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      padding: const EdgeInsets.symmetric(
        vertical: 16,
        horizontal: 20,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'FLOWER STUDIO • EXPRESS 10-MIN GIFTS',
                style: GoogleFonts.inter(
                  color: Colors.white70,
                  fontSize: 10,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Fresh Flowers & Personalized Gifts for Every Occasion',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  height: 1.3,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PRODUCT GRID
  // ============================================================

  Widget _buildProductGridHeader() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.only(
        top: 16,
        bottom: 24,
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          SizedBox(
            height: 140,
            child: GridView.builder(
              physics:
                  const NeverScrollableScrollPhysics(),
              padding:
                  const EdgeInsets.symmetric(
                horizontal: 16,
              ),
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 1.0,
              ),
              itemCount: 8,
              itemBuilder: (
                context,
                index,
              ) {
                return ClipRRect(
                  borderRadius:
                      BorderRadius.circular(12),
                  child: Image.network(
                    _gridImages[index],
                    fit: BoxFit.cover,
                    errorBuilder: (
                      context,
                      error,
                      stackTrace,
                    ) {
                      return Container(
                        color:
                            Colors.grey.shade200,
                        child:
                            const Icon(
                          Icons.local_florist,
                          color:
                              AppTheme.primaryColor,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
          Positioned(
            bottom: -30,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                width: 60,
                height: 60,
                decoration:
                    BoxDecoration(
                  color: Colors.white,
                  borderRadius:
                      BorderRadius.circular(16),
                  border: Border.all(
                    color:
                        Colors.grey.shade200,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(
                        alpha: 0.08,
                      ),
                      blurRadius: 10,
                      offset:
                          const Offset(0, 4),
                    ),
                  ],
                ),
                padding:
                    const EdgeInsets.all(8),
                child: Image.asset(
                  'assets/images/logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (
                    context,
                    error,
                    stackTrace,
                  ) {
                    return const Icon(
                      Icons.local_florist,
                      color:
                          AppTheme.primaryColor,
                    );
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PHONE INPUT
  // ============================================================

  Widget _buildPhoneInputScreen() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24,
      ),
      child: Form(
        key: _phoneFormKey,
        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.center,
          children: [
            Text(
              'FLOWER STUDIO',
              textAlign: TextAlign.center,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight:
                    FontWeight.bold,
                color:
                    AppTheme.primaryColor,
                letterSpacing: 2.0,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Log In or Sign Up via Mobile Number',
              style: GoogleFonts.inter(
                fontSize: 12,
                color:
                    AppTheme.textSecondary,
                fontWeight:
                    FontWeight.w500,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              decoration:
                  BoxDecoration(
                border: Border.all(
                  color:
                      Colors.grey.shade300,
                  width: 1.0,
                ),
                borderRadius:
                    BorderRadius.circular(
                  12,
                ),
              ),
              padding:
                  const EdgeInsets.symmetric(
                vertical: 4,
              ),
              child: Row(
                children: [
                  const Padding(
                    padding:
                        EdgeInsets.symmetric(
                      horizontal: 12,
                    ),
                    child: Row(
                      children: [
                        Text(
                          '🇮🇳',
                          style:
                              TextStyle(
                            fontSize: 20,
                          ),
                        ),
                        SizedBox(width: 8),
                        Text(
                          '+91',
                          style:
                              TextStyle(
                            fontSize: 14,
                            fontWeight:
                                FontWeight.bold,
                            color:
                                AppTheme
                                    .textPrimary,
                          ),
                        ),
                        Icon(
                          Icons
                              .arrow_drop_down,
                          color: AppTheme
                              .textSecondary,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 28,
                    color:
                        Colors.grey.shade300,
                  ),
                  Expanded(
                    child:
                        TextFormField(
                      controller:
                          _phoneController,
                      keyboardType:
                          TextInputType.phone,
                      maxLength: 10,
                      enabled:
                          !_isLoading,
                      style:
                          GoogleFonts.inter(
                        fontSize: 15,
                        color: AppTheme
                            .textPrimary,
                        fontWeight:
                            FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter
                            .digitsOnly,
                      ],
                      decoration:
                          const InputDecoration(
                        counterText: '',
                        hintText:
                            'Enter 10-digit mobile number',
                        hintStyle:
                            TextStyle(
                          color:
                              Colors.black26,
                          fontWeight:
                              FontWeight
                                  .normal,
                          fontSize: 13,
                        ),
                        border:
                            InputBorder.none,
                        focusedBorder:
                            InputBorder.none,
                        enabledBorder:
                            InputBorder.none,
                        contentPadding:
                            EdgeInsets
                                .symmetric(
                          horizontal: 16,
                        ),
                      ),
                      validator:
                          (value) {
                        if (value == null ||
                            value
                                    .trim()
                                    .length !=
                                10) {
                          return 'Please enter a valid 10-digit number';
                        }

                        return null;
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width:
                  double.infinity,
              height: 48,
              child:
                  ElevatedButton(
                onPressed:
                    _isLoading
                        ? null
                        : _sendPhoneOtp,
                style:
                    ElevatedButton
                        .styleFrom(
                  backgroundColor:
                      AppTheme
                          .errorColor,
                  elevation: 0,
                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius
                            .circular(
                      12,
                    ),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child:
                            CircularProgressIndicator(
                          color:
                              Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(
                        'Continue',
                        style:
                            GoogleFonts
                                .inter(
                          fontWeight:
                              FontWeight
                                  .bold,
                          color:
                              Colors.white,
                          fontSize: 15,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'OR',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade500,
                    ),
                  ),
                ),
                Expanded(child: Divider(color: Colors.grey.shade300, thickness: 1)),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: OutlinedButton(
                onPressed: _isLoading ? null : _handleGoogleSignIn,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: Colors.grey.shade300),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  backgroundColor: Colors.white,
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.network(
                      'https://lh3.googleusercontent.com/COxitdu2Yi10P_aJl85qODOi04CNEo9aSUXfdSLwGLOIgBkMsoBxuhvP85luFY7v1Bo=w300',
                      width: 22,
                      height: 22,
                      errorBuilder: (context, error, stackTrace) => const Icon(
                        Icons.g_mobiledata_rounded,
                        size: 28,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Continue with Google',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text.rich(
              TextSpan(
                text:
                    'By continuing, you agree to our ',
                style:
                    GoogleFonts.inter(
                  fontSize: 10,
                  color:
                      AppTheme
                          .textSecondary,
                ),
                children: const [
                  TextSpan(
                    text:
                        'Terms of Service',
                    style:
                        TextStyle(
                      decoration:
                          TextDecoration
                              .underline,
                    ),
                  ),
                  TextSpan(
                    text: ' & ',
                  ),
                  TextSpan(
                    text:
                        'Privacy Policy',
                    style:
                        TextStyle(
                      decoration:
                          TextDecoration
                              .underline,
                    ),
                  ),
                ],
              ),
              textAlign:
                  TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // OTP INPUT
  // ============================================================

  Widget _buildOtpInputScreen() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24,
      ),
      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.center,
        children: [
          Text(
            'Confirm Verification',
            textAlign:
                TextAlign.center,
            style:
                GoogleFonts.inter(
              fontSize: 14,
              fontWeight:
                  FontWeight.bold,
              color:
                  AppTheme
                      .primaryColor,
              letterSpacing: 2.0,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Enter 6-digit code sent to ${_getFormattedPhoneNumber()}',
            textAlign:
                TextAlign.center,
            style:
                GoogleFonts.inter(
              fontSize: 12,
              color:
                  AppTheme
                      .textSecondary,
              fontWeight:
                  FontWeight.w500,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment:
                MainAxisAlignment
                    .spaceBetween,
            children:
                List.generate(
              6,
              (index) {
                return SizedBox(
                  width: 44,
                  height: 48,
                  child: TextField(
                    controller:
                        _otpControllers[
                            index],
                    focusNode:
                        _otpFocusNodes[
                            index],
                    keyboardType:
                        TextInputType
                            .number,
                    textAlign:
                        TextAlign.center,
                    style:
                        GoogleFonts
                            .inter(
                      fontSize: 18,
                      fontWeight:
                          FontWeight
                              .bold,
                      color: AppTheme
                          .textPrimary,
                    ),
                    maxLength: 1,
                    inputFormatters: [
                      FilteringTextInputFormatter
                          .digitsOnly,
                    ],
                    decoration:
                        InputDecoration(
                      counterText: '',
                      contentPadding:
                          EdgeInsets.zero,
                      enabledBorder:
                          OutlineInputBorder(
                        borderSide:
                            BorderSide(
                          color: Colors
                              .grey
                              .shade300,
                          width: 1.0,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          8,
                        ),
                      ),
                      focusedBorder:
                          OutlineInputBorder(
                        borderSide:
                            const BorderSide(
                          color: AppTheme
                              .errorColor,
                          width: 1.5,
                        ),
                        borderRadius:
                            BorderRadius
                                .circular(
                          8,
                        ),
                      ),
                    ),
                    onChanged:
                        (value) {
                      if (_otpError != null) {
                        setState(() {
                          _otpError = null;
                        });
                      }
                      if (value
                          .isNotEmpty) {
                        if (index < 5) {
                          FocusScope
                              .of(
                            context,
                          ).requestFocus(
                            _otpFocusNodes[
                                index +
                                    1],
                          );
                        } else {
                          _otpFocusNodes[
                                  index]
                              .unfocus();
                        }
                      } else {
                        if (index > 0) {
                          FocusScope
                              .of(
                            context,
                          ).requestFocus(
                            _otpFocusNodes[
                                index -
                                    1],
                          );
                        }
                      }
                    },
                  ),
                );
              },
            ),
          ),
          if (_otpError != null && _otpError!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 10,
              ),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppTheme.errorColor.withValues(alpha: 0.4),
                  width: 1.0,
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppTheme.errorColor,
                    size: 18,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _otpError!,
                      style: GoogleFonts.inter(
                        color: AppTheme.errorColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),
          SizedBox(
            width:
                double.infinity,
            height: 48,
            child:
                ElevatedButton(
              onPressed:
                  _isLoading
                      ? null
                      : _onSubmitPressed,
              style:
                  ElevatedButton
                      .styleFrom(
                backgroundColor:
                    AppTheme
                        .errorColor,
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius
                          .circular(
                    12,
                  ),
                ),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child:
                          CircularProgressIndicator(
                        color:
                            Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'Submit OTP',
                      style:
                          GoogleFonts
                              .inter(
                        fontWeight:
                            FontWeight
                                .bold,
                        color:
                            Colors.white,
                        fontSize: 15,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment:
                MainAxisAlignment
                    .center,
            children: [
              Text(
                "Didn't receive code? ",
                style:
                    GoogleFonts.inter(
                  fontSize: 12,
                  color: AppTheme
                      .textSecondary,
                ),
              ),
              _resendCountdown > 0
                  ? Text(
                      'Resend code in ${_resendCountdown}s',
                      style:
                          GoogleFonts
                              .inter(
                        fontSize: 12,
                        color: Colors
                            .grey
                            .shade600,
                        fontWeight:
                            FontWeight
                                .bold,
                      ),
                    )
                  : GestureDetector(
                      onTap:
                          _isLoading
                              ? null
                              : _sendPhoneOtp,
                      child:
                          Text(
                        'Resend code',
                        style:
                            GoogleFonts
                                .inter(
                          fontSize: 12,
                          color: Colors
                              .blue
                              .shade700,
                          fontWeight:
                              FontWeight
                                  .bold,
                          decoration:
                              TextDecoration
                                  .underline,
                        ),
                      ),
                    ),
            ],
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    return Container(
      margin:
          EdgeInsets.only(
        bottom:
            MediaQuery.of(
          context,
        ).viewInsets.bottom,
      ),
      decoration:
          const BoxDecoration(
        color: Colors.white,
        borderRadius:
            BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      child: Column(
        mainAxisSize:
            MainAxisSize.min,
        children: [
          _buildLauncherHeader(),
          _buildProductGridHeader(),
          const SizedBox(height: 40),
          _showOtp
              ? _buildOtpInputScreen()
              : _buildPhoneInputScreen(),
        ],
      ),
    );
  }
}

