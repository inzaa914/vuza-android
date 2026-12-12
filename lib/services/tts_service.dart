import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/io.dart';
import '../models/vuza_models.dart';

class TtsService {
  final Dio _dio = Dio();
  static const String _trustedToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';
  static const String _secMsGecVersion = '1-143.0.3650.75';

  static const Map<String, List<String>> edgeVoicesByLang = {
    'en-US': ['en-US-ChristopherNeural', 'en-US-JennyNeural', 'en-US-AriaNeural', 'en-US-GuyNeural'],
    'hi-IN': ['hi-IN-MadhurNeural', 'hi-IN-SwaraNeural'],
    'ur-PK': ['ur-PK-AsadNeural', 'ur-PK-UzmaNeural'],
    'es-ES': ['es-ES-AlvaroNeural', 'es-ES-ElviraNeural'],
    'fr-FR': ['fr-FR-HenriNeural', 'fr-FR-DeniseNeural'],
    'zh-CN': ['zh-CN-YunxiNeural', 'zh-CN-XiaoxiaoNeural'],
    'ja-JP': ['ja-JP-KeitaNeural', 'ja-JP-NanamiNeural'],
  };

  String _generateSecMsGec() {
    const int winEpoch = 11644473600;
    final double nowSec = DateTime.now().toUtc().millisecondsSinceEpoch / 1000.0;
    double ticks = nowSec + winEpoch;
    ticks -= ticks % 300;
    final int fileTimeTicks = (ticks * 10000000).round();
    final strToHash = '$fileTimeTicks$_trustedToken';
    return sha256.convert(ascii.encode(strToHash)).toString().toUpperCase();
  }

  Future<String> synthesize({
    required String text,
    required String outputPath,
    required VideoProjectConfig config,
    required ApiSettings settings,
  }) async {
    if (config.ttsProvider == TtsProvider.cartesiaSonic &&
        settings.cartesiaApiKey.trim().isNotEmpty) {
      return _synthesizeCartesiaSonic(
        text: text,
        outputPath: outputPath,
        apiKey: settings.cartesiaApiKey.trim(),
        voiceId: settings.cartesiaVoiceId.trim(),
        langCode: config.languageCode.split('-').first,
      );
    }

    if (config.ttsProvider == TtsProvider.elevenLabs &&
        settings.elevenLabsApiKey.trim().isNotEmpty) {
      return _synthesizeElevenLabs(
        text: text,
        outputPath: outputPath,
        apiKey: settings.elevenLabsApiKey.trim(),
        voiceId: settings.elevenLabsVoiceId.trim(),
      );
    }

    try {
      return await _synthesizeEdgeTts(
        text: text,
        outputPath: outputPath,
        voice: config.edgeVoice,
      );
    } catch (_) {
      return _synthesizeGoogleFallback(
        text: text,
        outputPath: outputPath,
        langCode: config.languageCode.split('-').first,
      );
    }
  }

  Future<String> _synthesizeCartesiaSonic({
    required String text,
    required String outputPath,
    required String apiKey,
    required String voiceId,
    required String langCode,
  }) async {
    final res = await _dio.post<List<int>>(
      'https://api.cartesia.ai/tts/bytes',
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          'X-API-Key': apiKey,
          'Cartesia-Version': '2026-08-14',
          'Content-Type': 'application/json',
        },
      ),
      data: {
        'model_id': 'sonic-3.6',
        'transcript': text,
        'voice': {'mode': 'id', 'id': voiceId},
        'output_format': {
          'container': 'mp3',
          'bit_rate': 128000,
          'sample_rate': 44100,
        },
        'language': langCode,
      },
    );
    await File(outputPath).writeAsBytes(res.data!);
    return outputPath;
  }

  Future<String> _synthesizeEdgeTts({
    required String text,
    required String outputPath,
    required String voice,
  }) async {
    final reqId = const Uuid().v4().replaceAll('-', '');
    final secMsGec = _generateSecMsGec();
    final wsUrl =
        'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1'
        '?TrustedClientToken=$_trustedToken'
        '&ConnectionId=$reqId'
        '&Sec-MS-GEC=$secMsGec'
        '&Sec-MS-GEC-Version=$_secMsGecVersion';

    final ws = await WebSocket.connect(
      wsUrl,
      headers: {
        'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
        'Pragma': 'no-cache',
        'Cache-Control': 'no-cache',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 Edg/143.0.0.0',
      },
    );
    final channel = IOWebSocketChannel(ws);

    final timestamp = DateTime.now().toUtc().toIso8601String();
    final configMsg =
        'X-Timestamp:$timestamp\r\nContent-Type:application/json; charset=utf-8\r\nPath:speech.config\r\n\r\n'
        '{"context":{"synthesis":{"audio":{"metadataoptions":{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"false"},"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}';
    channel.sink.add(configMsg);

    final escapedText = const HtmlEscape().convert(text);
    final ssml =
        "<speak version='1.0' xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='en-US'>"
        "<voice name='$voice'><prosody pitch='+0Hz' rate='+0%' volume='+0%'>$escapedText</prosody></voice></speak>";

    final ssmlMsg =
        'X-RequestId:$reqId\r\nContent-Type:application/ssml+xml\r\nX-Timestamp:$timestamp\r\nPath:ssml\r\n\r\n$ssml';
    channel.sink.add(ssmlMsg);

    final audioBytes = BytesBuilder();
    final completer = Completer<void>();

    channel.stream.listen(
      (event) {
        if (event is String) {
          if (event.contains('Path:turn.end')) {
            if (!completer.isCompleted) completer.complete();
          }
        } else if (event is List<int>) {
          final data = Uint8List.fromList(event);
          if (data.length > 2) {
            final headerLen = (data[0] << 8) | data[1];
            if (data.length > headerLen + 2) {
              audioBytes.add(data.sublist(headerLen + 2));
            }
          }
        }
      },
      onError: (err) {
        if (!completer.isCompleted) completer.completeError(err);
      },
      onDone: () {
        if (!completer.isCompleted) completer.complete();
      },
    );

    await completer.future.timeout(const Duration(seconds: 25));
    await channel.sink.close();

    final bytes = audioBytes.toBytes();
    if (bytes.isEmpty) throw Exception('Empty Edge TTS audio');
    await File(outputPath).writeAsBytes(bytes);
    return outputPath;
  }

  Future<String> _synthesizeGoogleFallback({
    required String text,
    required String outputPath,
    required String langCode,
  }) async {
    final res = await _dio.get<List<int>>(
      'https://translate.google.com/translate_tts',
      queryParameters: {
        'ie': 'UTF-8',
        'q': text.length > 200 ? text.substring(0, 200) : text,
        'tl': langCode,
        'client': 'tw-ob',
      },
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          'User-Agent':
              'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36',
        },
      ),
    );
    await File(outputPath).writeAsBytes(res.data!);
    return outputPath;
  }

  Future<String> _synthesizeElevenLabs({
    required String text,
    required String outputPath,
    required String apiKey,
    required String voiceId,
  }) async {
    final res = await _dio.post<List<int>>(
      'https://api.elevenlabs.io/v1/text-to-speech/$voiceId',
      options: Options(
        responseType: ResponseType.bytes,
        headers: {
          'xi-api-key': apiKey,
          'Content-Type': 'application/json',
        },
      ),
      data: {
        'text': text,
        'model_id': 'eleven_multilingual_v2',
      },
    );
    await File(outputPath).writeAsBytes(res.data!);
    return outputPath;
  }
}
