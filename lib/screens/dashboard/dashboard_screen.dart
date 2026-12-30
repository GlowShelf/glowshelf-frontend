// Anggota 2 - Dashboard: ringkasan, perhatian segera, dan akses cepat rutin.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../providers/routine_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_badge.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    this.embedded = false,
    this.onOpenProducts,
    this.onOpenRoutines,
  });

  final bool embedded;
  final void Function({String? status})? onOpenProducts;
  final void Function({String? timeOfDay})? onOpenRoutines;

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refresh();
    });
  }

  Future<void> _refresh() async {
    final product = context.read<ProductProvider>();
    final routine = context.read<RoutineProvider>();
    await Future.wait([
      product.loadStats(silent: true),
      product.loadProducts(silent: true),
      routine.loadRoutines(silent: true),
    ]);
  }

  Future<void> _openRoute(String route, {Object? arguments}) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (!mounted) return;
    await _refresh();
  }

  void _openProducts({String? status}) {
    if (widget.embedded && widget.onOpenProducts != null) {
      widget.onOpenProducts!(status: status);
      return;
    }
    _openRoute('/products', arguments: status == null ? null : {'status': status});
  }

  void _openRoutines({String? timeOfDay}) {
    if (widget.embedded && widget.onOpenRoutines != null) {
      widget.onOpenRoutines!(timeOfDay: timeOfDay);
      return;
    }
    _openRoute('/routines', arguments: timeOfDay);
  }

  List<ProductModel> _attentionProducts(ProductProvider product) {
    final items = List<ProductModel>.from(product.items)
      ..sort((a, b) => a.expiryDate.compareTo(b.expiryDate));
    return items.where((p) {
      final s = ExpiryHelper.status(p.expiryDate);
      return s == ExpiryStatus.expired || s == ExpiryStatus.soon;
    }).take(3).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final auth = context.watch<AuthProvider>();
    final product = context.watch<ProductProvider>();
    final routine = context.watch<RoutineProvider>();

    final name = (auth.user?.name ?? 'GlowShelf User').trim();
    final firstName = name.isEmpty ? 'GlowShelf User' : name.split(' ').first;
    final greeting = ExpiryHelper.greeting(DateTime.now());
    final stats = product.stats;
    final attention = _attentionProducts(product);
    final attentionCount = (stats['soon'] ?? 0) + (stats['expired'] ?? 0);

    final nowRoutine = ExpiryHelper.routineTimeLabelForNow(DateTime.now());
    final routineList = routine.routinesFor(nowRoutine);
    final routineWarnings = routineList.where((r) => r.hasProductWarning).length;

    final loadingInitial = (product.statsLoading || product.loading) &&
        product.items.isEmpty &&
        stats.values.every((v) => v == 0);

    final body = loadingInitial
        ? const LoadingState(message: 'Memuat ringkasan...')
        : RefreshIndicator(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: <Widget>[
                Text(
                  '$greeting, $firstName 👋',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  attentionCount > 0
                      ? '$attentionCount produk perlu diperhatikan hari ini.'
                      : 'Semua produk dalam kondisi aman. Tetap pantau ya!',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (product.error != null && product.items.isEmpty) ...[
                  const SizedBox(height: 16),
                  ErrorState(
                    message: product.error!,
                    onRetry: _refresh,
                  ),
                ] else ...[
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Ringkasan Produk',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (product.statsLoading || product.loading)
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.85,
                    children: <Widget>[
                      _StatCard(
                        label: 'Total Produk',
                        value: stats['total'] ?? 0,
                        color: cs.primary,
                        icon: Icons.inventory_2_outlined,
                        onTap: () => _openProducts(),
                      ),
                      _StatCard(
                        label: 'Aman',
                        value: stats['safe'] ?? 0,
                        color: Colors.green,
                        icon: Icons.check_circle_outline,
                        onTap: () => _openProducts(status: 'safe'),
                      ),
                      _StatCard(
                        label: 'Segera Expired',
                        value: stats['soon'] ?? 0,
                        color: Colors.orange,
                        icon: Icons.warning_amber_rounded,
                        onTap: () => _openProducts(status: 'soon'),
                      ),
                      _StatCard(
                        label: 'Expired',
                        value: stats['expired'] ?? 0,
                        color: Colors.red,
                        icon: Icons.error_outline,
                        onTap: () => _openProducts(status: 'expired'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _SectionHeader(
                    title: 'Perlu Perhatian Segera',
                    actionLabel: 'Lihat Semua',
                    onAction: () => _openProducts(),
                  ),
                  const SizedBox(height: 8),
                  if (attention.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(Icons.verified_outlined, color: Colors.green.shade600),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                'Tidak ada produk yang mendekati kedaluwarsa.',
                                style: theme.textTheme.bodyMedium,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...attention.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _AttentionTile(
                          product: p,
                          onTap: () => _openRoute('/product-detail', arguments: p),
                        ),
                      ),
                    ),
                  const SizedBox(height: 16),
                  _SectionHeader(
                    title: 'Akses Cepat',
                    actionLabel: 'Lihat Rutinitas',
                    onAction: () => _openRoutines(),
                  ),
                  const SizedBox(height: 8),
                  _RoutineQuickCard(
                    timeOfDay: nowRoutine,
                    count: routineList.length,
                    warningCount: routineWarnings,
                    onTap: () => _openRoutines(timeOfDay: nowRoutine),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    child: ListTile(
                      leading: Icon(Icons.list_alt, color: cs.primary),
                      title: const Text('Lihat semua produk'),
                      subtitle: const Text('Cari, filter, dan kelola produk'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => _openProducts(),
                    ),
                  ),
                ],
              ],
            ),
          );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: 'Tentang',
            onPressed: () => Navigator.of(context).pushNamed('/about'),
          ),
          IconButton(
            icon: const Icon(Icons.person_outline),
            tooltip: 'Profil',
            onPressed: () => Navigator.of(context).pushNamed('/profile'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openRoute('/product-form'),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: body,
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, this.actionLabel, this.onAction});
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton(onPressed: onAction, child: Text(actionLabel!)),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.label,
    required this.value,
    required this.color,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final int value;
  final Color color;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      color: color.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.35)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$value',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({required this.product, required this.onTap});
  final ProductModel product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final status = ExpiryHelper.status(product.expiryDate);
    final progress = ExpiryHelper.shelfLifeProgress(
      expiryDate: product.expiryDate,
      openedDate: product.openedDate,
    );
    final imageUrl = product.resolvedImageUrl;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 52,
                  height: 52,
                  color: cs.surfaceContainerHighest,
                  child: imageUrl != null
                      ? Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Icon(
                            ExpiryHelper.categoryIcon(product.category),
                            color: cs.primary,
                          ),
                        )
                      : Icon(
                          ExpiryHelper.categoryIcon(product.category),
                          color: cs.primary,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.productName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.brand} • ${ExpiryHelper.remainingLabel(product.expiryDate)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 5,
                        backgroundColor: status.color.withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(status.color),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoutineQuickCard extends StatelessWidget {
  const _RoutineQuickCard({
    required this.timeOfDay,
    required this.count,
    required this.warningCount,
    required this.onTap,
  });
  final String timeOfDay;
  final int count;
  final int warningCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isAm = timeOfDay == 'AM';
    final icon = isAm ? Icons.wb_sunny_rounded : Icons.nights_stay_rounded;
    final color = isAm ? Colors.orange : Colors.indigo;
    final title = ExpiryHelper.routineTitleForTime(timeOfDay);
    final subtitle = count == 0
        ? 'Belum ada langkah. Yuk susun rutinitasmu.'
        : '$count langkah tersimpan untuk ${isAm ? 'pagi' : 'malam'} ini.';

    return Card(
      color: color.withValues(alpha: 0.08),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: color.withValues(alpha: 0.25)),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(subtitle, style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
              if (warningCount > 0) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.red.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.warning_amber_rounded, color: Colors.red, size: 18),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '$warningCount produk di rutinitas ini perlu diganti (expired/habis/segera expired).',
                          style: theme.textTheme.bodySmall?.copyWith(color: Colors.red.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
