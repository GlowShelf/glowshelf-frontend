// Anggota 2 - RoutineList: daftar rutinitas Pagi (AM) & Malam (PM) terurut berdasarkan step.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/routine.dart';
import '../../providers/routine_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';

class RoutineListScreen extends StatefulWidget {
  const RoutineListScreen({super.key});

  @override
  State<RoutineListScreen> createState() => _RoutineListScreenState();
}

class _RoutineListScreenState extends State<RoutineListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  String get _activeTimeOfDay => _tabController.index == 0 ? 'AM' : 'PM';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RoutineProvider>().setTimeOfDay(_activeTimeOfDay);
      _load();
    });
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (_tabController.indexIsChanging || !mounted) return;
    context.read<RoutineProvider>().setTimeOfDay(_activeTimeOfDay);
  }

  Future<void> _load({String? timeOfDay, bool silent = false}) {
    return context.read<RoutineProvider>().loadRoutines(
          timeOfDay: timeOfDay,
          silent: silent,
        );
  }

  Future<void> _openForm({Object? arguments}) async {
    await Navigator.of(context).pushNamed('/routine-form', arguments: arguments);
    if (!mounted) return;
    await _load(silent: true);
  }

  Future<void> _deleteRoutine(Routine routine) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus rutinitas?'),
        content: Text(
          'Step ${routine.stepOrder} - ${routine.productName} (${routine.timeOfDay}) '
          'akan dihapus dari daftar rutinitas.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm != true || !mounted) return;

    final RoutineProvider provider = context.read<RoutineProvider>();
    final bool ok = await provider.deleteRoutine(routine.id);
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Rutinitas berhasil dihapus'
              : (provider.mutationError ?? 'Gagal menghapus rutinitas'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rutinitas Pagi & Malam'),
        bottom: TabBar(
          controller: _tabController,
          tabs: const <Widget>[
            Tab(
              icon: Icon(Icons.wb_sunny_outlined),
              text: 'Pagi (AM)',
            ),
            Tab(
              icon: Icon(Icons.nights_stay_outlined),
              text: 'Malam (PM)',
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Tambah rutinitas',
        onPressed: () => _openForm(arguments: _activeTimeOfDay),
        child: const Icon(Icons.add),
      ),
      body: Consumer<RoutineProvider>(
        builder: (context, provider, _) {
          return TabBarView(
            controller: _tabController,
            children: <Widget>[
              _buildTabBody(provider, 'AM'),
              _buildTabBody(provider, 'PM'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildTabBody(RoutineProvider provider, String timeOfDay) {
    if (provider.loading && provider.items.isEmpty) {
      return const LoadingState(message: 'Memuat rutinitas...');
    }

    if (provider.error != null && provider.items.isEmpty) {
      return ErrorState(
        message: provider.error!,
        onRetry: () => _load(),
      );
    }

    final List<Routine> routines = provider.routinesFor(timeOfDay);
    final String timeLabel = timeOfDay == 'AM' ? 'Pagi (AM)' : 'Malam (PM)';

    if (routines.isEmpty) {
      return RefreshIndicator(
        onRefresh: () => _load(timeOfDay: timeOfDay, silent: true),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: EmptyState(
                message: 'Belum ada rutinitas $timeLabel',
                actionLabel: 'Tambah Rutinitas',
                onAction: () => _openForm(arguments: timeOfDay),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _load(timeOfDay: timeOfDay, silent: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
        itemCount: routines.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final Routine item = routines[index];
          return _RoutineCard(
            routine: item,
            onEdit: () => _openForm(arguments: item),
            onDelete: () => _deleteRoutine(item),
          );
        },
      ),
    );
  }
}

class _RoutineCard extends StatelessWidget {
  const _RoutineCard({
    required this.routine,
    required this.onEdit,
    required this.onDelete,
  });

  final Routine routine;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String subtitleText = <String>[
      if (routine.brand.isNotEmpty) routine.brand,
      if (routine.category.isNotEmpty) routine.category,
    ].join(' • ');

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Step ${routine.stepOrder}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: colorScheme.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'Edit rutinitas',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Hapus rutinitas',
                  icon: Icon(
                    Icons.delete_outline,
                    color: colorScheme.error,
                  ),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              routine.productName.isNotEmpty
                  ? routine.productName
                  : 'Produk #${routine.productId}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (subtitleText.isNotEmpty) ...<Widget>[
              const SizedBox(height: 4),
              Text(
                subtitleText,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            if (routine.notes != null && routine.notes!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.notes_outlined,
                      size: 16,
                      color: colorScheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        routine.notes!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
