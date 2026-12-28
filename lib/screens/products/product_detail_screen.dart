// Anggota 2 - ProductDetail: detail produk, foto, edit, dan hapus konfirmasi.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_badge.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModel? _product;
  int? _productId;
  bool _loading = true;
  String? _loadError;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is ProductModel) {
      _product = args;
      _productId = args.id;
      _loading = false;
    } else if (args is int) {
      _productId = args;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(args);
      });
    } else {
      _loading = false;
    }
  }

  Future<void> _load(int id) async {
    setState(() {
      _loading = true;
      _loadError = null;
    });

    final ProductProvider provider = context.read<ProductProvider>();
    final ProductModel? product = await provider.getProduct(id);
    if (!mounted) return;
    setState(() {
      if (product != null) {
        _product = product;
      } else {
        _loadError = provider.mutationError ?? 'Produk tidak ditemukan';
      }
      _loading = false;
    });
  }

  Future<void> _delete() async {
    final ProductModel? product = _product;
    if (product == null) return;

    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus produk?'),
        content: Text('${product.productName} akan dihapus permanen.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;
    final ProductProvider provider = context.read<ProductProvider>();
    final bool ok = await provider.deleteProduct(product.id);
    if (!mounted) return;

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.mutationError ?? 'Gagal menghapus produk'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Produk berhasil dihapus')),
    );
    Navigator.of(context).pop(true);
  }

  Widget _buildProductImage(BuildContext context, String? imageUrl) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    Widget fallback(String label) {
      return Container(
        width: double.infinity,
        height: 220,
        color: colorScheme.primaryContainer,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              Icons.spa_outlined,
              size: 56,
              color: colorScheme.onPrimaryContainer,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
              ),
            ),
          ],
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: imageUrl == null
          ? fallback('Belum ada foto produk')
          : Image.network(
              imageUrl,
              width: double.infinity,
              height: 220,
              fit: BoxFit.cover,
              loadingBuilder: (context, child, loadingProgress) {
                if (loadingProgress == null) return child;
                return Container(
                  width: double.infinity,
                  height: 220,
                  color: colorScheme.surfaceContainerHighest,
                  child: const Center(child: CircularProgressIndicator()),
                );
              },
              errorBuilder: (_, _, _) =>
                  fallback('Foto produk tidak dapat dimuat'),
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const LoadingState(message: 'Memuat detail...'),
      );
    }

    if (_loadError != null && _product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: ErrorState(
          message: _loadError!,
          onRetry: _productId == null ? null : () => _load(_productId!),
        ),
      );
    }

    final ProductModel? product = _product;
    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const EmptyState(message: 'Produk tidak ditemukan'),
      );
    }

    final DateFormat formatter = DateFormat('dd MMM yyyy');
    final ExpiryStatus status = ExpiryHelper.status(product.expiryDate);
    final String remainingLabel =
        ExpiryHelper.remainingLabel(product.expiryDate);

    return Scaffold(
      appBar: AppBar(
        title: Text(product.productName),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit Produk',
            icon: const Icon(Icons.edit),
            onPressed: () async {
              final Object? updated = await Navigator.of(context).pushNamed(
                '/product-form',
                arguments: product,
              );
              if (!mounted || updated != true) return;
              _load(product.id);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          _buildProductImage(context, product.resolvedImageUrl),
          const SizedBox(height: 16),
          Row(
            children: <Widget>[
              const Text('Status: '),
              StatusBadge(status: status),
              const SizedBox(width: 8),
              Text(
                '($remainingLabel)',
                style: TextStyle(
                  color: status.color,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _DetailRow(label: 'Merek', value: product.brand),
          _DetailRow(label: 'Kategori', value: product.category),
          _DetailRow(
            label: 'Tanggal Dibuka',
            value: product.openedDate == null
                ? '-'
                : formatter.format(product.openedDate!),
          ),
          _DetailRow(
            label: 'Tanggal Kedaluwarsa',
            value: '${formatter.format(product.expiryDate)} ($remainingLabel)',
          ),
          _DetailRow(
            label: 'Status Pemakaian',
            value: ExpiryHelper.usageStatusLabel(product.usageStatus),
          ),
          _DetailRow(label: 'Catatan', value: product.notes ?? '-'),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: FilledButton.icon(
          onPressed: _delete,
          icon: const Icon(Icons.delete_outline),
          label: const Text('Hapus Produk'),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}
