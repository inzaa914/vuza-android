import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:html/parser.dart' as html_parser;
import '../models/vuza_models.dart';

class AiBrainService {
  final Dio _dio = Dio(BaseOptions(
    connectTimeout: const Duration(seconds: 30),
    receiveTimeout: const Duration(seconds: 60),
  ));

  Future<String> _chatCompletion(
    ApiSettings settings,
    String systemPrompt,
    String userPrompt,
  ) async {
    if (settings.llmApiKey.trim().isEmpty) {
      throw Exception('LLM API Key missing. Open API Settings to configure.');
    }

    final baseUrl = settings.llmBaseUrl.endsWith('/')
        ? settings.llmBaseUrl.substring(0, settings.llmBaseUrl.length - 1)
        : settings.llmBaseUrl;

    final res = await _dio.post(
      '$baseUrl/chat/completions',
      options: Options(headers: {
        'Authorization': 'Bearer ${settings.llmApiKey.trim()}',
        'Content-Type': 'application/json',
        'HTTP-Referer': 'https://vuza.app',
        'X-Title': 'VUZA Android',
      }),
      data: {
        'model': settings.llmModel.trim(),
        'messages': [
          {'role': 'system', 'content': systemPrompt},
          {'role': 'user', 'content': userPrompt},
        ],
        'temperature': 0.7,
      },
    );

    final choices = res.data['choices'] as List<dynamic>;
    return choices.first['message']['content'].toString().trim();
  }

  /// Topic-to-Script generator (supports Niche Templates & Languages)
  Future<String> generateScriptFromTopic({
    required ApiSettings settings,
    required String topic,
    required NicheTemplate template,
    required String languageCode,
  }) async {
    final sys =
        'You are a viral short-form video scriptwriter. Write a punchy, high-retention faceless narration script (6 to 10 short sentences, no stage directions, no markdown, only spoken narration) in language "$languageCode" tailored to niche "${template.label}".';
    return _chatCompletion(settings, sys, 'Topic: $topic');
  }

  /// URL-to-Video: scrape blog/news article text and convert to video script
  Future<String> scrapeUrlToScript({
    required ApiSettings settings,
    required String url,
    required String languageCode,
  }) async {
    final resp = await _dio.get(url);
    final doc = html_parser.parse(resp.data.toString());
    final paragraphs = doc
        .querySelectorAll('p, h1, h2')
        .map((e) => e.text.trim())
        .where((t) => t.length > 25)
        .take(15)
        .join('\n');

    final sys =
        'Summarize this article into an engaging 6-8 sentence faceless video narration script in "$languageCode". Output ONLY the spoken sentences, no brackets or formatting.';
    return _chatCompletion(settings, sys, paragraphs);
  }

  /// Split script into sentences & extract visual keywords per VibeMode
  Future<List<SceneItem>> extractSceneKeywords({
    required ApiSettings settings,
    required String script,
    required VibeMode vibeMode,
    required MediaSource mediaSource,
  }) async {
    final sentences = script
        .split(RegExp(r'(?<=[.!?।\n])\s+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    if (sentences.isEmpty) return [];

    if (settings.llmApiKey.trim().isEmpty) {
      // Offline heuristic fallback if no LLM key is set
      return List.generate(sentences.length, (i) {
        final words = sentences[i]
            .replaceAll(RegExp(r'[^a-zA-Z0-9\s]'), '')
            .split(RegExp(r'\s+'))
            .where((w) => w.length > 3)
            .take(3)
            .join(' ');
        return SceneItem(
          index: i,
          sentence: sentences[i],
          keyword: words.isEmpty ? 'cinematic aesthetic' : words,
        );
      });
    }

    final isAiImage = mediaSource == MediaSource.seedream;
    final sys = isAiImage
        ? 'For each numbered sentence, write a detailed vertical cinematic AI image prompt matching Vibe "${vibeMode.label}" (${vibeMode.description}). Return strictly JSON array of strings in exact order.'
        : 'For each numbered sentence, generate a 2-4 word visual search keyword matching Vibe "${vibeMode.label}" (${vibeMode.description}). Return strictly a JSON array of strings in exact order.';

    final numbered = List.generate(
      sentences.length,
      (i) => '${i + 1}. ${sentences[i]}',
    ).join('\n');

    try {
      final raw = await _chatCompletion(settings, sys, numbered);
      final cleaned = raw
          .replaceAll('```json', '')
          .replaceAll('```', '')
          .trim();
      final decoded = jsonDecode(cleaned) as List<dynamic>;
      return List.generate(sentences.length, (i) {
        final kw = i < decoded.length ? decoded[i].toString() : sentences[i];
        return SceneItem(index: i, sentence: sentences[i], keyword: kw);
      });
    } catch (_) {
      return List.generate(sentences.length, (i) {
        return SceneItem(
          index: i,
          sentence: sentences[i],
          keyword: sentences[i].split(' ').take(3).join(' '),
        );
      });
    }
  }

  /// Step 5 Fallback: Ask AI for ONE ultra-simple stock keyword
  Future<String> askSimplerKeyword({
    required ApiSettings settings,
    required String sentence,
  }) async {
    if (settings.llmApiKey.trim().isEmpty) {
      return sentence.split(' ').firstWhere((w) => w.length > 3, orElse: () => 'nature');
    }
    try {
      final res = await _chatCompletion(
        settings,
        'Give me ONE ultra-simple 1-2 word keyword that will definitely have stock footage for this sentence. Output only the keyword.',
        sentence,
      );
      return res.replaceAll('"', '').trim();
    } catch (_) {
      return 'sky';
    }
  }

  /// AI YouTube Analyzer: Viral title, description, hashtags, thumbnail prompt
  Future<Map<String, dynamic>> analyzeForYoutube({
    required ApiSettings settings,
    required String script,
  }) async {
    final sys =
        'You are a YouTube growth expert. Given the video script, return JSON with keys: "title" (high-CTR), "description" (SEO), "tags" (array of 10 hashtags), "thumbnailPrompt" (detailed AI image prompt for high-CTR thumbnail).';
    final raw = await _chatCompletion(settings, sys, script);
    final cleaned = raw.replaceAll('```json', '').replaceAll('```', '').trim();
    return jsonDecode(cleaned) as Map<String, dynamic>;
  }
}
