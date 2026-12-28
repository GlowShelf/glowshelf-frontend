// Anggota 2 - ProductList: tampil, cari nama/merek, dan filter kategori.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/product_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_badge.dart';

class ProductListScreen extends StatefulWidget {
  const ProductListScreen({super.key});

  @override
  State<ProductListScreen> createState() => _ProductListScreenState();
}

class _ProductListScreenState extends State<ProductListScreen> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;
  String? _category;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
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
          category: _category,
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
    setState(() => _category = null);
    _load();
  }

  Future<void> _openAndRefresh(String route, {Object? arguments}) async {
    await Navigator.of(context).pushNamed(route, arguments: arguments);
    if (!mounted) return;
    await _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final bool hasFilter =
        _searchController.text.trim().isNotEmpty || _category != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Produk Saya')),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openAndRefresh('/product-form'),
        child: const Icon(Icons.add),
      ),
      body: Column(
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
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: DropdownButtonFormField<String?>(
              key: ValueKey<String?>(_category),
              initialValue: _category,
              decoration: const InputDecoration(
                labelText: 'Kategori',
                border: OutlineInputBorder(),
              ),
              items: <DropdownMenuItem<String?>>[
                const DropdownMenuItem<String?>(
                  value: null,
                  child: Text('Semua kategori'),
                ),
                ...ExpiryHelper.categories.map(
                  (category) => DropdownMenuItem<String?>(
                    value: category,
                    child: Text(category),
                  ),
                ),
              ],
              onChanged: (value) {
                setState(() => _category = value);
                _load();
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Consumer<ProductProvider>(
              builder: (context, product, _) {
                if (product.loading && product.items.isEmpty) {
                  return const LoadingState(message: 'Memuat produk...');
                }
                if (product.error != null) {
                  return ErrorState(
                    message: product.error!,
                    onRetry: () => _load(),
                  );
                }
                if (product.items.isEmpty) {
                  return EmptyState(
                    message: hasFilter
                        ? 'Tidak ada produk yang sesuai pencarian'
                        : 'Belum ada produk',
                    actionLabel: hasFilter ? 'Reset Filter' : 'Tambah',
                    onAction: hasFilter
                        ? _clearFilters
                        : () => _openAndRefresh('/product-form'),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => _load(silent: true),
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                    itemCount: product.items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final item = product.items[index];
                      final String remaining =
                          ExpiryHelper.remainingLabel(item.expiryDate);
                      return ListTile(
                        leading: _ProductThumbnail(
                          imageUrl: item.resolvedImageUrl,
                        ),
                        title: Text(item.productName),
                        subtitle: Text(
                          '${item.brand} • ${item.category} • $remaining',
                        ),
                        trailing: StatusBadge(
                          status: ExpiryHelper.status(item.expiryDate),
                        ),
                        onTap: () => _openAndRefresh(
                          '/product-detail',
                          arguments: item,
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductThumbnail extends StatelessWidget {
  const _ProductThumbnail({required this.imageUrl});

  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    Widget fallback() {
      return Container(
        width: 48,
        height: 48,
        color: colorScheme.primaryContainer,
        child: Icon(
          Icons.spa_outlined,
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
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: 48,
                  height: 48,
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
