// Anggota 2 - Dashboard: ringkasan jumlah produk per status.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/product_provider.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProductProvider>().loadStats();
    });
  }

  Future<void> _refresh() {
    return context.read<ProductProvider>().loadStats(silent: true);
  }

  Future<void> _openRoute(String route) async {
    await Navigator.of(context).pushNamed(route);
    if (!mounted) return;
    await context.read<ProductProvider>().loadStats(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.of(context).pushNamed('/about'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            onPressed: () => Navigator.of(context).pushNamed('/profile'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openRoute('/product-form'),
        child: const Icon(Icons.add),
      ),
      body: Consumer<ProductProvider>(
        builder: (context, product, _) {
          if (product.statsLoading &&
              product.stats.values.every((value) => value == 0)) {
            return const LoadingState(message: 'Memuat ringkasan...');
          }
          if (product.error != null) {
            return ErrorState(
              message: product.error!,
              onRetry: () => product.loadStats(),
            );
          }

          final Map<String, int> stats = product.stats;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: <Widget>[
                Text(
                  'Ringkasan Produk',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  children: <Widget>[
                    _StatCard(
                      label: 'Total Produk',
                      value: stats['total'] ?? 0,
                      color: Theme.of(context).colorScheme.primary,
                      icon: Icons.inventory_2_outlined,
                    ),
                    _StatCard(
                      label: 'Aman',
                      value: stats['safe'] ?? 0,
                      color: Colors.green,
                      icon: Icons.check_circle_outline,
                    ),
                    _StatCard(
                      label: 'Segera Expired',
                      value: stats['soon'] ?? 0,
                      color: Colors.orange,
                      icon: Icons.warning_amber_outlined,
                    ),
                    _StatCard(
                      label: 'Expired',
                      value: stats['expired'] ?? 0,
                      color: Colors.red,
                      icon: Icons.error_outline,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.list_alt),
                    title: const Text('Lihat semua produk'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openRoute('/products'),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.schedule_outlined),
                    title: const Text('Rutinitas Pagi & Malam'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => _openRoute('/routines'),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(
              '$value',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    color: color,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
