import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/product_provider.dart';
import '../providers/routine_provider.dart';
import 'dashboard/dashboard_screen.dart';
import 'products/product_list_screen.dart';
import 'profile/profile_screen.dart';
import 'routines/routine_list_screen.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;
  String? _productStatusFilter;
  int _productFilterVersion = 0;
  String _routineInitialTime = 'AM';
  int _routineTabVersion = 0;

  void _goToProducts({String? statusFilter}) {
    setState(() {
      _selectedIndex = 1;
      _productStatusFilter = statusFilter;
      _productFilterVersion++;
    });
  }

  void _goToRoutines({String? timeOfDay}) {
    setState(() {
      _selectedIndex = 2;
      _routineInitialTime =
          (timeOfDay?.toUpperCase() == 'PM') ? 'PM' : 'AM';
      _routineTabVersion++;
    });
  }

  Future<void> _openAddProduct() async {
    await Navigator.of(context).pushNamed('/product-form');
    if (!mounted) return;
    // Refresh data after returning from add-product form.
    context.read<ProductProvider>().loadProducts(silent: true);
    context.read<ProductProvider>().loadStats(silent: true);
    context.read<RoutineProvider>().loadRoutines(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    final pages = <Widget>[
      DashboardScreen(
        embedded: true,
        onOpenProducts: ({String? status}) => _goToProducts(statusFilter: status),
        onOpenRoutines: ({String? timeOfDay}) => _goToRoutines(timeOfDay: timeOfDay),
      ),
      ProductListScreen(
        key: ValueKey('products-$_productFilterVersion-$_productStatusFilter'),
        embedded: true,
        initialStatusFilter: _productStatusFilter,
      ),
      RoutineListScreen(
        key: ValueKey('routines-$_routineTabVersion-$_routineInitialTime'),
        embedded: true,
        initialTimeOfDay: _routineInitialTime,
      ),
      const ProfileScreen(embedded: true),
    ];

    final titles = const ['Dashboard', 'Produk Saya', 'Rutinitas', 'Profil'];
    final showAddFab = _selectedIndex == 0 || _selectedIndex == 1;

    return Scaffold(
      appBar: AppBar(
        title: Text(titles[_selectedIndex]),
        actions: <Widget>[
          if (_selectedIndex == 0) ...[
            IconButton(
              icon: const Icon(Icons.info_outline),
              tooltip: 'Tentang',
              onPressed: () => Navigator.of(context).pushNamed('/about'),
            ),
            IconButton(
              icon: const Icon(Icons.person_outline),
              tooltip: 'Profil',
              onPressed: () => setState(() => _selectedIndex = 3),
            ),
          ],
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: pages,
      ),
      floatingActionButton: showAddFab
          ? FloatingActionButton.extended(
              onPressed: _openAddProduct,
              icon: const Icon(Icons.add),
              label: const Text('Tambah Produk'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) => setState(() => _selectedIndex = index),
        backgroundColor: cs.surfaceContainer,
        indicatorColor: cs.secondaryContainer,
        destinations: const <NavigationDestination>[
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'Produk',
          ),
          NavigationDestination(
            icon: Icon(Icons.calendar_month_outlined),
            selectedIcon: Icon(Icons.calendar_month),
            label: 'Rutinitas',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
