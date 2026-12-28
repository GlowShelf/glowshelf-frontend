// Anggota 2 - state rutinitas skincare: daftar, filter AM/PM, dan CRUD auto-refresh.
import 'package:flutter/foundation.dart';

import '../config/dio_client.dart';
import '../models/routine.dart';
import '../services/routine_service.dart';

class RoutineProvider extends ChangeNotifier {
  RoutineProvider(this._service);

  final RoutineService _service;

  List<Routine> _items = <Routine>[];
  String _selectedTimeOfDay = 'AM';
  bool _loading = false;
  String? _error;
  String? _mutationError;

  List<Routine> get items => List<Routine>.unmodifiable(_items);
  String get selectedTimeOfDay => _selectedTimeOfDay;
  bool get loading => _loading;
  String? get error => _error;
  String? get mutationError => _mutationError;

  List<Routine> get amRoutines => routinesFor('AM');
  List<Routine> get pmRoutines => routinesFor('PM');
  List<Routine> get filteredItems => routinesFor(_selectedTimeOfDay);

  List<Routine> routinesFor(String timeOfDay) {
    final String normalized = timeOfDay.trim().toUpperCase() == 'PM' ? 'PM' : 'AM';
    final List<Routine> filtered = _items
        .where((item) => item.timeOfDay == normalized)
        .toList()
      ..sort(_compareRoutines);
    return List<Routine>.unmodifiable(filtered);
  }

  int nextStepOrder(String timeOfDay) {
    final List<Routine> list = routinesFor(timeOfDay);
    if (list.isEmpty) return 1;
    int maxStep = 0;
    for (final Routine item in list) {
      if (item.stepOrder > maxStep) {
        maxStep = item.stepOrder;
      }
    }
    return maxStep + 1;
  }

  void setTimeOfDay(String timeOfDay) {
    final String normalized = timeOfDay.trim().toUpperCase() == 'PM' ? 'PM' : 'AM';
    if (_selectedTimeOfDay == normalized) return;
    _selectedTimeOfDay = normalized;
    notifyListeners();
  }

  Future<void> loadRoutines({
    String? timeOfDay,
    bool silent = false,
  }) async {
    final String? normalizedFilter = (timeOfDay != null && timeOfDay.trim().isNotEmpty)
        ? (timeOfDay.trim().toUpperCase() == 'PM' ? 'PM' : 'AM')
        : null;

    if (!silent) {
      _loading = true;
      _error = null;
      notifyListeners();
    }

    try {
      final List<Routine> fetched = await _service.fetchRoutines(
        timeOfDay: normalizedFilter,
      );

      if (normalizedFilter == null) {
        _items = _sorted(fetched);
      } else {
        final List<Routine> others = _items
            .where((item) => item.timeOfDay != normalizedFilter)
            .toList();
        _items = _sorted(<Routine>[...others, ...fetched]);
      }
      _error = null;
    } on ApiException catch (error) {
      _error = error.message;
      if (!silent && normalizedFilter == null) {
        _items = <Routine>[];
      }
    } catch (_) {
      _error = 'Gagal memuat rutinitas';
      if (!silent && normalizedFilter == null) {
        _items = <Routine>[];
      }
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<Routine?> getRoutine(int id) async {
    _mutationError = null;
    try {
      return await _service.getRoutine(id);
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      notifyListeners();
      return null;
    } catch (_) {
      _mutationError = 'Gagal memuat detail rutinitas';
      notifyListeners();
      return null;
    }
  }

  Future<bool> createRoutine(Map<String, dynamic> payload) {
    return _mutate(() => _service.createRoutine(payload));
  }

  Future<bool> updateRoutine(int id, Map<String, dynamic> payload) {
    return _mutate(() => _service.updateRoutine(id, payload));
  }

  Future<bool> deleteRoutine(int id) async {
    _loading = true;
    _mutationError = null;
    notifyListeners();

    try {
      await _service.deleteRoutine(id);
      _items = _items.where((item) => item.id != id).toList();
      await _refreshSilently();
      return true;
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      return false;
    } catch (_) {
      _mutationError = 'Gagal menghapus rutinitas';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<bool> _mutate(Future<Routine> Function() action) async {
    _loading = true;
    _mutationError = null;
    notifyListeners();

    try {
      final Routine saved = await action();
      final int index = _items.indexWhere((item) => item.id == saved.id);
      final List<Routine> updated = List<Routine>.from(_items);
      if (index == -1) {
        updated.add(saved);
      } else {
        updated[index] = saved;
      }
      _items = _sorted(updated);

      await _refreshSilently();
      return true;
    } on ApiException catch (error) {
      _mutationError = _formatError(error);
      return false;
    } catch (_) {
      _mutationError = 'Gagal menyimpan rutinitas';
      return false;
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  Future<void> _refreshSilently() async {
    try {
      final List<Routine> fetched = await _service.fetchRoutines();
      _items = _sorted(fetched);
    } catch (_) {
      // Abaikan jika refresh latar belakang gagal; daftar lokal sudah diperbarui.
    }
  }

  static List<Routine> _sorted(List<Routine> source) {
    final List<Routine> copy = List<Routine>.from(source);
    copy.sort(_compareRoutines);
    return copy;
  }

  static int _compareRoutines(Routine a, Routine b) {
    final int stepCompare = a.stepOrder.compareTo(b.stepOrder);
    if (stepCompare != 0) return stepCompare;
    return a.id.compareTo(b.id);
  }

  static String _formatError(ApiException error) {
    if (error.details.isNotEmpty) {
      return error.details.join('\n');
    }
    return error.message;
  }
}
