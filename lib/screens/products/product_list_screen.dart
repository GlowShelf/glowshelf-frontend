// Anggota 2 - ProductList: tampil, cari nama/merek, filter kategori & status.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_badge.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({
    super.key,
    this.embedded = false,
    this.initialStatusFilter,
  });

  final bool embedded;
  final String? initialStatusFilter; // 'safe'|'soon'|'expired'|null

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String? _category;
  ProductStatusFilter _statusFilter = ProductStatusFilter.all;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final args = widget.embedded ? null : ModalRoute.of(context)?.settings.arguments;
    final status = widget.initialStatusFilter ??
        (args is Map ? args['status']?.toString() : (args is String ? args : null));
    _statusFilter = switch (status) {
      'safe' => ProductStatusFilter.safe,
      'soon' => ProductStatusFilter.soon,
      'expired' => ProductStatusFilter.expired,
      _ => ProductStatusFilter.all,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void didUpdateWidget(covariant ProductListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatusFilter != oldWidget.initialStatusFilter) {
      final status = widget.initialStatusFilter;
      setState(() {
        _statusFilter = switch (status) {
          'safe' => ProductStatusFilter.safe,
          'soon' => ProductStatusFilter.soon,
          'expired' => ProductStatusFilter.expired,
          _ => ProductStatusFilter.all,
        };
      });
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) {
    return context.read<ProductProvider>().loadProducts(
          search: _searchController.text,
          silent: silent,
        );
  }

  void _onSearchChanged(String _) {
    setState(() {});
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) _load();
    });
  }

  void _clearFilters() {
    _debounce?.cancel();
    _searchController.clear();
    setState(() {
      _category = null;
      _statusFilter = ProductStatusFilter.all;
    });
    _load();
  }

  Future<void> _openAndRefresh(String route, {Object? arguments}) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (!mounted) return;
    await _load(silent: true);
  }

  bool _matchesStatus(ProductModel item) {
    return switch (_statusFilter) {
      ProductStatusFilter.all => true,
      ProductStatusFilter.safe => ExpiryHelper.status(item.expiryDate) == ExpiryStatus.safe,
      ProductStatusFilter.soon => ExpiryHelper.status(item.expiryDate) == ExpiryStatus.soon,
      ProductStatusFilter.expired => ExpiryHelper.status(item.expiryDate) == ExpiryStatus.expired,
    };
  }

  bool _matchesCategory(ProductModel item) {
    if (_category == null || _category!.trim().isEmpty) return true;
    return item.category.trim().toLowerCase() == _category!.trim().toLowerCase();
  }

  List<String> _buildCategoryOptions(List<ProductModel> items) {
    final Set<String> seen = <String>{};
    final List<String> options = <String>[];

    void addOption(String value) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) options.add(trimmed);
    }

    for (final c in ExpiryHelper.categories) {
      addOption(c);
    }
    for (final item in items) {
      addOption(item.category);
    }
    if (_category != null) addOption(_category!);
    return options;
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFilter = _searchController.text.trim().isNotEmpty ||
        _category != null ||
        _statusFilter != ProductStatusFilter.all;

    final body = Column(
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              labelText: 'Cari nama atau merek',
              prefixIcon: const Icon(Icons.search),
              border: const OutlineInputBorder(),
              suffixIcon: _searchController.text.isNotEmpty
                  ? IconButton(
                      tooltip: 'Hapus pencarian',
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        _debounce?.cancel();
                        _searchController.clear();
                        setState(() {});
                        _load();
                      },
                    )
                  : null,
            ),
            onChanged: _onSearchChanged,
            onSubmitted: (_) {
              _debounce?.cancel();
              _load();
            },
          ),
        ),
        Expanded(
          child: Consumer<ProductProvider>(
            builder: (context, product, _) {
              final categoryOptions = _buildCategoryOptions(product.items);
              final String? selectedCategory = _category == null
                  ? null
                  : categoryOptions.firstWhere(
                      (c) => c.toLowerCase() == _category!.toLowerCase(),
                      orElse: () => _category!,
                    );

              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: DropdownButtonFormField<String?>(
                      key: ValueKey<String?>(selectedCategory),
                      initialValue: selectedCategory,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                      ),
                      items: <DropdownMenuItem<String?>>[
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Semua kategori'),
                        ),
                        ...categoryOptions.map(
                          (category) => DropdownMenuItem<String?>(
                            value: category,
                            child: Text(category),
                          ),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() => _category = value);
                      },
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      children: ProductStatusFilter.values.map((filter) {
                        final selected = _statusFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                          child: ChoiceChip(
                            label: Text(filter.label),
                            selected: selected,
                            onSelected: (_) => setState(() => _statusFilter = filter),
                            visualDensity: VisualDensity.compact,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  Expanded(child: _buildListBody(product, hasFilter)),
                ],
              );
            },
          ),
        ),
      ],
    );

    if (widget.embedded) return body;

    return Scaffold(
      appBar: AppBar(title: const Text('Produk Saya')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAndRefresh('/product-form'),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: body,
    );
  }

  Widget _buildListBody(ProductProvider product, bool hasFilter) {
    if (product.loading && product.items.isEmpty) {
      return const LoadingState(message: 'Memuat produk...');
    }
    if (product.error != null && product.items.isEmpty) {
      return ErrorState(message: product.error!, onRetry: () => _load());
    }

    final filtered = product.items
        .where(_matchesCategory)
        .where(_matchesStatus)
        .toList();
    if (filtered.isEmpty) {
      return EmptyState(
        message: hasFilter
            ? 'Tidak ada produk yang sesuai filter'
            : 'Belum ada produk',
        actionLabel: hasFilter ? 'Reset Filter' : 'Tambah',
        onAction: hasFilter ? _clearFilters : () => _openAndRefresh('/product-form'),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(silent: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = filtered[index];
          return _ProductCard(
            product: item,
            onTap: () => _openAndRefresh('/product-detail', arguments: item),
          );
        },
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onTap});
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
    final isFinished = product.usageStatus == 'finished';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProductThumbnail(imageUrl: product.resolvedImageUrl, category: product.category),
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
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isFinished)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.grey.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.grey),
                            ),
                            child: const Text('Sudah Habis', style: TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.w600)),
                          )
                        else
                          StatusBadge(status: status),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${product.brand} • ${product.category}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      ExpiryHelper.remainingLabel(product.expiryDate),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isFinished ? cs.onSurfaceVariant : status.color,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 4,
                        backgroundColor: (isFinished ? Colors.grey : status.color).withValues(alpha: 0.15),
                        valueColor: AlwaysStoppedAnimation<Color>(isFinished ? Colors.grey : status.color),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right, color: cs.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({required this.imageUrl, required this.category});

  final String? imageUrl;
  final String category;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    Widget fallback() {
      return Container(
        width: 56,
        height: 56,
        color: colorScheme.primaryContainer,
        child: Icon(
          ExpiryHelper.categoryIcon(category),
          color: colorScheme.onPrimaryContainer,
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: imageUrl == null
          ? fallback()
          : Image.network(
              imageUrl!,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: 56,
                  height: 56,
                  color: colorScheme.surfaceContainerHighest,
                  child: const Center(
                    child: SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                );
              },
              errorBuilder: (_, _, _) => fallback(),
            ),
    );
  }
}
