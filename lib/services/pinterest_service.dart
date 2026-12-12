import 'dart:async';
import 'dart:convert';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import '../models/vuza_models.dart';

class PinterestService {
  /// Headless WebView Pinterest Video & Photo Scraper
  Future<List<ScrapedPin>> searchPins(
    String keyword, {
    bool preferVideo = true,
    int limit = 12,
  }) async {
    final completer = Completer<List<ScrapedPin>>();
    final encoded = Uri.encodeComponent(keyword);
    final url = preferVideo
        ? 'https://www.pinterest.com/search/pins/?q=$encoded&rs=typed'
        : 'https://www.pinterest.com/search/pins/?q=$encoded';

    HeadlessInAppWebView? headless;

    headless = HeadlessInAppWebView(
      initialUrlRequest: URLRequest(url: WebUri(url)),
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        userAgent:
            'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Mobile Safari/537.36',
      ),
      onLoadStop: (controller, loadedUrl) async {
        try {
          await controller.evaluateJavascript(
              source: 'window.scrollBy(0, 900);');
          await Future.delayed(const Duration(seconds: 3));

          const js = r'''
            (function() {
              const results = [];
              const seen = new Set();

              document.querySelectorAll('video').forEach(v => {
                const src = v.src || (v.querySelector('source') ? v.querySelector('source').src : '');
                if (src && !seen.has(src) && (src.includes('.mp4') || src.includes('.m3u8') || src.includes('v1.pinimg.com'))) {
                  seen.add(src);
                  results.push({
                    title: v.getAttribute('aria-label') || 'Pinterest Video',
                    mediaUrl: src,
                    isVideo: true,
                    thumbnailUrl: v.poster || null
                  });
                }
              });

              document.querySelectorAll('script').forEach(s => {
                const txt = s.textContent || '';
                const mp4Matches = txt.match(/https:\/\/v1\.pinimg\.com\/videos\/[^"'\\]+\.mp4/g);
                if (mp4Matches) {
                  mp4Matches.forEach(u => {
                    const clean = u.replace(/\\u002F/g, '/');
                    if (!seen.has(clean)) {
                      seen.add(clean);
                      results.push({
                        title: 'Pinterest HD Video',
                        mediaUrl: clean,
                        isVideo: true,
                        thumbnailUrl: null
                      });
                    }
                  });
                }
              });

              document.querySelectorAll('img[src*="pinimg.com"]').forEach(img => {
                let src = img.src || '';
                if (src.includes('236x') || src.includes('474x') || src.includes('564x') || src.includes('736x') || src.includes('originals')) {
                  src = src.replace(/\/(236x|474x|564x)\//, '/736x/');
                  if (!seen.has(src)) {
                    seen.add(src);
                    results.push({
                      title: img.alt || 'Pinterest Photo',
                      mediaUrl: src,
                      isVideo: false,
                      thumbnailUrl: src
                    });
                  }
                }
              });

              return JSON.stringify(results);
            })();
          ''';

          final raw = await controller.evaluateJavascript(source: js);
          final list = (jsonDecode(raw.toString()) as List<dynamic>)
              .map((e) => ScrapedPin(
                    title: e['title']?.toString() ?? 'Pinterest Pin',
                    mediaUrl: e['mediaUrl'].toString(),
                    isVideo: e['isVideo'] == true,
                    thumbnailUrl: e['thumbnailUrl']?.toString(),
                  ))
              .take(limit)
              .toList();

          if (!completer.isCompleted) completer.complete(list);
        } catch (e) {
          if (!completer.isCompleted) completer.complete([]);
        } finally {
          await headless?.dispose();
        }
      },
      onReceivedError: (controller, request, error) async {
        if (!completer.isCompleted) completer.complete([]);
        await headless?.dispose();
      },
    );

    await headless.run();
    return completer.future.timeout(
      const Duration(seconds: 18),
      onTimeout: () async {
        await headless?.dispose();
        return [];
      },
    );
  }
}
