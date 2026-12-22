// Anggota 2 - ProductForm: tambah/edit produk sesuai field proposal.
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../providers/product_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../utils/validators.dart';

class ProductFormScreen extends StatefulWidget {
  const ProductFormScreen({super.key});

  @override
  State<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends State<ProductFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  String _category = ExpiryHelper.categories.first;
  String _usageStatus = ExpiryHelper.usageStatuses.first;
  DateTime? _openedDate;
  DateTime? _expiryDate;
  ProductModel? _existing;
  bool _saving = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Object? args = ModalRoute.of(context)?.settings.arguments;
    if (args is! ProductModel) return;

    _existing = args;
    _nameController.text = args.productName;
    _brandController.text = args.brand;
    _notesController.text = args.notes ?? '';
    _category = ExpiryHelper.categories.contains(args.category)
        ? args.category
        : ExpiryHelper.categories.first;
    _usageStatus = ExpiryHelper.usageStatuses.contains(args.usageStatus)
        ? args.usageStatus
        : ExpiryHelper.usageStatuses.first;
    _openedDate = args.openedDate;
    _expiryDate = args.expiryDate;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _brandController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDate({required bool expiry}) async {
    final DateTime now = DateTime.now();
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: (expiry ? _expiryDate : _openedDate) ?? now,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10),
    );
    if (picked == null) return;
    setState(() {
      if (expiry) {
        _expiryDate = picked;
      } else {
        _openedDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_expiryDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tanggal kedaluwarsa wajib dipilih')),
      );
      return;
    }

    setState(() => _saving = true);

    final DateFormat formatter = DateFormat('yyyy-MM-dd');
    final Map<String, dynamic> payload = <String, dynamic>{
      'product_name': _nameController.text.trim(),
      'brand': _brandController.text.trim(),
      'category': _category,
      'opened_date': _openedDate == null ? null : formatter.format(_openedDate!),
      'expiry_date': formatter.format(_expiryDate!),
      'usage_status': _usageStatus,
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    };

    final ProductProvider provider = context.read<ProductProvider>();
    final bool ok = _existing == null
        ? await provider.createProduct(payload)
        : await provider.updateProduct(_existing!.id, payload);

    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final DateFormat formatter = DateFormat('dd MMM yyyy');

    return Scaffold(
      appBar: AppBar(
        title: Text(_existing == null ? 'Tambah Produk' : 'Edit Produk'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              children: <Widget>[
                TextFormField(
                  controller: _nameController,
                  validator: (value) =>
                      Validators.required(value, 'Nama produk'),
                  decoration: const InputDecoration(
                    labelText: 'Nama Produk',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _brandController,
                  validator: (value) => Validators.required(value, 'Merek'),
                  decoration: const InputDecoration(
                    labelText: 'Merek',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Kategori',
                    border: OutlineInputBorder(),
                  ),
                  items: ExpiryHelper.categories
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _category = value);
                  },
                ),
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tanggal Dibuka'),
                  subtitle: Text(
                    _openedDate == null ? '-' : formatter.format(_openedDate!),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _pickDate(expiry: false),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tanggal Kedaluwarsa *'),
                  subtitle: Text(
                    _expiryDate == null ? '-' : formatter.format(_expiryDate!),
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () => _pickDate(expiry: true),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _usageStatus,
                  decoration: const InputDecoration(
                    labelText: 'Status Pemakaian',
                    border: OutlineInputBorder(),
                  ),
                  items: ExpiryHelper.usageStatuses
                      .map(
                        (status) => DropdownMenuItem<String>(
                          value: status,
                          child: Text(status),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setState(() => _usageStatus = value);
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Catatan',
                    border: OutlineInputBorder(),
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(_existing == null ? 'Simpan' : 'Perbarui'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
