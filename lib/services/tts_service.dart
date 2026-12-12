import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:uuid/uuid.dart';
import 'package:web_socket_channel/io.dart';
import '../models/vuza_models.dart';

class TtsService {
  final Dio _dio = Dio();

  static const Map<String, List<String>> edgeVoicesByLang = {
    'en-US': ['en-US-ChristopherNeural', 'en-US-JennyNeural', 'en-US-AriaNeural', 'en-US-GuyNeural'],
    'hi-IN': ['hi-IN-MadhurNeural', 'hi-IN-SwaraNeural'],
    'ur-PK': ['ur-PK-AsadNeural', 'ur-PK-UzmaNeural'],
    'es-ES': ['es-ES-AlvaroNeural', 'es-ES-ElviraNeural'],
    'fr-FR': ['fr-FR-HenriNeural', 'fr-FR-DeniseNeural'],
    'zh-CN': ['zh-CN-YunxiNeural', 'zh-CN-XiaoxiaoNeural'],
    'ja-JP': ['ja-JP-KeitaNeural', 'ja-JP-NanamiNeural'],
  };

  Future<String> synthesize({
    required String text,
    required String outputPath,
    required VideoProjectConfig config,
    required ApiSettings settings,
  }) async {
    if (config.ttsProvider == TtsProvider.elevenLabs &&
        settings.elevenLabsApiKey.trim().isNotEmpty) {
      return _synthesizeElevenLabs(
        text: text,
        outputPath: outputPath,
        apiKey: settings.elevenLabsApiKey.trim(),
        voiceId: settings.elevenLabsVoiceId.trim(),
      );
    }
    return _synthesizeEdgeTts(
      text: text,
      outputPath: outputPath,
      voice: config.edgeVoice,
    );
  }

  /// Pure Dart Microsoft Edge Neural TTS over WebSocket ($0 free)
  Future<String> _synthesizeEdgeTts({
    required String text,
    required String outputPath,
    required String voice,
  }) async {
    final reqId = const Uuid().v4().replaceAll('-', '');
    final wsUrl =
        'wss://speech.platform.bing.com/consumer/speech/synthesize/readaloud/edge/v1?TrustedClientToken=6A5AA1D4EAFF4E9FB37E23D68491D6F4&ConnectionId=$reqId';

    final channel = IOWebSocketChannel.connect(
      Uri.parse(wsUrl),
      headers: {
        'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/130.0.0.0 Safari/537.36 Edg/130.0.0.0',
      },
    );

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

    final file = File(outputPath);
    await file.writeAsBytes(audioBytes.toBytes());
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
