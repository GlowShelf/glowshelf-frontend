// Smoke test dasar: widget tree GlowShelfApp bisa dirender.
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:glowshelf_frontend/config/dio_client.dart';
import 'package:glowshelf_frontend/main.dart';
import 'package:glowshelf_frontend/providers/theme_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues(<String, Object>{});

  testWidgets('GlowShelfApp menampilkan splash screen', (tester) async {
    await tester.pumpWidget(
      GlowShelfApp(
        dioClient: DioClient(),
        themeProvider: ThemeProvider(),
      ),
    );

    expect(find.text('GlowShelf'), findsOneWidget);

    // Splash akan memulihkan sesi dan berpindah ke halaman login.
    await tester.pumpAndSettle();
  });
}
