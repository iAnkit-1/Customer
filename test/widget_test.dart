import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:flower_studio/main.dart';
import 'package:flower_studio/core/models/cart_item.dart';

void main() {
  testWidgets('App starts up smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => CartProvider()),
        ],
        child: const Flower StudioApp(),
      ),
    );

    // Verify that "Flower Studio" title appears during splash startup.
    expect(find.text('Flower Studio'), findsOneWidget);

    // Let the splash screen timer finish and complete navigation to home screen.
    await tester.pumpAndSettle(const Duration(seconds: 3));
  });
}
