// Anggota 2 - ProductDetail: detail produk, foto, edit, aksi cepat, dan hapus konfirmasi.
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
  bool _actionLoading = false;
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

  Future<void> _quickUpdate({
    required String usageStatus,
    DateTime? openedDate,
    required String successMessage,
  }) async {
    final product = _product;
    if (product == null || _actionLoading) return;

    setState(() => _actionLoading = true);
    final provider = context.read<ProductProvider>();
    final DateFormat fmt = DateFormat('yyyy-MM-dd');
    final payload = <String, dynamic>{
      'product_name': product.productName,
      'brand': product.brand,
      'category': product.category,
      'opened_date': openedDate == null ? null : fmt.format(openedDate),
      'expiry_date': fmt.format(product.expiryDate),
      'usage_status': usageStatus,
      'notes': product.notes,
    };

    final ok = await provider.updateProduct(product.id, payload);
    if (!mounted) return;

    if (!ok) {
      setState(() => _actionLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(provider.mutationError ?? 'Gagal memperbarui status produk')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(successMessage)));
    await _load(product.id);
    if (mounted) setState(() => _actionLoading = false);
  }

  Future<void> _markAsOpened() async {
    final product = _product;
    if (product == null) return;
    await _quickUpdate(
      usageStatus: 'opened',
      openedDate: product.openedDate ?? DateTime.now(),
      successMessage: 'Produk ditandai sedang dipakai',
    );
  }

  Future<void> _markAsFinished() async {
    final product = _product;
    if (product == null) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Tandai produk habis?'),
        content: Text('${product.productName} akan ditandai sebagai habis.'),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: const Text('Batal')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: const Text('Tandai Habis')),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    await _quickUpdate(
      usageStatus: 'finished',
      openedDate: product.openedDate,
      successMessage: 'Produk ditandai habis',
    );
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
        SnackBar(content: Text(provider.mutationError ?? 'Gagal menghapus produk')),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Produk berhasil dihapus')),
    );
    Navigator.of(context).pop(true);
  }

  void _openImageViewer(String imageUrl, String title) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (ctx) {
        return Dialog(
          insetPadding: const EdgeInsets.all(12),
          backgroundColor: Colors.black,
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Positioned.fill(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: Image.network(
                    imageUrl,
                    fit: BoxFit.contain,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      return const Center(child: CircularProgressIndicator());
                    },
                    errorBuilder: (_, __, ___) => const Center(
                      child: Icon(Icons.broken_image_outlined, color: Colors.white70, size: 56),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                left: 8,
                right: 8,
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, color: Colors.white),
                      tooltip: 'Tutup',
                    ),
                  ],
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 12,
                child: Text(
                  'Cubit untuk zoom, geser untuk melihat detail',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildProductImage(BuildContext context, ProductModel product) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final imageUrl = product.resolvedImageUrl;

    Widget fallback(String label, {IconData icon = Icons.spa_outlined}) {
      return Container(
        width: double.infinity,
        height: 240,
        color: colorScheme.primaryContainer,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, size: 56, color: colorScheme.onPrimaryContainer),
            const SizedBox(height: 8),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onPrimaryContainer),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    final image = imageUrl == null
        ? fallback('Belum ada foto produk', icon: ExpiryHelper.categoryIcon(product.category))
        : Image.network(
            imageUrl,
            width: double.infinity,
            height: 240,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, loadingProgress) {
              if (loadingProgress == null) return child;
              return Container(
                width: double.infinity,
                height: 240,
                color: colorScheme.surfaceContainerHighest,
                child: const Center(child: CircularProgressIndicator()),
              );
            },
            errorBuilder: (_, __, ___) => fallback(
              'Foto produk tidak dapat dimuat',
              icon: ExpiryHelper.categoryIcon(product.category),
            ),
          );

    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Stack(
        children: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: imageUrl == null ? null : () => _openImageViewer(imageUrl, product.productName),
              child: image,
            ),
          ),
          if (imageUrl != null)
            Positioned(
              right: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.zoom_in, color: Colors.white, size: 16),
                    SizedBox(width: 4),
                    Text('Tap untuk zoom', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ],
                ),
              ),
            ),
        ],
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

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final DateFormat formatter = DateFormat('dd MMM yyyy');
    final ExpiryStatus status = ExpiryHelper.status(product.expiryDate);
    final String remainingLabel = ExpiryHelper.remainingLabel(product.expiryDate);
    final progress = ExpiryHelper.shelfLifeProgress(
      expiryDate: product.expiryDate,
      openedDate: product.openedDate,
    );
    final isFinished = product.usageStatus == 'finished';
    final isOpened = product.usageStatus == 'opened';

    return Scaffold(
      appBar: AppBar(
        title: Text(product.productName),
        actions: <Widget>[
          IconButton(
            tooltip: 'Edit Produk',
            icon: const Icon(Icons.edit_outlined),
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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        children: <Widget>[
          _buildProductImage(context, product),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (isFinished)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.grey.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.grey),
                          ),
                          child: const Text('Habis', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w600, fontSize: 12)),
                        )
                      else
                        StatusBadge(status: status),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          remainingLabel,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isFinished ? cs.onSurfaceVariant : status.color,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Sisa masa pakai', style: theme.textTheme.labelMedium?.copyWith(color: cs.onSurfaceVariant)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: (isFinished ? Colors.grey : status.color).withValues(alpha: 0.14),
                      valueColor: AlwaysStoppedAnimation<Color>(isFinished ? Colors.grey : status.color),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ExpiryHelper.shelfLifeProgressLabel(
                      expiryDate: product.expiryDate,
                      openedDate: product.openedDate,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: (_actionLoading || isOpened || isFinished) ? null : _markAsOpened,
                  icon: const Icon(Icons.play_circle_outline),
                  label: Text(isOpened ? 'Sudah Dibuka' : 'Mulai Pakai'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: (_actionLoading || isFinished) ? null : _markAsFinished,
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(isFinished ? 'Sudah Habis' : 'Tandai Habis'),
                ),
              ),
            ],
          ),
          if (_actionLoading) ...[
            const SizedBox(height: 10),
            const LinearProgressIndicator(minHeight: 2),
          ],
          const SizedBox(height: 12),
          _DetailRow(label: 'Merek', value: product.brand),
          _DetailRow(label: 'Kategori', value: product.category),
          _DetailRow(
            label: 'Tanggal Dibuka',
            value: product.openedDate == null ? '-' : formatter.format(product.openedDate!),
          ),
          _DetailRow(
            label: 'Tanggal Kedaluwarsa',
            value: formatter.format(product.expiryDate),
          ),
          _DetailRow(
            label: 'Kondisi Produk',
            value: ExpiryHelper.usageStatusLabel(product.usageStatus),
          ),
          _DetailRow(label: 'Catatan', value: (product.notes == null || product.notes!.trim().isEmpty) ? '-' : product.notes!),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _actionLoading ? null : _delete,
            icon: Icon(Icons.delete_outline, color: cs.error),
            label: Text('Hapus Produk', style: TextStyle(color: cs.error)),
            style: OutlinedButton.styleFrom(side: BorderSide(color: cs.error.withValues(alpha: 0.5))),
          ),
        ],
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
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        title: Text(label),
        subtitle: Text(value),
      ),
    );
  }
}
