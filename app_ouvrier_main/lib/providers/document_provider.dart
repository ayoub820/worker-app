import 'package:flutter/foundation.dart';
import '../repositories/document_repository.dart';
import '../models/document_model.dart';

/// Document hub state: list, categories, search, offline flag.
class DocumentProvider with ChangeNotifier {
  final DocumentRepository _repo;
  DocumentProvider({required DocumentRepository repo}) : _repo = repo;

  List<DocumentModel> _documents = [];
  List<String> _categories = [];
  bool _isLoading = false;
  String? _error;

  List<DocumentModel> get documents => _documents;
  List<String> get categories => _categories;
  bool get isLoading => _isLoading;
  String? get error => _error;

  /* ----------------------------- API ------------------------------- */
  Future<void> loadDocuments() async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _documents = await _repo.getDocuments(limit: 100); // first batch
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> loadCategories() async {
    try {
      _categories = await _repo.getCategories();
      notifyListeners();
    } catch (e) {
      debugPrint('Failed to load categories: $e');
    }
  }

  Future<DocumentModel> getDocumentDetail(int id) async =>
      await _repo.getDocumentDetail(id);
  /* ---------------------------- helpers ---------------------------- */
  void clearError() {
    _error = null;
    notifyListeners();
  }
}
