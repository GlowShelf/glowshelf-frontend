// Anggota 1 - entry point: MultiProvider, tema, dan named routes.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'config/app_theme.dart';
import 'config/dio_client.dart';
import 'providers/auth_provider.dart';
import 'providers/product_provider.dart';
import 'providers/routine_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/about/about_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/products/product_detail_screen.dart';
import 'screens/products/product_form_screen.dart';
import 'screens/products/product_list_screen.dart';
import 'screens/profile/profile_screen.dart';
import 'screens/routines/routine_form_screen.dart';
import 'screens/routines/routine_list_screen.dart';
import 'services/auth_service.dart';
import 'services/product_service.dart';
import 'services/routine_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final DioClient dioClient = DioClient();
  final ThemeProvider themeProvider = ThemeProvider();
  await themeProvider.load();

  runApp(
    GlowShelfApp(
      dioClient: dioClient,
      themeProvider: themeProvider,
    ),
  );
}

class GlowShelfApp extends StatelessWidget {
  const GlowShelfApp({
    super.key,
    required this.dioClient,
    required this.themeProvider,
  });

  final DioClient dioClient;
  final ThemeProvider themeProvider;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ThemeProvider>.value(value: themeProvider),
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(AuthService(dioClient), dioClient),
        ),
        ChangeNotifierProvider<ProductProvider>(
          create: (_) => ProductProvider(ProductService(dioClient)),
        ),
        ChangeNotifierProvider<RoutineProvider>(
          create: (_) => RoutineProvider(RoutineService(dioClient)),
        ),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, theme, _) {
          return MaterialApp(
            title: 'GlowShelf',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: theme.themeMode,
            initialRoute: '/splash',
            routes: <String, WidgetBuilder>{
              '/splash': (_) => const SplashScreen(),
              '/login': (_) => const LoginScreen(),
              '/dashboard': (_) => const MainNavigationScreen(),
              '/products': (_) => const ProductListScreen(),
              '/product-detail': (_) => const ProductDetailScreen(),
              '/product-form': (_) => const ProductFormScreen(),
              '/routines': (_) => const RoutineListScreen(),
              '/routine-form': (_) => const RoutineFormScreen(),
              '/profile': (_) => const ProfileScreen(),
              '/about': (_) => const AboutScreen(),
            },
          );
        },
      ),
    );
  }
}
