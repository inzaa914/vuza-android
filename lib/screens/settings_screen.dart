import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../models/vuza_models.dart';
import '../services/storage_service.dart';
import '../theme/vuza_theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final StorageService _storage = StorageService();
  late ApiSettings _settings;
  bool _loading = true;

  final _llmUrlCtrl = TextEditingController();
  final _llmKeyCtrl = TextEditingController();
  final _llmModelCtrl = TextEditingController();
  final _seedreamKeyCtrl = TextEditingController();
  final _pexelsCtrl = TextEditingController();
  final _pixabayCtrl = TextEditingController();
  final _elevenKeyCtrl = TextEditingController();
  final _elevenVoiceCtrl = TextEditingController();
  final _cartesiaKeyCtrl = TextEditingController();
  final _cartesiaVoiceCtrl = TextEditingController();
  final _ytClientCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    _settings = await _storage.loadSettings();
    _llmUrlCtrl.text = _settings.llmBaseUrl;
    _llmKeyCtrl.text = _settings.llmApiKey;
    _llmModelCtrl.text = _settings.llmModel;
    _seedreamKeyCtrl.text = _settings.seedreamApiKey;
    _pexelsCtrl.text = _settings.pexelsApiKey;
    _pixabayCtrl.text = _settings.pixabayApiKey;
    _elevenKeyCtrl.text = _settings.elevenLabsApiKey;
    _elevenVoiceCtrl.text = _settings.elevenLabsVoiceId;
    _cartesiaKeyCtrl.text = _settings.cartesiaApiKey;
    _cartesiaVoiceCtrl.text = _settings.cartesiaVoiceId;
    _ytClientCtrl.text = _settings.youtubeClientId;
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    _settings.llmBaseUrl = _llmUrlCtrl.text.trim();
    _settings.llmApiKey = _llmKeyCtrl.text.trim();
    _settings.llmModel = _llmModelCtrl.text.trim();
    _settings.seedreamApiKey = _seedreamKeyCtrl.text.trim();
    _settings.pexelsApiKey = _pexelsCtrl.text.trim();
    _settings.pixabayApiKey = _pixabayCtrl.text.trim();
    _settings.elevenLabsApiKey = _elevenKeyCtrl.text.trim();
    _settings.elevenLabsVoiceId = _elevenVoiceCtrl.text.trim();
    _settings.cartesiaApiKey = _cartesiaKeyCtrl.text.trim();
    _settings.cartesiaVoiceId = _cartesiaVoiceCtrl.text.trim();
    _settings.youtubeClientId = _ytClientCtrl.text.trim();
    await _storage.saveSettings(_settings);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('API Keys saved locally on device')),
      );
      Navigator.pop(context);
    }
  }

  Future<void> _pickFile(bool isWatermark) async {
    final res = await FilePicker.platform.pickFiles(
      type: isWatermark ? FileType.image : FileType.audio,
    );
    if (res != null && res.files.single.path != null) {
      setState(() {
        if (isWatermark) {
          _settings.watermarkPath = res.files.single.path!;
        } else {
          _settings.bgmPath = res.files.single.path!;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      backgroundColor: VuzaTheme.bgLight,
      appBar: AppBar(
        backgroundColor: VuzaTheme.bgLight,
        elevation: 0,
        title: const Text('API & Branding Settings',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 18)),
        actions: [
          TextButton(
            onPressed: _save,
            child: const Text('Save',
                style: TextStyle(
                    color: VuzaTheme.primaryBlue, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _sectionCard('Custom AI Brain (OpenRouter / Gemini / DeepSeek)', [
            _field('Base URL', _llmUrlCtrl),
            _field('API Key', _llmKeyCtrl, obscure: true),
            _field('Model Name', _llmModelCtrl),
          ]),
          const SizedBox(height: 14),
          _sectionCard('Media & AI Image Keys', [
            _field('Pexels API Key (Free)', _pexelsCtrl, obscure: true),
            _field('Pixabay API Key (Free)', _pixabayCtrl, obscure: true),
            _field('Seedream 4.5 / Ark Key', _seedreamKeyCtrl, obscure: true),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Pollinations AI Fallback',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              value: _settings.allowPollinationsFallback,
              onChanged: (v) =>
                  setState(() => _settings.allowPollinationsFallback = v),
            ),
          ]),
          const SizedBox(height: 14),
          _sectionCard('Voiceover & Branding', [
            _field('ElevenLabs API Key (Optional)', _elevenKeyCtrl,
                obscure: true),
            _field('ElevenLabs Custom Voice ID', _elevenVoiceCtrl),
            _field('Cartesia Sonic API Key', _cartesiaKeyCtrl, obscure: true),
            _field('Cartesia Voice ID', _cartesiaVoiceCtrl),
            _field('YouTube OAuth Client ID', _ytClientCtrl),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFile(true),
                    icon: const Icon(Icons.branding_watermark_outlined),
                    label: Text(_settings.watermarkPath.isEmpty
                        ? 'Pick Watermark'
                        : 'Watermark Set'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFile(false),
                    icon: const Icon(Icons.music_note_outlined),
                    label: Text(
                        _settings.bgmPath.isEmpty ? 'Pick BGM' : 'BGM Set'),
                  ),
                ),
              ],
            ),
          ]),
        ],
      ),
    );
  }

  Widget _sectionCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: VuzaTheme.frostedCardDecoration(radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: VuzaTheme.textPrimary)),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl,
      {bool obscure = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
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
      ),
    );
  }
}
