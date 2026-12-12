import 'dart:io';
import '../models/vuza_models.dart';

class SubtitleService {
  static const Map<String, String> _emojiMap = {
    'money': '💰',
    'cash': '💵',
    'rich': '💎',
    'time': '⏳',
    'secret': '🤫',
    'brain': '🧠',
    'mind': '🤯',
    'fire': '🔥',
    'fast': '⚡',
    'world': '🌍',
    'love': '❤️',
    'heart': '❤️',
    'night': '🌙',
    'dark': '🖤',
    'win': '🏆',
    'goal': '🎯',
    'ai': '🤖',
    'video': '🎬',
    'phone': '📱',
    'warning': '⚠️',
    'stop': '🛑',
  };

  /// Generates .ass subtitle file supporting Hormozi, Yellow Box, Bold Outline, High-Retention
  Future<String> generateAssSubtitles({
    required List<SceneItem> scenes,
    required SubtitleStyleOption style,
    required AspectRatioOption aspectRatio,
    required String outputAssPath,
  }) async {
    if (style == SubtitleStyleOption.none) {
      await File(outputAssPath).writeAsString('');
      return outputAssPath;
    }

    final w = aspectRatio.width;
    final h = aspectRatio.height;
    final fontSize = aspectRatio == AspectRatioOption.portrait9x16 ? 78 : 58;

    // ASS Colors are &HAABBGGRR
    String styleLine;
    switch (style) {
      case SubtitleStyleOption.yellowBox:
        // Black text on bright yellow box (BorderStyle=3)
        styleLine =
            'Style: Default,Arial,$fontSize,&H00000000,&H000000FF,&H0000FFFF,&H0000FFFF,-1,0,0,0,100,100,0,0,3,10,0,2,40,40,260,1';
        break;
      case SubtitleStyleOption.boldOutline:
        // Crisp white bold text with heavy black outline
        styleLine =
            'Style: Default,Arial,$fontSize,&H00FFFFFF,&H000000FF,&H00000000,&H80000000,-1,0,0,0,100,100,0,0,1,6,3,2,40,40,260,1';
        break;
      case SubtitleStyleOption.highRetention:
        // Centered punchy cyan/white text
        styleLine =
            'Style: Default,Arial,${fontSize + 8},&H00FFFFFF,&H0000FFFF,&H00000000,&H90000000,-1,0,0,0,100,100,0,0,1,7,4,5,40,40,60,1';
        break;
      case SubtitleStyleOption.hormozi:
      default:
        // High-energy Hormozi-style centered bold with vibrant pop
        styleLine =
            'Style: Default,Arial,${fontSize + 10},&H0000FFFF,&H00FFFFFF,&H00000000,&HAA000000,-1,0,0,0,105,105,0,0,1,8,4,5,40,40,60,1';
        break;
    }

    final buffer = StringBuffer();
    buffer.writeln('[Script Info]');
    buffer.writeln('ScriptType: v4.00+');
    buffer.writeln('PlayResX: $w');
    buffer.writeln('PlayResY: $h');
    buffer.writeln('WrapStyle: 1');
    buffer.writeln('');
    buffer.writeln('[V4+ Styles]');
    buffer.writeln(
        'Format: Name, Fontname, Fontsize, PrimaryColour, SecondaryColour, OutlineColour, BackColour, Bold, Italic, Underline, StrikeOut, ScaleX, ScaleY, Spacing, Angle, BorderStyle, Outline, Shadow, Alignment, MarginL, MarginR, MarginV, Encoding');
    buffer.writeln(styleLine);
    buffer.writeln('');
    buffer.writeln('[Events]');
    buffer.writeln(
        'Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text');

    double cursor = 0.0;
    for (final scene in scenes) {
      final words = scene.sentence
          .split(RegExp(r'\s+'))
          .where((w) => w.isNotEmpty)
          .toList();
      if (words.isEmpty) {
        cursor += scene.durationSec;
        continue;
      }

      final chunkSize = (style == SubtitleStyleOption.hormozi ||
              style == SubtitleStyleOption.highRetention)
          ? 3
          : 5;

      final chunks = <List<String>>[];
      for (int i = 0; i < words.length; i += chunkSize) {
        chunks.add(words.sublist(
            i, (i + chunkSize > words.length) ? words.length : i + chunkSize));
      }

      final chunkDur = scene.durationSec / chunks.length;
      for (int c = 0; c < chunks.length; c++) {
        final start = cursor + (c * chunkDur);
        final end = start + chunkDur;
        var text = chunks[c].join(' ').toUpperCase();

        if (style == SubtitleStyleOption.hormozi) {
          for (final entry in _emojiMap.entries) {
            if (text.toLowerCase().contains(entry.key)) {
              text = '$text ${entry.value}';
              break;
            }
          }
          // Alternate vibrant yellow/green/white highlight
          final colorTag = c % 2 == 0 ? '{\\c&H0000FFFF&}' : '{\\c&H0066FF66&}';
          text = '$colorTag$text';
        }

        buffer.writeln(
            'Dialogue: 0,${_fmtTime(start)},${_fmtTime(end)},Default,,0,0,0,,$text');
      }
      cursor += scene.durationSec;
    }

    await File(outputAssPath).writeAsString(buffer.toString());
    return outputAssPath;
  }

  String _fmtTime(double seconds) {
    final totalCs = (seconds * 100).round();
    final h = totalCs ~/ 360000;
    final m = (totalCs % 360000) ~/ 6000;
    final s = (totalCs % 6000) ~/ 100;
    final cs = totalCs % 100;
    return '$h:${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}.${cs.toString().padLeft(2, '0')}';
  }
}
