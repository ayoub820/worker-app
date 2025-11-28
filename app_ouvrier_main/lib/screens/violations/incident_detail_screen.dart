import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:intl/intl.dart';
import '../../providers/violation_provider.dart';
import '../../models/violation_model.dart';
import 'package:share_plus/share_plus.dart';

class IncidentDetailScreen extends StatefulWidget {
  const IncidentDetailScreen({super.key});

  static Route<dynamic> route(int violationId) {
    return MaterialPageRoute(
      builder: (_) => const IncidentDetailScreen(),
      settings: RouteSettings(arguments: violationId),
    );
  }

  @override
  State<IncidentDetailScreen> createState() => _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends State<IncidentDetailScreen> {
  late final int _id;
  ViolationModel? _violation;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _id = ModalRoute.of(context)!.settings.arguments as int;
    _load();
  }

  Future<void> _load() async {
    try {
      final v = await context.read<ViolationProvider>().getViolationDetail(_id);
      setState(() {
        _violation = v;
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
        appBar: AppBar(title: const Text('Incident Detail')),
        body: Center(child: Text('Error: $_error')),
      );
    }
    final v = _violation!;
    return Scaffold(
      appBar: AppBar(
        title: Text(v.type.displayName),
        actions: [
          IconButton(icon: const Icon(Icons.share), onPressed: () => _share(v)),
          if (!v.acknowledged)
            TextButton.icon(
              icon: const Icon(Icons.check_circle, color: Colors.white),
              label: const Text(
                'Acknowledge',
                style: TextStyle(color: Colors.white),
              ),
              onPressed: _acknowledge,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (v.evidenceUrl != null) _EvidencePhoto(v.evidenceUrl!),
                  const SizedBox(height: 16),
                  _SeverityChip(v.severity, _color(v.severity)),
                  const SizedBox(height: 16),
                  _DetailRow(
                    'Date & Time',
                    DateFormat('MMM dd, yyyy – HH:mm').format(v.timestamp),
                  ),
                  if (v.cameraId != null) _DetailRow('Camera', v.cameraId!),
                  if (v.location != null) _DetailRow('Location', v.location!),
                  if (v.confidence != null)
                    _DetailRow(
                      'AI Confidence',
                      '${(v.confidence! * 100).toStringAsFixed(1)}%',
                    ),
                  const Divider(height: 32),
                  if (v.description != null) ...[
                    const Text(
                      'Description',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(v.description!, style: const TextStyle(fontSize: 14)),
                  ],
                ],
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close),
                      label: const Text('Close'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (!v.acknowledged)
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _acknowledge,
                        icon: const Icon(Icons.check_circle),
                        label: const Text('Acknowledge'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _acknowledge() async {
    await context.read<ViolationProvider>().acknowledgeViolation(_id);
    if (!mounted) return;
    Navigator.pop(context);
  }

  void _share(ViolationModel v) {
    final text =
        '''
🔴 ${v.type.displayName} – ${v.severity.toUpperCase()}
📅 ${DateFormat('MMM dd, yyyy HH:mm').format(v.timestamp)}
📍 ${v.location ?? 'N/A'}
📷 ${v.evidenceUrl ?? 'No photo'}
📝 ${v.description ?? 'No description'}
    ''';
    Share.share(text);
  }

  Widget _EvidencePhoto(String url) {
    return Hero(
      tag: 'evidence_$_id',
      child: GestureDetector(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => Scaffold(
              backgroundColor: Colors.black,
              appBar: AppBar(backgroundColor: Colors.transparent, elevation: 0),
              body: Center(
                child: InteractiveViewer(
                  child: CachedNetworkImage(imageUrl: url),
                ),
              ),
            ),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: CachedNetworkImage(
            imageUrl: url,
            width: double.infinity,
            height: 220,
            fit: BoxFit.cover,
            placeholder: (_, __) => const SizedBox(
              height: 220,
              child: Center(child: CircularProgressIndicator()),
            ),
            errorWidget: (_, __, ___) => Container(
              height: 220,
              color: Colors.grey[200],
              child: const Icon(
                Icons.broken_image,
                size: 64,
                color: Colors.grey,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _SeverityChip(String severity, Color color) {
    return Chip(
      backgroundColor: color.withValues(alpha: 0.15),
      label: Text(
        severity.toUpperCase(),
        style: TextStyle(color: color, fontWeight: FontWeight.bold),
      ),
      avatar: Icon(Icons.warning, size: 18, color: color),
    );
  }

  Widget _DetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey[700],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(child: Text(value, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }

  Color _color(String severity) {
    switch (severity) {
      case 'critical':
        return Colors.red;
      case 'high':
        return Colors.orange;
      case 'medium':
        return Colors.amber;
      case 'low':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }
}
