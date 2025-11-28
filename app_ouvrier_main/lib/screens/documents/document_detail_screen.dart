import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import '../../models/document_model.dart';
import '../../providers/document_provider.dart';
import '../../constants/app_colors.dart';

/// Full document viewer: cover image, meta, PDF launch, share, offline banner.
class DocumentDetailScreen extends StatefulWidget {
  const DocumentDetailScreen({super.key});

  static Route<dynamic> route(int docId) {
    return MaterialPageRoute(
      builder: (_) => const DocumentDetailScreen(),
      settings: RouteSettings(arguments: docId),
    );
  }

  @override
  State<DocumentDetailScreen> createState() => _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends State<DocumentDetailScreen> {
  late final int _docId;
  DocumentModel? _doc;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _docId = ModalRoute.of(context)!.settings.arguments as int;
    _load();
  }

  Future<void> _load() async {
    try {
      final doc = await context.read<DocumentProvider>().getDocumentDetail(
        _docId,
      );
      setState(() {
        _doc = doc;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Document')),
        body: Center(child: Text('Error: $_error')),
      );
    }
    final doc = _doc!;
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.share),
            onPressed: () => _share(doc),
          ),
          IconButton(
            icon: const Icon(Icons.open_in_browser),
            onPressed: () => _launch(doc),
          ),
        ],
      ),
      body: Stack(
        children: [
          // Hero cover image
          Positioned.fill(
            child: Hero(
              tag: 'doc_cover_$_docId',
              child: CachedNetworkImage(
                imageUrl: doc.thumbnailUrl ?? '',
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: Colors.grey[200]),
                errorWidget: (_, __, ___) => _placeholder(),
              ),
            ),
          ),

          // Gradient scrim
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                ),
              ),
            ),
          ),

          // Content
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(24),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // chip row
                  Row(
                    children: [
                      Chip(
                        backgroundColor: AppColors.primary.withValues(
                          alpha: 0.15,
                        ),
                        label: Text(
                          doc.category,
                          style: TextStyle(
                            color: AppColors.primary,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (doc.fileUrl != null)
                        ElevatedButton.icon(
                          onPressed: () => _launch(doc),
                          icon: const Icon(Icons.picture_as_pdf, size: 18),
                          label: const Text('Open PDF'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // title
                  Text(
                    doc.title,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // description
                  Text(
                    doc.description,
                    style: Theme.of(
                      context,
                    ).textTheme.bodyMedium?.copyWith(color: Colors.grey[700]),
                  ),
                  const SizedBox(height: 24),

                  // meta table
                  _MetaRow('Last updated', '—'), // backend can add field later
                  if (doc.fileUrl != null) _MetaRow('File', 'PDF'),
                  const SizedBox(height: 32),

                  // bottom actions
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close),
                          label: const Text('Close'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: () => _launch(doc),
                          icon: const Icon(Icons.open_in_new),
                          label: const Text('Open'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /* ----------------------------- actions ---------------------------- */
  void _launch(DocumentModel doc) async {
    final url = doc.fileUrl;
    if (url == null) return;
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Could not open document')));
    }
  }

  void _share(DocumentModel doc) {
    Share.share(
      '${doc.title}\n\n${doc.description}\n\nOpen: ${doc.fileUrl ?? ''}',
      subject: 'Safety Guideline: ${doc.title}',
    );
  }

  Widget _placeholder() {
    return Container(
      color: Colors.grey[200],
      child: Center(
        child: Icon(Icons.picture_as_pdf, size: 80, color: Colors.grey[400]),
      ),
    );
  }
}

/* ------------------------------------------------------------------ */
/* Meta row helper                                                    */
/* ------------------------------------------------------------------ */
class _MetaRow extends StatelessWidget {
  final String label;
  final String value;
  const _MetaRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}
