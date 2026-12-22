// Anggota 2 - ProductDetail: detail produk, edit, dan hapus konfirmasi.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/loading_state.dart';
import '../../widgets/status_badge.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key});

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModel? _product;
  bool _loading = true;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is ProductModel) {
      _product = args;
      _loading = false;
    } else if (args is int) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _load(args);
      });
    } else {
      _loading = false;
    }
  }

  Future<void> _load(int id) async {
    final ProductModel? product =
        await context.read<ProductProvider>().getProduct(id);
    if (!mounted) return;
    setState(() {
      _product = product;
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
    final bool ok =
        await context.read<ProductProvider>().deleteProduct(product.id);
    if (!mounted || !ok) return;
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Produk')),
        body: const LoadingState(message: 'Memuat detail...'),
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

    return Scaffold(
      appBar: AppBar(
        title: Text(product.productName),
        actions: <Widget>[
          IconButton(
            icon: const Icon(Icons.edit),
            onPressed: () async {
              await Navigator.of(context).pushNamed(
                '/product-form',
                arguments: product,
              );
              if (!mounted) return;
              _load(product.id);
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          Row(
            children: <Widget>[
              const Text('Status: '),
              StatusBadge(status: status),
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
            value: formatter.format(product.expiryDate),
          ),
          _DetailRow(label: 'Status Pemakaian', value: product.usageStatus),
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
