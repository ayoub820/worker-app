import '../core/api/api_client.dart';
import '../core/api/endpoints.dart';
import '../models/document_model.dart';

class DocumentRepository {
  final ApiClient _apiClient;

  DocumentRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  Future<List<DocumentModel>> getDocuments({
    String? category,
    int skip = 0,
    int limit = 100,
  }) async {
    final response = await _apiClient.get(
      ApiEndpoints.documents,
      queryParameters: {
        if (category != null) 'category': category,
        'skip': skip,
        'limit': limit,
      },
    );
    return (response.data as List)
        .map((e) => DocumentModel.fromJson(e))
        .toList();
  }

  Future<DocumentModel> getDocumentDetail(int documentId) async {
    final response = await _apiClient.get(
      ApiEndpoints.documentDetail(documentId),
    );
    return DocumentModel.fromJson(response.data);
  }

  Future<List<String>> getCategories() async {
    final response = await _apiClient.get(ApiEndpoints.documentCategories);
    return List<String>.from(response.data['categories']);
  }
}
