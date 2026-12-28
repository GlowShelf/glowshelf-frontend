// Anggota 2 - RoutineForm: tambah/edit rutinitas Pagi (AM) & Malam (PM).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/product_model.dart';
import '../../models/routine.dart';
import '../../providers/product_provider.dart';
import '../../providers/routine_provider.dart';

class RoutineFormScreen extends StatefulWidget {
  const RoutineFormScreen({super.key});

  @override
  State<RoutineFormScreen> createState() => _RoutineFormScreenState();
}

class _RoutineFormScreenState extends State<RoutineFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _stepOrderController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  int? _selectedProductId;
  String _timeOfDay = 'AM';
  Routine? _existing;
  bool _saving = false;
  bool _stepOrderEdited = false;
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final Object? args = ModalRoute.of(context)?.settings.arguments;
    final RoutineProvider routineProvider = context.read<RoutineProvider>();

    if (args is Routine) {
      _existing = args;
      _selectedProductId = args.productId;
      _timeOfDay = args.timeOfDay == 'PM' ? 'PM' : 'AM';
      _stepOrderController.text = args.stepOrder.toString();
      _notesController.text = args.notes ?? '';
      _stepOrderEdited = true;
    } else {
      if (args is String && args.trim().toUpperCase() == 'PM') {
        _timeOfDay = 'PM';
      } else {
        _timeOfDay = 'AM';
      }
      _stepOrderController.text =
          routineProvider.nextStepOrder(_timeOfDay).toString();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ProductProvider productProvider = context.read<ProductProvider>();
      productProvider.loadProducts(silent: productProvider.items.isNotEmpty);
    });
  }

  @override
  void dispose() {
    _stepOrderController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _openAddProduct() async {
    await Navigator.of(context).pushNamed('/product-form');
    if (!mounted) return;
    await context.read<ProductProvider>().loadProducts();
  }

  String? _validateStepOrder(String? value) {
    final String text = value?.trim() ?? '';
    if (text.isEmpty) return 'Urutan step wajib diisi';
    final int? parsed = int.tryParse(text);
    if (parsed == null || parsed < 1) {
      return 'Urutan step harus berupa angka minimal 1';
    }
    return null;
  }

  String? _validateNotes(String? value) {
    final String text = value?.trim() ?? '';
    if (text.length > 255) {
      return 'Catatan maksimal 255 karakter';
    }
    return null;
  }

  Future<void> _submit(List<ProductModel> products) async {
    if (!_formKey.currentState!.validate()) return;

    final bool hasSelectedProduct =
        products.any((product) => product.id == _selectedProductId);
    if (!hasSelectedProduct || _selectedProductId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih produk terlebih dahulu')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final Map<String, dynamic> payload = <String, dynamic>{
      'product_id': _selectedProductId,
      'time_of_day': _timeOfDay,
      'step_order': int.parse(_stepOrderController.text.trim()),
      'notes': _notesController.text.trim().isEmpty
          ? null
          : _notesController.text.trim(),
    };

    final RoutineProvider provider = context.read<RoutineProvider>();
    final bool isEdit = _existing != null;
    final bool ok = isEdit
        ? await provider.updateRoutine(_existing!.id, payload)
        : await provider.createRoutine(payload);

    if (!mounted) return;
    setState(() => _saving = false);

    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.mutationError ?? 'Gagal menyimpan rutinitas'),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isEdit
              ? 'Rutinitas berhasil diperbarui'
              : 'Rutinitas berhasil ditambahkan',
        ),
      ),
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final bool isEdit = _existing != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Edit Rutinitas' : 'Tambah Rutinitas'),
      ),
      body: SafeArea(
        child: Consumer<ProductProvider>(
          builder: (context, productProvider, _) {
            final List<ProductModel> products = productProvider.items;
            final int? validSelectedProductId = products.any(
              (product) => product.id == _selectedProductId,
            )
                ? _selectedProductId
                : null;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    if (productProvider.loading && products.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: <Widget>[
                            SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 12),
                            Text('Memuat daftar produk...'),
                          ],
                        ),
                      )
                    else if (products.isEmpty && productProvider.error != null)
                      Card(
                        color: colorScheme.errorContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                'Daftar produk gagal dimuat: ${productProvider.error}',
                                style: TextStyle(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => productProvider.loadProducts(),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Muat Ulang Produk'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (products.isEmpty)
                      Card(
                        color: colorScheme.secondaryContainer,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Icon(
                                    Icons.info_outline,
                                    color: colorScheme.onSecondaryContainer,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      'Belum ada produk skincare. Tambahkan produk terlebih dahulu agar dapat dipilih untuk rutinitas.',
                                      style: TextStyle(
                                        color: colorScheme.onSecondaryContainer,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              FilledButton.tonalIcon(
                                onPressed: _openAddProduct,
                                icon: const Icon(Icons.add),
                                label: const Text('Tambah Produk'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      DropdownButtonFormField<int>(
                        key: ValueKey<String>(
                          '${validSelectedProductId ?? 'none'}_${products.length}',
                        ),
                        initialValue: validSelectedProductId,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Pilih Produk *',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                          border: OutlineInputBorder(),
                        ),
                        items: products
                            .map(
                              (product) => DropdownMenuItem<int>(
                                value: product.id,
                                child: Text(
                                  '${product.productName} (${product.brand})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(),
                        validator: (value) =>
                            value == null ? 'Produk wajib dipilih' : null,
                        onChanged: (value) {
                          setState(() => _selectedProductId = value);
                        },
                      ),
                    const SizedBox(height: 20),
                    Text(
                      'Waktu Rutinitas *',
                      style: theme.textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const <ButtonSegment<String>>[
                        ButtonSegment<String>(
                          value: 'AM',
                          label: Text('Pagi (AM)'),
                          icon: Icon(Icons.wb_sunny_outlined),
                        ),
                        ButtonSegment<String>(
                          value: 'PM',
                          label: Text('Malam (PM)'),
                          icon: Icon(Icons.nights_stay_outlined),
                        ),
                      ],
                      selected: <String>{_timeOfDay},
                      onSelectionChanged: (selection) {
                        final String nextTime = selection.first;
                        setState(() {
                          _timeOfDay = nextTime;
                          if (!isEdit && !_stepOrderEdited) {
                            final int suggested = context
                                .read<RoutineProvider>()
                                .nextStepOrder(nextTime);
                            _stepOrderController.text = suggested.toString();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 20),
                    TextFormField(
                      controller: _stepOrderController,
                      keyboardType: TextInputType.number,
                      inputFormatters: <TextInputFormatter>[
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      validator: _validateStepOrder,
                      onChanged: (_) => _stepOrderEdited = true,
                      decoration: const InputDecoration(
                        labelText: 'Urutan Step *',
                        hintText: 'Contoh: 1',
                        helperText: 'Angka mulai dari 1 (urutan pemakaian)',
                        prefixIcon: Icon(Icons.format_list_numbered),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _notesController,
                      maxLines: 3,
                      maxLength: 255,
                      validator: _validateNotes,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (Opsional)',
                        hintText: 'Contoh: Gunakan 2 tetes setelah toner',
                        border: OutlineInputBorder(),
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: (_saving || products.isEmpty)
                            ? null
                            : () => _submit(products),
                        child: _saving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Text(isEdit ? 'Perbarui' : 'Simpan'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
