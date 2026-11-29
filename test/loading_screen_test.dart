import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phrase_practice/screens/splash_screen.dart';
import 'package:phrase_practice/theme/app_theme.dart';
import 'package:phrase_practice/widgets/app_brand_logo.dart';
import 'package:phrase_practice/widgets/app_loading_indicator.dart';

void main() {
  setUp(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('Loading Screen & AppLoadingIndicator', () {
    testWidgets('AppLoadingIndicator displays official logo, progress bar, and Loading... text',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: AppLoadingIndicator(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AppBrandLogo), findsOneWidget);
      expect(find.byIcon(Icons.auto_stories_rounded), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Loading...'), findsOneWidget);
    });

    testWidgets('AppLoadingIndicator respects custom message and showLogo flag',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const Scaffold(
            body: AppLoadingIndicator(
              message: 'Querying Firestore collections...',
              showLogo: false,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.byType(AppBrandLogo), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text('Querying Firestore collections...'), findsOneWidget);
    });

    for (final size in [const Size(393, 852), const Size(1280, 800)]) {
      testWidgets('SplashScreen renders cleanly without overflow at ${size.width}x${size.height}',
          (WidgetTester tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const SplashScreen(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(AppBrandLogo), findsOneWidget);
        expect(find.text('Phrase Practice'), findsOneWidget);
        expect(find.text('Loading...'), findsOneWidget);
        expect(find.byType(LinearProgressIndicator), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}
