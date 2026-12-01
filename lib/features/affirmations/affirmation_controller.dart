import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../data/models/affirmation.dart';
import '../../data/repositories/affirmation_repository.dart';
import '../notifications/manifest_notification_service.dart';

final affirmationRepositoryProvider =
    Provider((ref) => AffirmationRepository());
final affirmationControllerProvider =
    ChangeNotifierProvider<AffirmationController>((ref) {
  final controller =
      AffirmationController(ref.read(affirmationRepositoryProvider));
  controller.load();
  return controller;
});

class AffirmationController extends ChangeNotifier {
  AffirmationController(this._repository);
  final AffirmationRepository _repository;
  final _uuid = const Uuid();
  List<Affirmation> _items = [];
  bool _isLoading = true;
  int _totalCreated = 0;
  int get totalCreated => _totalCreated;

  List<Affirmation> get items => List.unmodifiable(_items);
  List<Affirmation> get activeItems =>
      _items.where((item) => item.isActive).toList();
  bool get isLoading => _isLoading;

  Future<void> load() async {
    _items = await _repository.load();
    final prefs = await SharedPreferences.getInstance();
    _totalCreated =
        prefs.getInt('manifest.stats.totalCreated') ?? _items.length;
    // Migrate older installs once, without losing the lifetime counter later.
    if (!prefs.containsKey('manifest.stats.totalCreated')) {
      await prefs.setInt('manifest.stats.totalCreated', _totalCreated);
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<void> add(String text, String category) async {
    final clean = text.trim();
    if (clean.isEmpty) return;
    _items = [
      Affirmation(
        id: _uuid.v4(),
        text: clean,
        category: category,
        createdAt: DateTime.now(),
      ),
      ..._items,
    ];
    final prefs = await SharedPreferences.getInstance();
    _totalCreated += 1;
    await prefs.setInt('manifest.stats.totalCreated', _totalCreated);
    await _persist();
  }

  Future<void> update(String id, String text, String category) async {
    _items = _items
        .map((item) => item.id == id
            ? item.copyWith(text: text.trim(), category: category)
            : item)
        .toList();
    await _persist();
  }

  Future<void> toggleActive(String id) async {
    _items = _items
        .map((item) =>
            item.id == id ? item.copyWith(isActive: !item.isActive) : item)
        .toList();
    await _persist();
  }

  Future<void> delete(String id) async {
    _items = _items.where((item) => item.id != id).toList();
    await _persist();
  }

  Future<void> _persist() async {
    notifyListeners();
    await _repository.save(_items);
    // Keep the native notification engine's affirmation snapshot current.
    try {
      await ManifestNotificationService.instance
          .syncAffirmations(activeItems.map((item) => item.text).toList());
    } catch (_) {
      // The affirmation editor remains usable if the Android bridge is not yet installed.
    }
  }
}
