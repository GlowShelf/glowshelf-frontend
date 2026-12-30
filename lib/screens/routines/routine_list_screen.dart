// Anggota 2 - RoutineList: daftar rutinitas Pagi (AM) & Malam (PM) terurut berdasarkan step.
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/routine.dart';
import '../../providers/routine_provider.dart';
import '../../utils/expiry_helper.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/error_state.dart';
import '../../widgets/loading_state.dart';

class RoutineListScreen extends StatefulWidget {
  const RoutineListScreen({
    super.key,
    this.embedded = false,
    this.initialTimeOfDay,
  });

  final bool embedded;
  final String? initialTimeOfDay; // 'AM' | 'PM'

  @override
  State<RoutineListScreen> createState() => _RoutineListScreenState();
}

class _RoutineListScreenState extends State<RoutineListScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  bool _initialized = false;

  String get _activeTimeOfDay => _tabController.index == 0 ? 'AM' : 'PM';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final args = widget.embedded ? null : ModalRoute.of(context)?.settings.arguments;
    String initial = widget.initialTimeOfDay?.toUpperCase() == 'PM' ? 'PM' : 'AM';
    if (widget.initialTimeOfDay == null) {
      if (args is String && args.toUpperCase() == 'PM') initial = 'PM';
      if (args is Map && args['time_of_day']?.toString().toUpperCase() == 'PM') {
        initial = 'PM';
      }
    }
    if (initial == 'PM') {
      _tabController.index = 1;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<RoutineProvider>().setTimeOfDay(_activeTimeOfDay);
      _load();
    });
  }

  @override
  void didUpdateWidget(covariant RoutineListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTimeOfDay != oldWidget.initialTimeOfDay &&
        widget.initialTimeOfDay != null) {
      final wantPm = widget.initialTimeOfDay!.toUpperCase() == 'PM';
      final targetIndex = wantPm ? 1 : 0;
      if (_tabController.index != targetIndex) {
        _tabController.animateTo(targetIndex);
        context.read<RoutineProvider>().setTimeOfDay(wantPm ? 'PM' : 'AM');
      }
    }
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
    final tabView = Consumer<RoutineProvider>(
      builder: (context, provider, _) {
        return TabBarView(
          controller: _tabController,
          children: <Widget>[
            _buildTabBody(provider, 'AM'),
            _buildTabBody(provider, 'PM'),
          ],
        );
      },
    );

    if (widget.embedded) {
      final cs = Theme.of(context).colorScheme;
      return Column(
        children: [
          Material(
            color: cs.surface,
            child: TabBar(
              controller: _tabController,
              tabs: const <Widget>[
                Tab(icon: Icon(Icons.wb_sunny_outlined), text: 'Pagi (AM)'),
                Tab(icon: Icon(Icons.nights_stay_outlined), text: 'Malam (PM)'),
              ],
            ),
          ),
          Expanded(child: tabView),
        ],
      );
    }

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
      floatingActionButton: FloatingActionButton.extended(
        tooltip: 'Tambah rutinitas',
        onPressed: () => _openForm(arguments: _activeTimeOfDay),
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: tabView,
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

    final warningCount = routines.where((r) => r.hasProductWarning).length;

    return RefreshIndicator(
      onRefresh: () => _load(timeOfDay: timeOfDay, silent: true),
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
        itemCount: routines.length + (warningCount > 0 ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          if (warningCount > 0 && index == 0) {
            return _RoutineWarningBanner(count: warningCount);
          }
          final Routine item = routines[warningCount > 0 ? index - 1 : index];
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

class _RoutineWarningBanner extends StatelessWidget {
  const _RoutineWarningBanner({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.warning_amber_rounded, color: Colors.red),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '$count produk di rutinitas ini perlu dicek (expired / segera expired / habis).',
              style: theme.textTheme.bodySmall?.copyWith(color: Colors.red.shade700),
            ),
          ),
        ],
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

  Color _statusColor() {
    if (routine.isProductExpired) return Colors.red;
    if (routine.isProductSoon) return Colors.orange;
    if (routine.isProductFinished) return Colors.grey;
    return Colors.transparent;
  }

  String _statusLabel() {
    if (routine.isProductExpired) return 'Expired!';
    if (routine.isProductSoon) return 'Segera Expired';
    if (routine.isProductFinished) return 'Sudah Habis';
    return '';
  }

  IconData _statusIcon() {
    if (routine.isProductExpired) return Icons.error_outline;
    if (routine.isProductSoon) return Icons.warning_amber_rounded;
    if (routine.isProductFinished) return Icons.inventory_2_outlined;
    return Icons.info_outline;
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final String subtitleText = <String>[
      if (routine.brand.isNotEmpty) routine.brand,
      if (routine.category.isNotEmpty) routine.category,
    ].join(' • ');

    final hasWarning = routine.hasProductWarning;
    final statusColor = _statusColor();
    final statusLabel = _statusLabel();

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: hasWarning ? statusColor.withValues(alpha: 0.7) : colorScheme.outlineVariant.withValues(alpha: 0.3),
          width: hasWarning ? 1.2 : 0.8,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
                if (statusLabel.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(_statusIcon(), size: 13, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusLabel,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Spacer(),
                IconButton(
                  tooltip: 'Edit rutinitas',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: onEdit,
                  visualDensity: VisualDensity.compact,
                ),
                IconButton(
                  tooltip: 'Hapus rutinitas',
                  icon: Icon(Icons.delete_outline, color: colorScheme.error),
                  onPressed: onDelete,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    ExpiryHelper.categoryIcon(routine.category),
                    color: colorScheme.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        routine.productName.isNotEmpty
                            ? routine.productName
                            : 'Produk #${routine.productId}',
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      if (subtitleText.isNotEmpty) ...<Widget>[
                        const SizedBox(height: 2),
                        Text(
                          subtitleText,
                          style: theme.textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            if (routine.productStatusWarning != null && routine.productStatusWarning!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: statusColor.withValues(alpha: 0.2)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(_statusIcon(), size: 16, color: statusColor),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        routine.productStatusWarning!,
                        style: theme.textTheme.bodySmall?.copyWith(color: statusColor, fontWeight: FontWeight.w500),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (routine.notes != null && routine.notes!.isNotEmpty) ...<Widget>[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(Icons.notes_outlined, size: 16, color: colorScheme.onSurfaceVariant),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        routine.notes!,
                        style: theme.textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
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
