import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/vuza_models.dart';
import '../services/pinterest_service.dart';
import '../theme/vuza_theme.dart';

class PinterestScraperScreen extends StatefulWidget {
  const PinterestScraperScreen({super.key});

  @override
  State<PinterestScraperScreen> createState() => _PinterestScraperScreenState();
}

class _PinterestScraperScreenState extends State<PinterestScraperScreen> {
  final _searchCtrl = TextEditingController();
  final _pinterest = PinterestService();
  final _dio = Dio();

  bool _loading = false;
  bool _preferVideo = true;
  List<ScrapedPin> _pins = [];

  Future<void> _search() async {
    final kw = _searchCtrl.text.trim();
    if (kw.isEmpty) return;
    setState(() => _loading = true);
    final res = await _pinterest.searchPins(kw, preferVideo: _preferVideo, limit: 18);
    if (mounted) {
      setState(() {
        _pins = res;
        _loading = false;
      });
    }
  }

  Future<void> _downloadPin(ScrapedPin pin) async {
    final dir = await getApplicationDocumentsDirectory();
    final ext = pin.isVideo ? 'mp4' : 'jpg';
    final out = '${dir.path}/pin_${DateTime.now().millisecondsSinceEpoch}.$ext';
    await _dio.download(pin.mediaUrl, out);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved ${pin.isVideo ? "Video" : "Photo"}!')),
      );
      await Share.shareXFiles([XFile(out)]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      appBar: AppBar(
        backgroundColor: VuzaTheme.bgLight,
        elevation: 0,
        title: const Text('Pinterest Video & Photo Scraper',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _search(),
                    decoration: InputDecoration(
                      hintText: 'Search Pinterest (e.g. dark anime aesthetic)...',
                      filled: true,
                      fillColor: VuzaTheme.bgWhite,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: VuzaTheme.primaryBlue,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(14),
                  ),
                  onPressed: _loading ? null : _search,
                  child: const Icon(Icons.search_rounded),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                ChoiceChip(
                  label: const Text('Videos First'),
                  selected: _preferVideo,
                  onSelected: (v) => setState(() => _preferVideo = true),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('HD Photos'),
                  selected: !_preferVideo,
                  onSelected: (v) => setState(() => _preferVideo = false),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _pins.isEmpty
                      ? const Center(
                          child: Text(
                            'Enter a keyword to scrape Pinterest videos & HD photos.',
                            style: TextStyle(color: VuzaTheme.textSecondary),
                          ),
                        )
                      : GridView.builder(
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.78,
                          ),
                          itemCount: _pins.length,
                          itemBuilder: (_, i) {
                            final pin = _pins[i];
                            return Container(
                              decoration:
                                  VuzaTheme.frostedCardDecoration(radius: 18),
                              clipBehavior: Clip.antiAlias,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  if (pin.thumbnailUrl != null)
                                    Image.network(pin.thumbnailUrl!,
                                        fit: BoxFit.cover,
                                        errorBuilder: (_, __, ___) =>
                                            const Icon(Icons.movie_outlined))
                                  else
                                    const Center(
                                        child: Icon(Icons.play_circle_outline,
                                            size: 42)),
                                  Positioned(
                                    top: 8,
                                    left: 8,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: Colors.black54,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        pin.isVideo ? 'VIDEO' : 'PHOTO',
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w700),
                                      ),
                                    ),
                                  ),
                                  Positioned(
                                    bottom: 8,
                                    right: 8,
                                    child: FloatingActionButton.small(
                                      heroTag: 'pin_$i',
                                      backgroundColor: VuzaTheme.primaryBlue,
                                      foregroundColor: Colors.white,
                                      onPressed: () => _downloadPin(pin),
                                      child: const Icon(Icons.download_rounded),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
