import 'package:flutter/material.dart';
import '../models/vuza_models.dart';
import '../services/storage_service.dart';
import '../theme/vuza_theme.dart';
import '../widgets/frosted_action_card.dart';
import '../widgets/vuza_input_bar.dart';
import 'pinterest_scraper_screen.dart';
import 'settings_screen.dart';
import 'studio_generation_screen.dart';
import 'youtube_studio_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _promptController = TextEditingController();
  final StorageService _storage = StorageService();
  List<VideoHistoryItem> _history = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final items = await _storage.loadHistory();
    if (mounted) setState(() => _history = items);
  }

  void _launchStudio({
    String initialText = '',
    bool isTopicMode = false,
    bool isUrlMode = false,
    MediaSource source = MediaSource.pinterest,
    VibeMode vibe = VibeMode.aesthetic,
  }) async {
    final config = VideoProjectConfig(
      scriptOrTopic: initialText,
      isTopicMode: isTopicMode,
      isUrlMode: isUrlMode,
      mediaSource: source,
      vibeMode: vibe,
    );
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => StudioGenerationScreen(initialConfig: config),
      ),
    );
    _loadHistory();
  }

  void _showTemplatesSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: VuzaTheme.bgWhite,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Niche Templates & Modes',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            ...NicheTemplate.values.map(
              (t) => ListTile(
                leading: const Icon(Icons.auto_awesome_rounded,
                    color: VuzaTheme.primaryBlue),
                title: Text(t.label),
                onTap: () {
                  Navigator.pop(context);
                  _launchStudio(
                    initialText: _promptController.text.trim(),
                    isTopicMode: true,
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top bar matching reference screen 2
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()),
                          ),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: VuzaTheme.borderSoft, width: 1.5),
                              image: const DecorationImage(
                                image: AssetImage('assets/images/vuza_logo.png'),
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const SettingsScreen()),
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 9),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  VuzaTheme.badgeOrangeStart,
                                  VuzaTheme.badgeOrangeEnd,
                                ],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              boxShadow: [
                                BoxShadow(
                                  color: VuzaTheme.badgeOrangeStart
                                      .withOpacity(0.32),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.vpn_key_rounded,
                                    color: Colors.white, size: 16),
                                SizedBox(width: 6),
                                Text(
                                  'API Keys',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // Greeting matching reference screen 2
                    const Text(
                      'Hello Creator 👋\nMake any video you want,\nwhenever you want.',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w600,
                        color: VuzaTheme.textPrimary,
                        height: 1.26,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    // 2x2 Frosted Grid matching reference screen 2
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.18,
                      children: [
                        FrostedActionCard(
                          icon: Icons.movie_creation_outlined,
                          title: 'Script to Video',
                          subtitle: 'Edge TTS + Subtitles',
                          onTap: () => _launchStudio(
                            initialText: _promptController.text.trim(),
                          ),
                        ),
                        FrostedActionCard(
                          icon: Icons.push_pin_outlined,
                          title: 'Pinterest Scraper',
                          subtitle: 'HD Videos & Photos',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const PinterestScraperScreen(),
                            ),
                          ),
                        ),
                        FrostedActionCard(
                          icon: Icons.link_rounded,
                          title: 'URL to Video',
                          subtitle: 'Blog / News Auto',
                          onTap: () => _launchStudio(
                            initialText: _promptController.text.trim(),
                            isUrlMode: true,
                          ),
                        ),
                        FrostedActionCard(
                          icon: Icons.video_library_outlined,
                          title: 'YouTube & Batch',
                          subtitle: 'Analyzer + Upload',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const YoutubeStudioScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    // History header matching reference screen 2
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Recent & Quick Presets',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: VuzaTheme.textPrimary,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const YoutubeStudioScreen(),
                            ),
                          ),
                          child: const Text(
                            'See all',
                            style: TextStyle(
                              fontSize: 13.5,
                              color: VuzaTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          _PresetChip(
                            label: 'Aesthetic Short (9:16)',
                            onTap: () => _launchStudio(
                              initialText:
                                  'Why silent nights heal a tired mind more than loud crowds.',
                              vibe: VibeMode.aesthetic,
                            ),
                          ),
                          _PresetChip(
                            label: 'LoFi Story Mode',
                            onTap: () => _launchStudio(
                              initialText:
                                  'Rainy window, warm coffee, and chasing dreams quietly.',
                              vibe: VibeMode.lofi,
                            ),
                          ),
                          _PresetChip(
                            label: 'Seedream AI Cinema',
                            onTap: () => _launchStudio(
                              initialText:
                                  'The midnight train vanished into the fog.',
                              source: MediaSource.seedream,
                            ),
                          ),
                          ..._history.take(3).map(
                                (h) => _PresetChip(
                                  label: h.title,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const YoutubeStudioScreen(),
                                    ),
                                  ),
                                ),
                              ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Bottom Input Bar matching reference screen 2
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              child: VuzaInputBar(
                controller: _promptController,
                hintText: 'Paste script, topic, or article URL...',
                onPlusTap: _showTemplatesSheet,
                onMicTap: () => _launchStudio(
                  initialText: _promptController.text.trim(),
                  isTopicMode: true,
                ),
                onSendTap: () {
                  final txt = _promptController.text.trim();
                  final isUrl = txt.startsWith('http://') ||
                      txt.startsWith('https://');
                  _launchStudio(
                    initialText: txt,
                    isUrlMode: isUrl,
                    isTopicMode: !isUrl && txt.split(' ').length < 10 && txt.isNotEmpty,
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

class _PresetChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PresetChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: VuzaTheme.bgWhite,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: VuzaTheme.borderSoft),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: VuzaTheme.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
