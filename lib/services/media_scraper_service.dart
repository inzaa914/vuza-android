import 'package:dio/dio.dart';
import '../models/vuza_models.dart';
import 'ai_brain_service.dart';
import 'pinterest_service.dart';

class MediaScraperService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 20),
    receiveTimeout: const Duration(seconds: 60),
  ));
  final PinterestService _pinterest = PinterestService();
  final AiBrainService _aiBrain = AiBrainService();

  /// VUZA 6-Step Stock Media Fallback + Seedream AI Image Mode
  Future<void> resolveAndDownloadMedia({
    required SceneItem scene,
    required MediaSource primarySource,
    required AspectRatioOption aspectRatio,
    required ApiSettings settings,
    required String workDir,
  }) async {
    if (primarySource == MediaSource.seedream) {
      final url = await _generateSeedreamOrPollinations(
        prompt: scene.keyword,
        aspectRatio: aspectRatio,
        settings: settings,
      );
      if (url != null) {
        final out = '$workDir/scene_${scene.index}.jpg';
        await _dio.download(url, out);
        scene.mediaUrl = url;
        scene.localMediaPath = out;
        scene.isVideo = false;
        return;
      }
    }

    var hit = await _searchSingleSource(
      source: primarySource,
      keyword: scene.keyword,
      aspectRatio: aspectRatio,
      settings: settings,
    );

    if (hit == null) {
      final simplified = scene.keyword
          .replaceAll(
              RegExp(r'\b(aesthetic|lofi|cinematic|moody|futuristic|anime)\b',
                  caseSensitive: false),
              '')
          .trim();
      if (simplified.isNotEmpty && simplified != scene.keyword) {
        hit = await _searchSingleSource(
          source: primarySource,
          keyword: simplified,
          aspectRatio: aspectRatio,
          settings: settings,
        );
      }
    }

    if (hit == null) {
      final firstWord = scene.keyword.split(RegExp(r'\s+')).first;
      if (firstWord.isNotEmpty) {
        hit = await _searchSingleSource(
          source: primarySource,
          keyword: firstWord,
          aspectRatio: aspectRatio,
          settings: settings,
        );
      }
    }

    if (hit == null) {
      final results = await Future.wait([
        _searchPinterest(scene.keyword),
        _searchPexels(scene.keyword, aspectRatio, settings.pexelsApiKey),
        _searchPixabay(scene.keyword, settings.pixabayApiKey),
      ]);
      for (final r in results) {
        if (r != null) {
          hit = r;
          break;
        }
      }
    }

    if (hit == null) {
      final aiKw = await _aiBrain.askSimplerKeyword(
        settings: settings,
        sentence: scene.sentence,
      );
      hit = await _searchPexels(aiKw, aspectRatio, settings.pexelsApiKey) ??
          await _searchPixabay(aiKw, settings.pixabayApiKey);
    }

    if (hit == null && settings.allowPollinationsFallback) {
      final url = await _generateSeedreamOrPollinations(
        prompt: scene.keyword,
        aspectRatio: aspectRatio,
        settings: settings,
      );
      if (url != null) {
        hit = ScrapedPin(title: scene.keyword, mediaUrl: url, isVideo: false);
      }
    }

    if (hit == null) {
      throw Exception('No media found for scene ${scene.index + 1}: "${scene.keyword}"');
    }

    final ext = hit.isVideo ? 'mp4' : 'jpg';
    final outPath = '$workDir/scene_${scene.index}.$ext';
    await _dio.download(hit.mediaUrl, outPath);
    scene.mediaUrl = hit.mediaUrl;
    scene.localMediaPath = outPath;
    scene.isVideo = hit.isVideo;
  }

  Future<ScrapedPin?> _searchSingleSource({
    required MediaSource source,
    required String keyword,
    required AspectRatioOption aspectRatio,
    required ApiSettings settings,
  }) async {
    switch (source) {
      case MediaSource.pinterest:
        return _searchPinterest(keyword);
      case MediaSource.pexels:
        return _searchPexels(keyword, aspectRatio, settings.pexelsApiKey);
      case MediaSource.pixabay:
        return _searchPixabay(keyword, settings.pixabayApiKey);
      case MediaSource.autoFallback:
        return await _searchPinterest(keyword) ??
            await _searchPexels(keyword, aspectRatio, settings.pexelsApiKey) ??
            await _searchPixabay(keyword, settings.pixabayApiKey);
      case MediaSource.seedream:
        return null;
    }
  }

  Future<ScrapedPin?> _searchPinterest(String keyword) async {
    final pins = await _pinterest.searchPins(keyword, preferVideo: true, limit: 6);
    if (pins.isEmpty) return null;
    final video = pins.where((p) => p.isVideo).toList();
    return video.isNotEmpty ? video.first : pins.first;
  }

  Future<ScrapedPin?> _searchPexels(
    String keyword,
    AspectRatioOption aspectRatio,
    String apiKey,
  ) async {
    if (apiKey.trim().isEmpty) return null;
    final orientation = aspectRatio == AspectRatioOption.portrait9x16
        ? 'portrait'
        : (aspectRatio == AspectRatioOption.landscape16x9 ? 'landscape' : 'square');

    try {
      final res = await _dio.get(
        'https://api.pexels.com/videos/search',
        queryParameters: {'query': keyword, 'per_page': 3, 'orientation': orientation},
        options: Options(headers: {'Authorization': apiKey.trim()}),
      );
      final videos = res.data['videos'] as List<dynamic>? ?? [];
      if (videos.isNotEmpty) {
        final files = videos.first['video_files'] as List<dynamic>;
        final mp4 = files.firstWhere(
          (f) => f['file_type'] == 'video/mp4',
          orElse: () => files.first,
        );
        return ScrapedPin(
          title: keyword,
          mediaUrl: mp4['link'].toString(),
          isVideo: true,
        );
      }

      final photoRes = await _dio.get(
        'https://api.pexels.com/v1/search',
        queryParameters: {'query': keyword, 'per_page': 2, 'orientation': orientation},
        options: Options(headers: {'Authorization': apiKey.trim()}),
      );
      final photos = photoRes.data['photos'] as List<dynamic>? ?? [];
      if (photos.isNotEmpty) {
        return ScrapedPin(
          title: keyword,
          mediaUrl: photos.first['src']['large2x'].toString(),
          isVideo: false,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<ScrapedPin?> _searchPixabay(String keyword, String apiKey) async {
    if (apiKey.trim().isEmpty) return null;
    try {
      final res = await _dio.get(
        'https://pixabay.com/api/videos/',
        queryParameters: {'key': apiKey.trim(), 'q': keyword, 'per_page': 3},
      );
      final hits = res.data['hits'] as List<dynamic>? ?? [];
      if (hits.isNotEmpty) {
        final vidUrl = hits.first['videos']['medium']['url'].toString();
        return ScrapedPin(title: keyword, mediaUrl: vidUrl, isVideo: true);
      }
      final imgRes = await _dio.get(
        'https://pixabay.com/api/',
        queryParameters: {'key': apiKey.trim(), 'q': keyword, 'per_page': 3},
      );
      final imgHits = imgRes.data['hits'] as List<dynamic>? ?? [];
      if (imgHits.isNotEmpty) {
        return ScrapedPin(
          title: keyword,
          mediaUrl: imgHits.first['largeImageURL'].toString(),
          isVideo: false,
        );
      }
    } catch (_) {}
    return null;
  }

  Future<String?> _generateSeedreamOrPollinations({
    required String prompt,
    required AspectRatioOption aspectRatio,
    required ApiSettings settings,
  }) async {
    if (settings.seedreamApiKey.trim().isNotEmpty) {
      try {
        final res = await _dio.post(
          settings.seedreamEndpoint.trim(),
          options: Options(headers: {
            'Authorization': 'Bearer ${settings.seedreamApiKey.trim()}',
            'Content-Type': 'application/json',
          }),
          data: {
            'model': 'seedream-4-5-250528',
            'prompt': prompt,
            'size': '${aspectRatio.width}x${aspectRatio.height}',
          },
        );
        return res.data['data'][0]['url'].toString();
      } catch (_) {}
    }

    if (settings.allowPollinationsFallback) {
      final encoded = Uri.encodeComponent(prompt);
      return 'https://image.pollinations.ai/prompt/$encoded?width=${aspectRatio.width}&height=${aspectRatio.height}&nologo=true';
    }
    return null;
  }
}
