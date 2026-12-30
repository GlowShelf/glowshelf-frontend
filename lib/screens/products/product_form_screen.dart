// Anggota 2 - ProductForm: tambah/edit produk sesuai field proposal beserta foto produk opsional.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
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
  static const String _otherCategoryValue = '__other__';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _brandController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _customCategoryController = TextEditingController();
  final ImagePicker _picker = ImagePicker();

  String _category = ExpiryHelper.categories.first;
  bool _isOtherCategory = false;
  String _usageStatus = ExpiryHelper.usageStatuses.first;
  DateTime? _openedDate;
  DateTime? _expiryDate;
  ProductModel? _existing;
  XFile? _pickedImage;
  Uint8List? _pickedImageBytes;
  bool _saving = false;
  bool _expiryError = false;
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
    final existingCategory = args.category.trim();
    if (ExpiryHelper.categories.contains(existingCategory)) {
      _category = existingCategory;
      _isOtherCategory = false;
      _customCategoryController.clear();
    } else if (existingCategory.isNotEmpty) {
      _category = _otherCategoryValue;
      _isOtherCategory = true;
      _customCategoryController.text = existingCategory;
    } else {
      _category = ExpiryHelper.categories.first;
      _isOtherCategory = false;
      _customCategoryController.clear();
    }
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
    _customCategoryController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? picked = await _picker.pickImage(
        source: source,
        // Kompresi otomatis agar foto kamera HP tetap aman untuk batas upload backend (2 MB).
        imageQuality: 80,
        maxWidth: 1024,
      );
      if (picked == null) return;

      final Uint8List bytes = await picked.readAsBytes();
      if (!mounted) return;
      setState(() {
        _pickedImage = picked;
        _pickedImageBytes = bytes;
      });
    } catch (_) {
      if (!mounted) return;
      final String sourceLabel =
          source == ImageSource.camera ? 'kamera' : 'galeri';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tidak dapat mengambil foto dari $sourceLabel.'),
        ),
      );
    }
  }

  Future<void> _showImageSourceSheet() async {
    if (_saving) return;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Ambil dari Kamera'),
                subtitle: const Text('Gunakan kamera HP untuk foto langsung'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Pilih dari Galeri'),
                subtitle: const Text('Pilih foto yang sudah ada di perangkat'),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _pickImage(ImageSource.gallery);
                },
              ),
              if (_pickedImage != null || _existing?.resolvedImageUrl != null)
                ListTile(
                  leading: Icon(
                    Icons.delete_outline,
                    color: Theme.of(context).colorScheme.error,
                  ),
                  title: Text(
                    _pickedImage != null
                        ? 'Hapus pilihan foto'
                        : 'Foto saat ini akan dipertahankan saat disimpan',
                  ),
                  enabled: _pickedImage != null,
                  onTap: _pickedImage == null
                      ? null
                      : () {
                          Navigator.of(sheetContext).pop();
                          _clearPickedImage();
                        },
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }

  void _clearPickedImage() {
    setState(() {
      _pickedImage = null;
      _pickedImageBytes = null;
    });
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
        _expiryError = false;
      } else {
        _openedDate = picked;
      }
    });
  }

  Future<void> _submit() async {
    final bool validForm = _formKey.currentState!.validate();
    final bool missingExpiry = _expiryDate == null;
    if (missingExpiry) {
      setState(() => _expiryError = true);
    }

    if (!validForm || missingExpiry) {
      if (missingExpiry) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tanggal kedaluwarsa wajib dipilih')),
        );
      }
      return;
    }

    final String resolvedCategory = _isOtherCategory
        ? _customCategoryController.text.trim()
        : _category.trim();
    if (resolvedCategory.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kategori wajib diisi')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final DateFormat formatter = DateFormat('yyyy-MM-dd');
    final Map<String, dynamic> payload = <String, dynamic>{
      'product_name': _nameController.text.trim(),
      'brand': _brandController.text.trim(),
      'category': resolvedCategory,
      'opened_date': _openedDate == null ? null : formatter.format(_openedDate!),
      'expiry_date': formatter.format(_expiryDate!),
      'usage_status': _usageStatus,
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    };

    final ProductProvider provider = context.read<ProductProvider>();
    final bool isEdit = _existing != null;
    final bool ok = isEdit
        ? await provider.updateProduct(
            _existing!.id,
            payload,
            imageFile: _pickedImage,
          )
        : await provider.createProduct(
            payload,
            imageFile: _pickedImage,
          );

    if (!mounted) return;
    setState(() => _saving = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.mutationError ?? 'Gagal menyimpan produk'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEdit
              ? 'Produk berhasil diperbarui'
              : 'Produk berhasil ditambahkan',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  Widget _buildImagePreview(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String? existingUrl = _existing?.resolvedImageUrl;

    Widget content;
    if (_pickedImageBytes != null) {
      content = Image.memory(
        _pickedImageBytes!,
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
      );
    } else if (existingUrl != null) {
      content = Image.network(
        existingUrl,
        width: double.infinity,
        height: 180,
        fit: BoxFit.cover,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return const SizedBox(
            height: 180,
            child: Center(child: CircularProgressIndicator()),
          );
        },
        errorBuilder: (_, _, _) => _buildImagePlaceholder(
          theme,
          colorScheme,
          label: 'Foto produk tidak dapat dimuat',
        ),
      );
    } else {
      content = _buildImagePlaceholder(
        theme,
        colorScheme,
        label: 'Belum ada foto produk',
      );
    }

    return Semantics(
      button: true,
      label: 'Pilih atau ambil foto produk',
      child: InkWell(
        onTap: _saving ? null : _showImageSourceSheet,
        borderRadius: BorderRadius.circular(12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            width: double.infinity,
            height: 180,
            color: colorScheme.surfaceContainerHighest,
            child: Stack(
              fit: StackFit.expand,
              children: <Widget>[
                content,
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Material(
                    color: colorScheme.surface.withValues(alpha: 0.9),
                    shape: const CircleBorder(),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Icon(
                        Icons.add_a_photo_outlined,
                        size: 20,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder(
    ThemeData theme,
    ColorScheme colorScheme, {
    required String label,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.spa_outlined,
            size: 48,
            color: colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final DateFormat formatter = DateFormat('dd MMM yyyy');
    final Color errorColor = colorScheme.error;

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
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  'Foto Produk (Opsional)',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                _buildImagePreview(context),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _saving ? null : _showImageSourceSheet,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: Text(
                    _pickedImage != null || _existing?.resolvedImageUrl != null
                        ? 'Ganti Foto Produk'
                        : 'Pilih / Ambil Foto Produk',
                  ),
                ),
                if (_pickedImage != null) ...<Widget>[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: _saving ? null : _clearPickedImage,
                      icon: Icon(Icons.delete_outline, color: errorColor),
                      label: Text(
                        'Hapus Pilihan Foto',
                        style: TextStyle(color: errorColor),
                      ),
                    ),
                  ),
                ],
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Sumber foto: Kamera atau Galeri. Foto dikompresi otomatis (maks. 1024px, kualitas 80%) agar aman untuk unggah.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nameController,
                  validator: (value) =>
                      Validators.required(value, 'Nama produk'),
                  decoration: const InputDecoration(
                    labelText: 'Nama Produk *',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _brandController,
                  validator: (value) => Validators.required(value, 'Merek'),
                  decoration: const InputDecoration(
                    labelText: 'Merek *',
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
                  items: <DropdownMenuItem<String>>[
                    ...ExpiryHelper.categories.map(
                      (category) => DropdownMenuItem<String>(
                        value: category,
                        child: Text(category),
                      ),
                    ),
                    const DropdownMenuItem<String>(
                      value: _otherCategoryValue,
                      child: Text('Lainnya...'),
                    ),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      _category = value;
                      _isOtherCategory = value == _otherCategoryValue;
                      if (!_isOtherCategory) {
                        _customCategoryController.clear();
                      }
                    });
                  },
                ),
                if (_isOtherCategory) ...<Widget>[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _customCategoryController,
                    textCapitalization: TextCapitalization.words,
                    validator: (value) {
                      if (!_isOtherCategory) return null;
                      final text = value?.trim() ?? '';
                      if (text.isEmpty) return 'Kategori wajib diisi';
                      if (text.length > 50) return 'Kategori maksimal 50 karakter';
                      return null;
                    },
                    decoration: const InputDecoration(
                      labelText: 'Kategori Lainnya *',
                      hintText: 'Contoh: Eye Cream',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tanggal Dibuka'),
                  subtitle: Text(
                    _openedDate == null ? '-' : formatter.format(_openedDate!),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      if (_openedDate != null)
                        IconButton(
                          tooltip: 'Hapus tanggal dibuka',
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(() => _openedDate = null),
                        ),
                      const Icon(Icons.calendar_today),
                    ],
                  ),
                  onTap: () => _pickDate(expiry: false),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Tanggal Kedaluwarsa *',
                    style: _expiryError ? TextStyle(color: errorColor) : null,
                  ),
                  subtitle: Text(
                    _expiryDate == null
                        ? (_expiryError ? 'Wajib dipilih' : '-')
                        : formatter.format(_expiryDate!),
                    style: _expiryError ? TextStyle(color: errorColor) : null,
                  ),
                  trailing: Icon(
                    Icons.calendar_today,
                    color: _expiryError ? errorColor : null,
                  ),
                  onTap: () => _pickDate(expiry: true),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _usageStatus,
                  decoration: const InputDecoration(
                    labelText: 'Kondisi Produk',
                    border: OutlineInputBorder(),
                    helperText:
                        'Produk yang sudah habis tidak akan dihitung sebagai peringatan expired.',
                    helperMaxLines: 2,
                  ),
                  items: ExpiryHelper.usageStatuses
                      .map(
                        (status) => DropdownMenuItem<String>(
                          value: status,
                          child: Text(ExpiryHelper.usageStatusLabel(status)),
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
