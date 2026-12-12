import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:uuid/uuid.dart';
import '../models/vuza_models.dart';
import '../services/ai_brain_service.dart';
import '../services/media_scraper_service.dart';
import '../services/storage_service.dart';
import '../services/subtitle_service.dart';
import '../services/tts_service.dart';
import '../services/video_engine_service.dart';
import '../theme/vuza_theme.dart';
import '../widgets/vuza_orb.dart';

class StudioGenerationScreen extends StatefulWidget {
  final VideoProjectConfig initialConfig;
  const StudioGenerationScreen({super.key, required this.initialConfig});

  @override
  State<StudioGenerationScreen> createState() => _StudioGenerationScreenState();
}

class _StudioGenerationScreenState extends State<StudioGenerationScreen> {
  late VideoProjectConfig _config;
  final TextEditingController _scriptCtrl = TextEditingController();

  final _storage = StorageService();
  final _aiBrain = AiBrainService();
  final _mediaScraper = MediaScraperService();
  final _tts = TtsService();
  final _subtitles = SubtitleService();
  final _videoEngine = VideoEngineService();

  bool _isGenerating = false;
  bool _cancelled = false;
  String _statusText =
      '"Ready to create! Tap the blue button to generate your video, or tap the left icon to customize Vibe, Subtitles & Aspect Ratio."';
  String? _outputVideoPath;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _scriptCtrl.text = _config.scriptOrTopic;
    if (_config.scriptOrTopic.trim().isNotEmpty && _config.autoVideoEnabled) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startPipeline());
    }
  }

  Future<void> _startPipeline() async {
    final input = _scriptCtrl.text.trim().isNotEmpty
        ? _scriptCtrl.text.trim()
        : _config.scriptOrTopic.trim();
    if (input.isEmpty) {
      _openStudioConfigSheet();
      return;
    }

    setState(() {
      _isGenerating = true;
      _cancelled = false;
      _outputVideoPath = null;
      _statusText = '"Analyzing input & preparing AI Brain..."';
    });

    try {
      final settings = await _storage.loadSettings();
      final tempDir = await getTemporaryDirectory();
      final jobId = const Uuid().v4().substring(0, 8);
      final workDir = '${tempDir.path}/vuza_job_$jobId';
      await Directory(workDir).create(recursive: true);

      String finalScript = input;
      if (_config.isUrlMode) {
        _setStatus('Scraping article URL & writing script...');
        finalScript = await _aiBrain.scrapeUrlToScript(
          settings: settings,
          url: input,
          languageCode: _config.languageCode,
        );
      } else if (_config.isTopicMode) {
        _setStatus('Generating viral script from topic...');
        finalScript = await _aiBrain.generateScriptFromTopic(
          settings: settings,
          topic: input,
          template: _config.template,
          languageCode: _config.languageCode,
        );
      }

      if (_cancelled) return;
      _setStatus('Extracting AI keywords (${_config.vibeMode.label} Vibe)...');
      final scenes = await _aiBrain.extractSceneKeywords(
        settings: settings,
        script: finalScript,
        vibeMode: _config.vibeMode,
        mediaSource: _config.mediaSource,
      );

      if (scenes.isEmpty) throw Exception('No scenes extracted from script.');

      // Parallel TTS + Media Scraping
      _setStatus('Generating Edge TTS voiceover & scraping media (${scenes.length} scenes)...');
      await Future.wait(scenes.map((scene) async {
        if (_cancelled) return;
        final audioOut = '$workDir/audio_${scene.index}.mp3';
        await Future.wait([
          _tts.synthesize(
            text: scene.sentence,
            outputPath: audioOut,
            config: _config,
            settings: settings,
          ),
          _mediaScraper.resolveAndDownloadMedia(
            scene: scene,
            primarySource: _config.mediaSource,
            aspectRatio: _config.aspectRatio,
            settings: settings,
            workDir: workDir,
          ),
        ]);
        scene.audioPath = audioOut;
        scene.durationSec = await _videoEngine.getAudioDuration(audioOut);
      }));

      if (_cancelled) return;
      _setStatus('Rendering scenes with ${_config.transition.label} & ${_config.filter.label}...');
      final clipPaths = <String>[];
      for (final s in scenes) {
        if (_cancelled) return;
        final clip = await _videoEngine.renderSceneClip(
          scene: s,
          config: _config,
          workDir: workDir,
        );
        clipPaths.add(clip);
      }

      if (_cancelled) return;
      _setStatus('Burning ${_config.subtitleStyle.label} subtitles & assembling...');
      final assPath = '$workDir/subs.ass';
      await _subtitles.generateAssSubtitles(
        scenes: scenes,
        style: _config.subtitleStyle,
        aspectRatio: _config.aspectRatio,
        outputAssPath: assPath,
      );

      final appDir = await getApplicationDocumentsDirectory();
      final outPath = '${appDir.path}/vuza_video_$jobId.mp4';
      await _videoEngine.assembleFinalVideo(
        clipPaths: clipPaths,
        assSubtitlePath: assPath,
        config: _config,
        settings: settings,
        workDir: workDir,
        outputPath: outPath,
      );

      final thumbPath = '${appDir.path}/vuza_thumb_$jobId.jpg';
      await _videoEngine.extractThumbnail(
        videoPath: outPath,
        outputImagePath: thumbPath,
      );

      await _storage.addHistoryItem(VideoHistoryItem(
        id: jobId,
        title: finalScript.split(' ').take(5).join(' '),
        outputPath: outPath,
        thumbnailPath: thumbPath,
        createdAt: DateTime.now(),
      ));

      if (mounted) {
        setState(() {
          _isGenerating = false;
          _outputVideoPath = outPath;
          _statusText =
              '"Your video is ready! Tap the blue button to share or save."';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isGenerating = false;
          _statusText = '"Error: ${e.toString()}"';
        });
      }
    }
  }

  void _setStatus(String msg) {
    if (mounted) setState(() => _statusText = '"$msg"');
  }

  void _openStudioConfigSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: VuzaTheme.bgWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (ctx, setModalState) => DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.78,
          maxChildSize: 0.92,
          builder: (_, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: const EdgeInsets.all(20),
            children: [
              const Text('Video Studio Settings',
                  style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
              const SizedBox(height: 14),
              TextField(
                controller: _scriptCtrl,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: 'Script, Topic, or Article URL',
                  filled: true,
                  fillColor: VuzaTheme.inputSurface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SwitchListTile(
                title: const Text('Topic-to-Script AI Mode'),
                value: _config.isTopicMode,
                onChanged: (v) => setModalState(() => _config.isTopicMode = v),
              ),
              SwitchListTile(
                title: const Text('URL-to-Video Scraper Mode'),
                value: _config.isUrlMode,
                onChanged: (v) => setModalState(() => _config.isUrlMode = v),
              ),
              _dropdown<VibeMode>(
                'AI Vibe Mode',
                _config.vibeMode,
                VibeMode.values,
                (v) => v.label,
                (v) => setModalState(() => _config.vibeMode = v),
              ),
              _dropdown<MediaSource>(
                'Media Source',
                _config.mediaSource,
                MediaSource.values,
                (v) => v.label,
                (v) => setModalState(() => _config.mediaSource = v),
              ),
              _dropdown<AspectRatioOption>(
                'Aspect Ratio',
                _config.aspectRatio,
                AspectRatioOption.values,
                (v) => v.label,
                (v) => setModalState(() => _config.aspectRatio = v),
              ),
              _dropdown<SubtitleStyleOption>(
                'Subtitle Style',
                _config.subtitleStyle,
                SubtitleStyleOption.values,
                (v) => v.label,
                (v) => setModalState(() => _config.subtitleStyle = v),
              ),
              _dropdown<TransitionEffect>(
                'Scene Transitions',
                _config.transition,
                TransitionEffect.values,
                (v) => v.label,
                (v) => setModalState(() => _config.transition = v),
              ),
              _dropdown<VideoFilter>(
                'Video Filter',
                _config.filter,
                VideoFilter.values,
                (v) => v.label,
                (v) => setModalState(() => _config.filter = v),
              ),
              _dropdown<TtsProvider>(
                'Voiceover Engine',
                _config.ttsProvider,
                TtsProvider.values,
                (v) => v.label,
                (v) => setModalState(() => _config.ttsProvider = v),
              ),
              _dropdown<String>(
                'Language',
                _config.languageCode,
                TtsService.edgeVoicesByLang.keys.toList(),
                (v) => v,
                (v) => setModalState(() {
                  _config.languageCode = v;
                  _config.edgeVoice = TtsService.edgeVoicesByLang[v]!.first;
                }),
              ),
              SwitchListTile(
                title: const Text('Ken Burns Slow Zoom'),
                value: _config.kenBurnsEnabled,
                onChanged: (v) =>
                    setModalState(() => _config.kenBurnsEnabled = v),
              ),
              SwitchListTile(
                title: const Text('Background Music (Local Track)'),
                value: _config.bgmEnabled,
                onChanged: (v) => setModalState(() => _config.bgmEnabled = v),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: VuzaTheme.primaryBlue,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(50),
                  shape: const StadiumBorder(),
                ),
                onPressed: () {
                  Navigator.pop(ctx);
                  _startPipeline();
                },
                child: const Text('Generate Video Now'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dropdown<T>(
    String label,
    T value,
    List<T> items,
    String Function(T) labelFn,
    ValueChanged<T> onChanged,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: DropdownButtonFormField<T>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: VuzaTheme.inputSurface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          isDense: true,
        ),
        items: items
            .map((e) => DropdownMenuItem(value: e, child: Text(labelFn(e))))
            .toList(),
        onChanged: (v) {
          if (v != null) onChanged(v);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Column(
            children: [
              // Top bar matching reference screen 3
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _SoftCircleButton(
                    icon: Icons.chevron_left_rounded,
                    onTap: () => Navigator.pop(context),
                  ),
                  const Text(
                    'AI Video Studio',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: VuzaTheme.textPrimary,
                    ),
                  ),
                  const SizedBox(width: 42),
                ],
              ),
              const Spacer(),
              VuzaOrb(size: 195, isAnimating: _isGenerating),
              const SizedBox(height: 36),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  _statusText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w500,
                    color: VuzaTheme.textPrimary,
                    height: 1.45,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              if (_isGenerating)
                const Text(
                  'processing...',
                  style: TextStyle(
                    fontSize: 13.5,
                    color: VuzaTheme.primaryBlue,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              const Spacer(),
              // Bottom 3-button dock matching reference screen 3
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _SoftCircleButton(
                    icon: Icons.tune_rounded,
                    size: 52,
                    onTap: _openStudioConfigSheet,
                  ),
                  const SizedBox(width: 24),
                  GestureDetector(
                    onTap: () {
                      if (_outputVideoPath != null) {
                        Share.shareXFiles([XFile(_outputVideoPath!)]);
                      } else if (!_isGenerating) {
                        _startPipeline();
                      }
                    },
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: VuzaTheme.primaryBlue,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: VuzaTheme.primaryBlue.withOpacity(0.35),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Icon(
                        _outputVideoPath != null
                            ? Icons.share_rounded
                            : (_isGenerating
                                ? Icons.hourglass_top_rounded
                                : Icons.play_arrow_rounded),
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  _SoftCircleButton(
                    icon: Icons.close_rounded,
                    size: 52,
                    onTap: () {
                      setState(() {
                        _cancelled = true;
                        _isGenerating = false;
                      });
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
            ],
          ),
        ),
      ),
    );
  }
}

class _SoftCircleButton extends StatelessWidget {
  final IconData icon;
  final double size;
  final VoidCallback onTap;

  const _SoftCircleButton({
    required this.icon,
    this.size = 42,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: VuzaTheme.bgWhite,
          shape: BoxShape.circle,
          border: Border.all(color: VuzaTheme.borderSoft),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Icon(icon, color: VuzaTheme.textPrimary, size: 22),
      ),
    );
  }
}
