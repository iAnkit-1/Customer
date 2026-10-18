import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:flower_studio/firebase_options.dart';
import 'package:flower_studio/core/theme/app_theme.dart';
import 'package:flower_studio/core/models/cart_item.dart';
import 'package:flower_studio/core/models/favorites_provider.dart';
import 'package:flower_studio/core/services/notification_service.dart';
import 'package:flower_studio/features/navigation/presentation/screens/splash_screen.dart';

Future<void> main() async {
  // Required before using any Flutter plugins
  // before runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase exactly once when the app starts.
  //
  // This automatically selects:
  // - Web Firebase configuration when running in Chrome
  // - Android Firebase configuration when running as APK
  // - iOS Firebase configuration when running on iOS
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Initialize FCM Push Notifications for Order Status & Broadcasts
  await CustomerNotificationService.initialize();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<CartProvider>(
          create: (_) => CartProvider(),
        ),
        ChangeNotifierProvider<FavoritesProvider>(
          create: (_) => FavoritesProvider(),
        ),
      ],
      child: const FlowerStudioApp(),
    ),
  );
}

class FlowerStudioApp extends StatelessWidget {
  const FlowerStudioApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flower Studio',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const SplashScreen(),
    );
  }
}
