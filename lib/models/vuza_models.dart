import 'dart:convert';

enum VibeMode {
  aesthetic('Aesthetic', 'Cinematic, emotional, moody visuals'),
  lofi('LoFi Art', 'Anime, cozy, healing lo-fi art style'),
  general('General', 'Simple, direct stock footage keywords'),
  futuristic('Futuristic', 'Neon cyberpunk, sci-fi, high-tech visuals'),
  blackAndWhite('Black & White', 'Monochrome, noir, high-contrast cinema');

  final String label;
  final String description;
  const VibeMode(this.label, this.description);
}

enum MediaSource {
  pinterest('Pinterest'),
  pexels('Pexels'),
  pixabay('Pixabay'),
  seedream('Seedream 4.5 AI'),
  autoFallback('Auto Fallback (All)');

  final String label;
  const MediaSource(this.label);
}

enum AspectRatioOption {
  portrait9x16('9:16', 1080, 1920),
  landscape16x9('16:9', 1920, 1080),
  square1x1('1:1', 1080, 1080);

  final String label;
  final int width;
  final int height;
  const AspectRatioOption(this.label, this.width, this.height);
}

enum SubtitleStyleOption {
  hormozi('Hormozi Dynamic'),
  yellowBox('Yellow Box'),
  boldOutline('Bold Outline'),
  highRetention('High-Retention (3-word)'),
  none('No Subtitles');

  final String label;
  const SubtitleStyleOption(this.label);
}

enum TransitionEffect {
  random('AI Random'),
  zoomIn('Zoom In'),
  zoomOut('Zoom Out'),
  glitch('Glitch'),
  slide('Slide'),
  fade('Fade'),
  none('None');

  final String label;
  const TransitionEffect(this.label);
}

enum VideoFilter {
  none('Original'),
  grayscale('Grayscale'),
  sepia('Sepia'),
  invert('Invert'),
  vibeColorGrade('Vibe Grade');

  final String label;
  const VideoFilter(this.label);
}

enum NicheTemplate {
  custom('Custom Script'),
  motivational('Motivational'),
  educational('Educational'),
  news('News / Tech'),
  suspense('Suspense Story');

  final String label;
  const NicheTemplate(this.label);
}

enum TtsProvider {
  edgeTts('Edge TTS (Free)'),
  cartesiaSonic('Cartesia Sonic'),
  elevenLabs('ElevenLabs');

  final String label;
  const TtsProvider(this.label);
}

class ApiSettings {
  String llmBaseUrl;
  String llmApiKey;
  String llmModel;
  String seedreamApiKey;
  String seedreamEndpoint;
  bool allowPollinationsFallback;
  String pexelsApiKey;
  String pixabayApiKey;
  String elevenLabsApiKey;
  String elevenLabsVoiceId;
  String cartesiaApiKey;
  String cartesiaVoiceId;
  String youtubeClientId;
  String watermarkPath;
  String bgmPath;

  ApiSettings({
    this.llmBaseUrl = 'https://openrouter.ai/api/v1',
    this.llmApiKey = '',
    this.llmModel = 'google/gemini-2.0-flash-exp:free',
    this.seedreamApiKey = '',
    this.seedreamEndpoint = 'https://ark.cn-beijing.volces.com/api/v3/images/generations',
    this.allowPollinationsFallback = true,
    this.pexelsApiKey = '',
    this.pixabayApiKey = '',
    this.elevenLabsApiKey = '',
    this.elevenLabsVoiceId = '21m00Tcm4TlvDq8ikWAM',
    this.cartesiaApiKey = '',
    this.cartesiaVoiceId = 'a0e99841-438c-4a64-b679-ae501e7d6091',
    this.youtubeClientId = '',
    this.watermarkPath = '',
    this.bgmPath = '',
  });

  Map<String, dynamic> toJson() => {
        'llmBaseUrl': llmBaseUrl,
        'llmApiKey': llmApiKey,
        'llmModel': llmModel,
        'seedreamApiKey': seedreamApiKey,
        'seedreamEndpoint': seedreamEndpoint,
        'allowPollinationsFallback': allowPollinationsFallback,
        'pexelsApiKey': pexelsApiKey,
        'pixabayApiKey': pixabayApiKey,
        'elevenLabsApiKey': elevenLabsApiKey,
        'elevenLabsVoiceId': elevenLabsVoiceId,
        'cartesiaApiKey': cartesiaApiKey,
        'cartesiaVoiceId': cartesiaVoiceId,
        'youtubeClientId': youtubeClientId,
        'watermarkPath': watermarkPath,
        'bgmPath': bgmPath,
      };

