import 'dart:io';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/ffprobe_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import '../models/vuza_models.dart';

class VideoEngineService {
  Future<double> getAudioDuration(String audioPath) async {
    final session = await FFprobeKit.getMediaInformation(audioPath);
    final info = session.getMediaInformation();
    final durStr = info?.getDuration();
    return double.tryParse(durStr ?? '') ?? 3.0;
  }

  Future<String> renderSceneClip({
    required SceneItem scene,
    required VideoProjectConfig config,
    required String workDir,
  }) async {
    final w = config.aspectRatio.width;
    final h = config.aspectRatio.height;
    final dur = scene.durationSec.toStringAsFixed(2);
    final outClip = '$workDir/clip_${scene.index}.mp4';

    final filterParts = <String>[];

    if (scene.isVideo) {
      filterParts.add(
          'scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h,setsar=1,fps=30');
    } else if (config.kenBurnsEnabled) {
      final frames = (scene.durationSec * 30).round();
      filterParts.add(
          "scale=2*$w:2*$h:force_original_aspect_ratio=increase,crop=2*$w:2*$h,zoompan=z='min(zoom+0.0012,1.22)':d=$frames:x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':s=${w}x$h:fps=30");
    } else {
      filterParts.add(
          'scale=$w:$h:force_original_aspect_ratio=increase,crop=$w:$h,setsar=1,fps=30');
    }

    switch (config.filter) {
      case VideoFilter.grayscale:
        filterParts.add('hue=s=0');
        break;
      case VideoFilter.sepia:
        filterParts.add(
            'colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131');
        break;
      case VideoFilter.invert:
        filterParts.add('negate');
        break;
      case VideoFilter.vibeColorGrade:
        if (config.vibeMode == VibeMode.futuristic) {
          filterParts.add('eq=contrast=1.15:saturation=1.35');
        } else if (config.vibeMode == VibeMode.blackAndWhite) {
          filterParts.add('hue=s=0,eq=contrast=1.25');
        } else {
          filterParts.add('eq=contrast=1.08:saturation=1.15');
        }
        break;
      case VideoFilter.none:
        break;
    }

    if (config.transition != TransitionEffect.none) {
      filterParts.add('fade=t=in:st=0:d=0.25');
    }

    final vf = filterParts.join(',');
    final inputArgs = scene.isVideo
        ? '-stream_loop -1 -t $dur -i "${scene.localMediaPath}"'
        : '-loop 1 -t $dur -i "${scene.localMediaPath}"';

    final cmd =
        '-y $inputArgs -i "${scene.audioPath}" -vf "$vf" -c:v libx264 -preset ultrafast -pix_fmt yuv420p -c:a aac -shortest "$outClip"';

    final session = await FFmpegKit.execute(cmd);
    final rc = await session.getReturnCode();
    if (!ReturnCode.isSuccess(rc)) {
      throw Exception('FFmpeg clip render failed at scene ${scene.index + 1}');
    }
    return outClip;
  }

  Future<String> assembleFinalVideo({
    required List<String> clipPaths,
    required String assSubtitlePath,
    required VideoProjectConfig config,
    required ApiSettings settings,
    required String workDir,
    required String outputPath,
  }) async {
    final concatFile = File('$workDir/concat.txt');
    await concatFile.writeAsString(
      clipPaths.map((p) => "file '$p'").join('\n'),
    );

    final mergedPath = '$workDir/merged.mp4';
    final concatSession = await FFmpegKit.execute(
      '-y -f concat -safe 0 -i "${concatFile.path}" -c copy "$mergedPath"',
    );
    if (!ReturnCode.isSuccess(await concatSession.getReturnCode())) {
      throw Exception('FFmpeg concat failed');
    }

    final hasSub = config.subtitleStyle != SubtitleStyleOption.none &&
        await File(assSubtitlePath).exists();
    final hasWatermark = settings.watermarkPath.isNotEmpty &&
        await File(settings.watermarkPath).exists();
    final hasBgm = config.bgmEnabled &&
        settings.bgmPath.isNotEmpty &&
        await File(settings.bgmPath).exists();

    if (!hasSub && !hasWatermark && !hasBgm) {
      await File(mergedPath).copy(outputPath);
      return outputPath;
    }

    final inputs = StringBuffer('-y -i "$mergedPath" ');
    int inputIdx = 1;
    int? watermarkIdx;
    int? bgmIdx;

    if (hasWatermark) {
      inputs.write('-i "${settings.watermarkPath}" ');
      watermarkIdx = inputIdx++;
    }
    if (hasBgm) {
      inputs.write('-stream_loop -1 -i "${settings.bgmPath}" ');
      bgmIdx = inputIdx++;
    }

    final filterComplex = StringBuffer();
    String vStream = '[0:v]';

    if (hasSub) {
      final safeAss = assSubtitlePath.replaceAll(':', '\\:');
      filterComplex.write("${vStream}ass='$safeAss'[vsub];");
      vStream = '[vsub]';
    }

    if (hasWatermark && watermarkIdx != null) {
      filterComplex.write(
          '[$watermarkIdx:v]scale=140:-1[wm];$vStream[wm]overlay=W-w-30:30[vout];');
      vStream = '[vout]';
    }

    String aMap = '-map 0:a';
    if (hasBgm && bgmIdx != null) {
      filterComplex.write(
          '[$bgmIdx:a]volume=0.16[bgm];[0:a][bgm]amix=inputs=2:duration=first:dropout_transition=2[aout];');
      aMap = '-map "[aout]"';
    }

    final fcStr = filterComplex.toString();
    final cleanFc = fcStr.endsWith(';') ? fcStr.substring(0, fcStr.length - 1) : fcStr;

    final cmd =
        '${inputs.toString()} -filter_complex "$cleanFc" -map "$vStream" $aMap -c:v libx264 -preset ultrafast -c:a aac -shortest "$outputPath"';

    final finalSession = await FFmpegKit.execute(cmd);
    if (!ReturnCode.isSuccess(await finalSession.getReturnCode())) {
      await File(mergedPath).copy(outputPath);
    }
    return outputPath;
  }

  Future<String> extractThumbnail({
    required String videoPath,
    required String outputImagePath,
  }) async {
    await FFmpegKit.execute(
      '-y -ss 00:00:01.5 -i "$videoPath" -vframes 1 -q:v 2 "$outputImagePath"',
    );
    return outputImagePath;
  }
}
