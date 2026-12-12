import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/vuza_models.dart';
import '../services/ai_brain_service.dart';
import '../services/storage_service.dart';
import '../services/youtube_service.dart';
import '../theme/vuza_theme.dart';

class YoutubeStudioScreen extends StatefulWidget {
  const YoutubeStudioScreen({super.key});

  @override
  State<YoutubeStudioScreen> createState() => _YoutubeStudioScreenState();
}

class _YoutubeStudioScreenState extends State<YoutubeStudioScreen> {
  final _storage = StorageService();
  final _aiBrain = AiBrainService();
  final _youtube = YoutubeService();
  List<VideoHistoryItem> _history = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final items = await _storage.loadHistory();
    if (mounted) setState(() => _history = items);
  }

  Future<void> _analyzeAndUpload(VideoHistoryItem item) async {
    setState(() => _busy = true);
    try {
      final settings = await _storage.loadSettings();
      Map<String, dynamic> meta = {
        'title': item.title,
        'description': 'Created with VUZA AI Android',
        'tags': ['shorts', 'ai', 'vuza'],
      };

      if (settings.llmApiKey.isNotEmpty) {
        meta = await _aiBrain.analyzeForYoutube(
          settings: settings,
          script: item.title,
        );
      }

      final videoId = await _youtube.uploadVideo(
        videoPath: item.outputPath,
        title: meta['title'].toString(),
        description: meta['description'].toString(),
        tags: List<String>.from(meta['tags'] ?? []),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Uploaded to YouTube! Video ID: $videoId')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      appBar: AppBar(
        backgroundColor: VuzaTheme.bgLight,
        elevation: 0,
        title: const Text('YouTube & Video History',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: Stack(
        children: [
          _history.isEmpty
              ? const Center(
                  child: Text(
                    'No generated videos yet. Create your first video from Home!',
                    style: TextStyle(color: VuzaTheme.textSecondary),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _history.length,
                  itemBuilder: (_, i) {
                    final item = _history[i];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: VuzaTheme.frostedCardDecoration(radius: 20),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: item.thumbnailPath != null &&
                                    File(item.thumbnailPath!).existsSync()
                                ? Image.file(
                                    File(item.thumbnailPath!),
                                    width: 64,
                                    height: 82,
                                    fit: BoxFit.cover,
                                  )
                                : Container(
                                    width: 64,
                                    height: 82,
                                    color: VuzaTheme.inputSurface,
                                    child: const Icon(Icons.movie_outlined),
                                  ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 15),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    TextButton.icon(
                                      onPressed: () => Share.shareXFiles(
                                          [XFile(item.outputPath)]),
                                      icon: const Icon(Icons.share_rounded,
                                          size: 16),
                                      label: const Text('Share'),
                                    ),
                                    TextButton.icon(
                                      onPressed: _busy
                                          ? null
                                          : () => _analyzeAndUpload(item),
                                      icon: const Icon(Icons.upload_rounded,
                                          size: 16),
                                      label: const Text('YouTube'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
          if (_busy)
            const ColoredBox(
              color: Colors.black26,
              child: Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