  factory ApiSettings.fromJson(Map<String, dynamic> json) => ApiSettings(
        llmBaseUrl: json['llmBaseUrl'] ?? 'https://openrouter.ai/api/v1',
        llmApiKey: json['llmApiKey'] ?? '',
        llmModel: json['llmModel'] ?? 'google/gemini-2.0-flash-exp:free',
        seedreamApiKey: json['seedreamApiKey'] ?? '',
        seedreamEndpoint: json['seedreamEndpoint'] ??
            'https://ark.cn-beijing.volces.com/api/v3/images/generations',
        allowPollinationsFallback: json['allowPollinationsFallback'] ?? true,
        pexelsApiKey: json['pexelsApiKey'] ?? '',
        pixabayApiKey: json['pixabayApiKey'] ?? '',
        elevenLabsApiKey: json['elevenLabsApiKey'] ?? '',
        elevenLabsVoiceId: json['elevenLabsVoiceId'] ?? '21m00Tcm4TlvDq8ikWAM',
        cartesiaApiKey: json['cartesiaApiKey'] ?? '',
        cartesiaVoiceId: json['cartesiaVoiceId'] ?? 'a0e99841-438c-4a64-b679-ae501e7d6091',
        youtubeClientId: json['youtubeClientId'] ?? '',
        watermarkPath: json['watermarkPath'] ?? '',
        bgmPath: json['bgmPath'] ?? '',
      );

  String encode() => jsonEncode(toJson());
  factory ApiSettings.decode(String raw) => ApiSettings.fromJson(jsonDecode(raw));
}

class VideoProjectConfig {
  String scriptOrTopic;
  bool isTopicMode;
  bool isUrlMode;
  VibeMode vibeMode;
  MediaSource mediaSource;
  AspectRatioOption aspectRatio;
  SubtitleStyleOption subtitleStyle;
  TransitionEffect transition;
  VideoFilter filter;
  NicheTemplate template;
  TtsProvider ttsProvider;
  String edgeVoice;
  String languageCode;
  bool kenBurnsEnabled;
  bool autoVideoEnabled;
  bool bgmEnabled;

  VideoProjectConfig({
    this.scriptOrTopic = '',
    this.isTopicMode = false,
    this.isUrlMode = false,
    this.vibeMode = VibeMode.aesthetic,
    this.mediaSource = MediaSource.pinterest,
    this.aspectRatio = AspectRatioOption.portrait9x16,
    this.subtitleStyle = SubtitleStyleOption.hormozi,
    this.transition = TransitionEffect.random,
    this.filter = VideoFilter.none,
    this.template = NicheTemplate.custom,
    this.ttsProvider = TtsProvider.edgeTts,
    this.edgeVoice = 'en-US-ChristopherNeural',
    this.languageCode = 'en-US',
    this.kenBurnsEnabled = true,
    this.autoVideoEnabled = true,
    this.bgmEnabled = false,
  });
}

class SceneItem {
  final int index;
  final String sentence;
  String keyword;
  String? mediaUrl;
  String? localMediaPath;
  bool isVideo;
  String? audioPath;
  double durationSec;

  SceneItem({
    required this.index,
    required this.sentence,
    required this.keyword,
    this.mediaUrl,
    this.localMediaPath,
    this.isVideo = false,
    this.audioPath,
    this.durationSec = 3.0,
  });
}

class ScrapedPin {
  final String title;
  final String mediaUrl;
  final bool isVideo;
  final String? thumbnailUrl;

  ScrapedPin({
    required this.title,
    required this.mediaUrl,
    required this.isVideo,
    this.thumbnailUrl,
  });
}

class VideoHistoryItem {
  final String id;
  final String title;
  final String outputPath;
  final String? thumbnailPath;
  final DateTime createdAt;
  final String? youtubeTitle;
  final String? youtubeDescription;
  final List<String> youtubeTags;

  VideoHistoryItem({
    required this.id,
    required this.title,
    required this.outputPath,
    this.thumbnailPath,
    required this.createdAt,
    this.youtubeTitle,
    this.youtubeDescription,
    this.youtubeTags = const [],
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'outputPath': outputPath,
        'thumbnailPath': thumbnailPath,
        'createdAt': createdAt.toIso8601String(),
        'youtubeTitle': youtubeTitle,
        'youtubeDescription': youtubeDescription,
        'youtubeTags': youtubeTags,
      };

  factory VideoHistoryItem.fromJson(Map<String, dynamic> json) => VideoHistoryItem(
        id: json['id'],
        title: json['title'],
        outputPath: json['outputPath'],
        thumbnailPath: json['thumbnailPath'],
        createdAt: DateTime.parse(json['createdAt']),
        youtubeTitle: json['youtubeTitle'],
        youtubeDescription: json['youtubeDescription'],
        youtubeTags: List<String>.from(json['youtubeTags'] ?? []),
      );
}
