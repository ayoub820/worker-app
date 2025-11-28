import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/document_model.dart';
import '../../constants/app_colors.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});
  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  String? _selectedCategory;
  final _searchCtrl = TextEditingController();
  String _query = '';
  late Future<List<DocumentModel>> _docsFuture;

  @override
  void initState() {
    super.initState();
    _docsFuture = _loadLocalDocs();
    _searchCtrl.addListener(() => setState(() => _query = _searchCtrl.text));
  }

  Future<List<DocumentModel>> _loadLocalDocs() async {
    final jsonStr = await rootBundle.loadString('assets/docs/documents.json');
    final list = json.decode(jsonStr) as List;
    return list.map((e) => DocumentModel.fromLocalJson(e)).toList();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Guidelines & Documents'),
        bottom: _searchBar(),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showCategoryFilter,
            tooltip: 'Filter by category',
          ),
        ],
      ),
      body: FutureBuilder<List<DocumentModel>>(
        future: _docsFuture,
        builder: (_, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          final docs = _filteredList(snap.data!);
          if (docs.isEmpty) {
            return const Center(child: Text('No documents found'));
          }
          return RefreshIndicator(
            onRefresh: () async =>
                setState(() => _docsFuture = _loadLocalDocs()),
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.75,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: docs.length,
              itemBuilder: (_, i) => _DocumentCard(doc: docs[i]),
            ),
          );
        },
      ),
    );
  }

  /* ---------------  ORIGINAL HELPERS --------------- */
  PreferredSizeWidget _searchBar() {
    return PreferredSize(
      preferredSize: const Size.fromHeight(56),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TextField(
          controller: _searchCtrl,
          decoration: InputDecoration(
            hintText: 'Search title or description',
            prefixIcon: const Icon(Icons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            contentPadding: EdgeInsets.zero,
          ),
        ),
      ),
    );
  }

  void _showCategoryFilter() {
    final cats = <String>{};
    _docsFuture.then((list) {
      for (final d in list) cats.add(d.category);
      showDialog<String?>(
        context: context,
        builder: (_) => SimpleDialog(
          title: const Text('Filter by category'),
          children: [
            RadioListTile<String?>(
              title: const Text('All categories'),
              value: null,
              groupValue: _selectedCategory,
              onChanged: (v) => Navigator.pop(context, v),
            ),
            ...cats.map(
              (c) => RadioListTile<String?>(
                title: Text(c),
                value: c,
                groupValue: _selectedCategory,
                onChanged: (v) => Navigator.pop(context, v),
              ),
            ),
          ],
        ),
      ).then((val) {
        if (val != null) setState(() => _selectedCategory = val);
      });
    });
  }

  List<DocumentModel> _filteredList(List<DocumentModel> docs) {
    return docs.where((d) {
      final matchesCategory =
          _selectedCategory == null || d.category == _selectedCategory;
      final matchesQuery =
          _query.isEmpty ||
          d.title.toLowerCase().contains(_query.toLowerCase()) ||
          d.description.toLowerCase().contains(_query.toLowerCase());
      return matchesCategory && matchesQuery;
    }).toList();
  }
}

/* ---------------  CARD  (only tap changed) --------------- */
class _DocumentCard extends StatelessWidget {
  final DocumentModel doc;
  const _DocumentCard({required this.doc});

  Future<void> _open(BuildContext context) async {
    final byteData = await DefaultAssetBundle.of(context).load(doc.file!);
    final file = File('${(await getTemporaryDirectory()).path}/${doc.id}.pdf');
    await file.writeAsBytes(byteData.buffer.asUint8List());

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PDFViewerPage(path: file.path, title: doc.title),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: doc.thumbnailUrl != null
                  ? CachedNetworkImage(
                      imageUrl: doc.thumbnailUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          const Center(child: CircularProgressIndicator()),
                      errorWidget: (_, __, ___) => _placeholder(),
                    )
                  : _placeholder(),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      doc.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      doc.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        doc.category,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      color: Colors.grey[200],
      child: const Center(
        child: Icon(Icons.picture_as_pdf, size: 48, color: Colors.grey),
      ),
    );
  }
}

/* ---------------  PDF VIEWER --------------- */
class PDFViewerPage extends StatelessWidget {
  final String path;
  final String title;
  const PDFViewerPage({required this.path, required this.title, super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PDFView(filePath: path),
    );
  }
}
