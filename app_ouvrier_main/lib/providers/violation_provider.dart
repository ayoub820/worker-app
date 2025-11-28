import 'package:flutter/foundation.dart';
import '../repositories/violation_repository.dart';
import '../models/violation_model.dart';

class ViolationProvider with ChangeNotifier {
  final ViolationRepository _violationRepo;

  ViolationProvider({required ViolationRepository violationRepo})
    : _violationRepo = violationRepo;

  List<ViolationModel> _violations = [];
  bool _isLoading = false;
  String? _error;
  int _unacknowledgedCount = 0;

  List<ViolationModel> get violations => _violations;
  bool get isLoading => _isLoading;
  String? get error => _error;
  int get unacknowledgedCount => _unacknowledgedCount;

  Future<void> loadViolations() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _violations = await _violationRepo.getViolations();
      await _loadUnacknowledgedCount();
      _isLoading = false;
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> acknowledgeViolation(int violationId) async {
    try {
      await _violationRepo.acknowledgeViolation(violationId);

      // Update local list
      final index = _violations.indexWhere((v) => v.id == violationId);
      if (index != -1) {
        _violations[index] = _violations[index].copyWith(acknowledged: true);
      }

      await _loadUnacknowledgedCount();
      notifyListeners();
    } catch (e) {
      _error = e.toString();
      notifyListeners();
    }
  }

  Future<ViolationModel> getViolationDetail(int id) async =>
      await _violationRepo.getViolationDetail(id);

  Future<void> _loadUnacknowledgedCount() async {
    try {
      _unacknowledgedCount = await _violationRepo.getUnacknowledgedCount();
    } catch (e) {
      debugPrint('Failed to load unacknowledged count: $e');
    }
  }

  void addViolation(ViolationModel violation) {
    _violations.insert(0, violation);
    _unacknowledgedCount++;
    notifyListeners();
  }
}
